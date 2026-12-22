import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { App } from '../src/app.mjs';

function setup(t) {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-surface-'));
  let now = 1_800_000_000_000;
  let calls = 0;
  const app = new App({ directory, owner: 'fixed-owner', clock: () => now,
    agent: { run: async input => { calls++; return { ...input, state: 'completed', replies: [
      { kind: 'assistant', visibility: 'visible', complete: true, content: 'Correct current output' }
    ] }; } } });
  const credential = randomBytes(32).toString('base64url'); app.credentials.enroll(credential);
  t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
  const call = (method, path, value, authenticated = true) => {
    now += 1000;
    return app.handle({ method, path: '/app/v1' + path,
      headers: { authorization: authenticated ? `Bearer ${credential}` : '', 'content-type': 'application/json' },
      body: value === undefined ? Buffer.alloc(0) : Buffer.from(JSON.stringify(value)) });
  };
  const create = async () => {
    const requestId = randomUUID();
    const result = call('POST', '/conversations', { requestId, previousConversationId: app.store.active()?.id ?? null, acknowledgeOutstanding: true });
    assert.equal(result.status, 202);
    await app.sessions.idle();
    return call('GET', `/requests/${requestId}`).body.result.conversationId;
  };
  return { app, call, create, calls: () => calls };
}

test('retained route safety: surviving submissions reject catalog and authority fields before dispatch', async t => {
  const f = setup(t), id = await f.create();
  for (const field of ['owner', 'agent', 'sessionKey', 'role', 'method', 'toolPolicy', 'title', 'archived', 'cursor', 'limit']) {
    const rejected = f.call('POST', `/conversations/${id}/messages`, { requestId: randomUUID(), content: 'PRIVATE_INPUT', [field]: 'PRIVATE_OVERRIDE' });
    assert.equal(rejected.status, 400);
    assert.ok(!JSON.stringify(rejected).includes('PRIVATE_'));
  }
  await f.app.executions.idle();
  assert.equal(f.calls(), 0);
});

test('removed catalog/history/mutation routes are inaccessible, authenticated and cannot change bindings', async t => {
  const f = setup(t), id = await f.create();
  const before = { ...f.app.store.conversation(id) };
  const paths = [
    ['GET', '/conversations'], ['GET', '/conversations?archived=true&limit=1'],
    ['GET', `/conversations/${id}/messages`], ['GET', `/conversations/${id}/messages?cursor=old&limit=1`],
    ['PATCH', `/conversations/${id}`], ['POST', `/conversations/${id}/archive`],
    ['POST', `/conversations/${id}/restore`], ['POST', `/conversations/${id}/rename`],
    ['DELETE', `/conversations/${id}`], ['GET', `/conversations/${id}/requests/${randomUUID()}`]
  ];
  for (const [method, path] of paths) {
    const value = method === 'GET' ? undefined : { title: 'PRIVATE_TITLE', archived: true };
    assert.equal(f.call(method, path, value, false).status, 401);
    const result = f.call(method, path, value);
    assert.ok([404, 405].includes(result.status), `${method} ${path} still accessible: ${result.status}`);
    assert.equal(result.headers['Cache-Control'], 'no-store');
    assert.ok(!JSON.stringify(result).includes('PRIVATE_'));
    assert.deepEqual(Object.keys(result.body), ['error']);
  }
  assert.deepEqual({ ...f.app.store.conversation(id) }, before);
  assert.equal(f.calls(), 0);
});

test('owner-scoped request route returns only the original operation and rejects target overrides', async t => {
  const f = setup(t), id = await f.create(), requestId = randomUUID();
  f.call('POST', `/conversations/${id}/messages`, { requestId, content: 'Original request' });
  await f.app.executions.idle();
  const other = await f.create();
  const result = f.call('GET', `/requests/${requestId}`);
  assert.equal(result.status, 200);
  assert.equal(result.body.conversationId, id);
  assert.equal(result.body.requestId, requestId);
  assert.equal(result.body.result.replies[0].content, 'Correct current output');
  assert.equal(f.call('GET', `/requests/${requestId}?conversationId=${other}`).status, 400);
  assert.equal(f.call('GET', `/requests/${requestId}`, {}).status, 400);
  assert.equal(f.call('GET', '/requests/not-a-uuid').status, 400);
  assert.equal(f.call('GET', `/requests/${requestId}`, undefined, false).status, 401);
  f.app.store.db.prepare('UPDATE executions SET owner=? WHERE request_id=?').run('foreign-owner', requestId);
  const foreign = f.call('GET', `/requests/${requestId}`);
  const missing = f.call('GET', `/requests/${randomUUID()}`);
  assert.equal(foreign.status, 404);
  assert.equal(foreign.body.error.code, 'request_unknown');
  assert.equal(missing.body.error.code, foreign.body.error.code);
  assert.equal(f.calls(), 1);
});

test('foreign conversation association cannot expose a same-owner request result', async t => {
  const f = setup(t), id = await f.create(), requestId = randomUUID();
  f.call('POST', `/conversations/${id}/messages`, { requestId, content: 'Original request' });
  await f.app.executions.idle();
  f.app.store.db.prepare('UPDATE conversations SET owner=? WHERE id=?').run('foreign-owner', id);
  const result = f.call('GET', `/requests/${requestId}`);
  assert.equal(result.status, 404);
  assert.equal(result.body.error.code, 'request_unknown');
  assert.ok(!JSON.stringify(result).includes('Correct current output'));
});

test('creation exposes only its Operation and rejects removed naming/archive fields', async t => {
  const f = setup(t);
  const result = f.call('POST', '/conversations', { requestId: randomUUID(), previousConversationId: null, acknowledgeOutstanding: false });
  assert.equal(result.status, 202);
  assert.deepEqual(Object.keys(result.body).sort(), ['acceptedAt','conversationId','failureCode','kind','requestId','result','resultAvailability','state','updatedAt']);
  for (const field of ['title', 'archived', 'cursor']) {
    assert.equal(f.call('POST', '/conversations', { requestId: randomUUID(), [field]: 'PRIVATE_VALUE' }).status, 400);
  }
});

test('App construction and current turns have no history-provider dependency', async t => {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-no-history-'));
  t.after(() => rmSync(directory, { recursive: true, force: true }));
  const options = { directory, owner: 'fixed-owner', get historyProvider() { assert.fail('Obsolete provider dependency'); } };
  const app = new App(options); t.after(() => app.close());
  const credential = randomBytes(32).toString('base64url'); app.credentials.enroll(credential);
  const headers = { authorization: `Bearer ${credential}`, 'content-type': 'application/json' };
  const creationId = randomUUID();
  assert.equal(app.handle({ method: 'POST', path: '/app/v1/conversations', headers,
    body: Buffer.from(JSON.stringify({ requestId: creationId, previousConversationId: null, acknowledgeOutstanding: false })) }).status, 202);
  await app.sessions.idle();
  const id = app.store.active().id;
  const requestId = randomUUID();
  assert.equal(app.handle({ method: 'POST', path: `/app/v1/conversations/${id}/messages`, headers,
    body: Buffer.from(JSON.stringify({ requestId, content: 'No history reader required' })) }).status, 202);
  await app.executions.idle();
  assert.equal(app.handle({ method: 'GET', path: `/app/v1/requests/${requestId}`, headers,
    body: Buffer.alloc(0) }).body.resultAvailability, 'ready');
});
