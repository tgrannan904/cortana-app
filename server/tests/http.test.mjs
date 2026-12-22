import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { randomBytes, randomUUID } from 'node:crypto';
import { request as httpRequest } from 'node:http';
import { spawnSync } from 'node:child_process';
import { App } from '../src/app.mjs';
import { listenMock } from '../src/http.mjs';
import { FakeSessions } from '../src/sessions.mjs';

test('real HTTP listener is loopback-only and checks revocation on an existing connection', async t => {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-http-'));
  const app = new App({ directory, owner: 'cortana-owner' });
  t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
  const credential = randomBytes(32).toString('base64url');
  app.credentials.enroll(credential);
  const server = await listenMock(app);
  t.after(() => { server.closeAllConnections(); return new Promise(resolve => server.close(resolve)); });
  assert.equal(server.address().address, '127.0.0.1');
  const url = `http://127.0.0.1:${server.address().port}/app/v1/health`;
  let result = await fetch(url, { headers: { authorization: `Bearer ${credential}` } });
  assert.equal(result.status, 200);
  assert.deepEqual(await result.json(), { status: 'ready' });
  app.credentials.revoke(credential);
  result = await fetch(url, { headers: { authorization: `Bearer ${credential}` } });
  assert.equal(result.status, 401);
  await result.body.cancel();
});

test('HTTP rejects duplicate authorization and bounds bodies without reflecting contents', async t => {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-http-'));
  const app = new App({ directory, owner: 'cortana-owner' });
  t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
  const credential = randomBytes(32).toString('base64url');
  app.credentials.enroll(credential);
  const server = await listenMock(app);
  t.after(() => { server.closeAllConnections(); return new Promise(resolve => server.close(resolve)); });
  const result = await new Promise((resolve, reject) => {
    const req = httpRequest({ hostname: '127.0.0.1', port: server.address().port, path: '/app/v1/health',
      headers: ['Host', '127.0.0.1', 'Authorization', `Bearer ${credential}`, 'Authorization', `Bearer ${credential}`] }, res => {
      res.resume(); res.on('end', () => resolve(res.statusCode));
    });
    req.on('error', reject); req.end();
  });
  assert.equal(result, 401);
  const oversized = await fetch(`http://127.0.0.1:${server.address().port}/app/v1/conversations`, {
    method: 'POST', headers: { authorization: `Bearer ${credential}`, 'content-type': 'application/json' },
    body: 'PRIVATE'.repeat(10000) });
  assert.equal(oversized.status, 413);
  assert.ok(!(await oversized.text()).includes('PRIVATE'));
});

test('owner-only CLI enrolls and revokes from stdin without printing credentials', t => {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-admin-'));
  t.after(() => rmSync(directory, { recursive: true, force: true }));
  const credential = randomBytes(32).toString('base64url');
  const run = operation => spawnSync(process.execPath, ['src/admin.mjs', directory, operation],
    { input: credential, encoding: 'utf8' });
  const enrolled = run('enroll');
  assert.equal(enrolled.status, 0);
  assert.ok(!(enrolled.stdout + enrolled.stderr).includes(credential));
  const app = new App({ directory, owner: 'cortana-owner' });
  t.after(() => app.close());
  assert.equal(app.credentials.authenticate(credential), 'cortana-owner');
  assert.equal(run('revoke').status, 0);
  assert.equal(app.credentials.authenticate(credential), null);
});

test('connected HTTP delivers a complete current result and denies historical retrieval', async t => {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-current-http-'));
  const content = '# Complete visible reply\n\n' + 'Synthetic Markdown content. '.repeat(3000);
  const app = new App({ directory, owner: 'cortana-owner', agent: { run: async input => ({ ...input,
    state: 'completed', replies: [{ kind: 'assistant', visibility: 'visible', complete: true, content }],
    reasoning: 'PRIVATE_REASONING' }) } });
  t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
  const credential = randomBytes(32).toString('base64url'); app.credentials.enroll(credential);
  const server = await listenMock(app);
  t.after(() => { server.closeAllConnections(); return new Promise(resolve => server.close(resolve)); });
  const base = `http://127.0.0.1:${server.address().port}/app/v1`;
  const headers = { authorization: `Bearer ${credential}`, 'content-type': 'application/json' };
  const created = await fetch(base + '/conversations', { method: 'POST', headers,
    body: JSON.stringify({ requestId: randomUUID(), previousConversationId: null, acknowledgeOutstanding: false }) });
  assert.equal(created.status, 202); await created.body.cancel();
  await app.sessions.idle();
  const id = app.store.active().id, requestId = randomUUID();
  const body = JSON.stringify({ requestId, content: 'Exact user request' });
  const accepted = await fetch(`${base}/conversations/${id}/messages`, { method: 'POST', headers, body });
  assert.equal(accepted.status, 202); await accepted.body.cancel();
  await app.executions.idle();
  const response = await fetch(`${base}/requests/${requestId}`, { headers });
  assert.equal(response.status, 200);
  assert.equal(response.headers.get('cache-control'), 'no-store');
  const result = await response.json();
  assert.equal(result.state, 'completed');
  assert.equal(result.resultAvailability, 'ready');
  assert.equal(result.result.replies[0].content, content);
  assert.ok(!JSON.stringify(result).includes('PRIVATE_REASONING'));
  const repeated = await fetch(`${base}/conversations/${id}/messages`, { method: 'POST', headers, body });
  assert.equal(repeated.status, 200);
  assert.deepEqual(await repeated.json(), result);
  const removed = await fetch(`${base}/conversations/${id}/messages`, { headers });
  assert.equal(removed.status, 405); await removed.body.cancel();
});

test('concurrent HTTP New Chat duplicates create one session and expose only validated active identity', async t => {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-concurrent-create-'));
  const provider = new FakeSessions(); let calls = 0;
  const create = provider.create.bind(provider);
  provider.create = async input => { calls++; return create(input); };
  const app = new App({ directory, owner: 'cortana-owner', sessionProvider: provider });
  t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
  const credential = randomBytes(32).toString('base64url'); app.credentials.enroll(credential);
  const server = await listenMock(app);
  t.after(() => { server.closeAllConnections(); return new Promise(resolve => server.close(resolve)); });
  const base = `http://127.0.0.1:${server.address().port}/app/v1`;
  const headers = { authorization: `Bearer ${credential}`, 'content-type': 'application/json' };
  const requestId = randomUUID();
  const body = JSON.stringify({ requestId, previousConversationId: null, acknowledgeOutstanding: false });
  const responses = await Promise.all(Array.from({ length: 3 }, () => fetch(base + '/conversations', { method: 'POST', headers, body })));
  assert.deepEqual(responses.map(result => result.status).sort(), [200, 200, 202]);
  for (const response of responses) await response.body.cancel();
  await app.sessions.idle();
  const operation = await (await fetch(`${base}/requests/${requestId}`, { headers })).json();
  assert.equal(operation.kind, 'new_chat'); assert.equal(operation.state, 'completed');
  const response = await fetch(`${base}/conversations/${operation.result.conversationId}`, { headers });
  assert.equal(response.status, 200); assert.equal(response.headers.get('cache-control'), 'no-store');
  assert.deepEqual(await response.json(), { conversationId: operation.result.conversationId, availability: 'available' });
  assert.equal(calls, 1); assert.equal(provider.records.size, 1);
  app.credentials.revoke(credential);
  const revoked = await fetch(`${base}/requests/${requestId}`, { headers });
  assert.equal(revoked.status, 401); await revoked.body.cancel();
});
