import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import { mkdtempSync, rmSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { App } from '../src/app.mjs';
import { FakeSessions } from '../src/sessions.mjs';

const complete = (input, content = 'Synthetic visible completion') => ({ ...input, state: 'completed',
  replies: [{ kind: 'assistant', visibility: 'visible', complete: true, content }] });
function setup(t, adapter) {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-executions-'));
  let now = 1_800_000_000_000;
  const calls = [];
  const agent = adapter ?? { run: async input => { calls.push(input); return complete(input); } };
  const sessionProvider = new FakeSessions();
  let app = new App({ directory, owner: 'fixed-owner', clock: () => now, agent, sessionProvider });
  const credential = randomBytes(32).toString('base64url');
  app.credentials.enroll(credential);
  t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
  const call = (method, path, value) => {
    now += 1000;
    return app.handle({ method, path: `/app/v1${path}`,
      headers: { authorization: `Bearer ${credential}`, 'content-type': 'application/json' },
      body: value === undefined ? Buffer.alloc(0) : Buffer.from(JSON.stringify(value)) });
  };
  const create = async () => {
    const requestId = randomUUID();
    const result = call('POST', '/conversations', { requestId, previousConversationId: app.store.active()?.id ?? null, acknowledgeOutstanding: true });
    assert.equal(result.status, 202);
    await app.sessions.idle();
    return call('GET', `/requests/${requestId}`).body.result.conversationId;
  };
  const submit = (id, requestId = randomUUID(), content = 'Original **synthetic** text') =>
    call('POST', `/conversations/${id}/messages`, { requestId, content });
  const lookup = requestId => call('GET', `/requests/${requestId}`);
  return { directory, calls, call, create, submit, lookup, app: () => app,
    advance: ms => { now += ms; }, reopen: () => {
      app.close(); app = new App({ directory, owner: 'fixed-owner', clock: () => now, agent, sessionProvider });
    } };
}

test('acceptance is pending before dispatch and completion metadata survives reopen/lost ack', async t => {
  const f = setup(t);
  const id = await f.create(); const requestId = randomUUID();
  const accepted = f.submit(id, requestId);
  assert.equal(accepted.status, 202);
  assert.equal(accepted.body.state, 'pending');
  assert.equal(f.calls.length, 0);
  assert.equal(f.lookup(requestId).body.requestId, accepted.body.requestId);
  await f.app().executions.idle();
  const done = f.lookup(requestId).body;
  assert.equal(done.state, 'completed');
  assert.match(done.result.replies[0].id, /^m_[a-f0-9]{32}_0$/);
  assert.ok(!JSON.stringify(done).includes('session'));
  f.reopen();
  assert.equal(f.lookup(requestId).body.state, 'completed');
  assert.equal(f.lookup(requestId).body.resultAvailability, 'unavailable');
  assert.equal(f.calls.length, 1);
});

test('same identity suppresses dispatch and exact changed text/conversation conflicts', async t => {
  const f = setup(t);
  const id = await f.create(); const requestId = randomUUID();
  const first = f.submit(id, requestId, '  exact\ntext  ');
  assert.equal(first.status, 202);
  const other = await f.create();
  assert.equal(f.submit(id, requestId, '  exact\ntext  ').body.requestId, first.body.requestId);
  assert.equal(f.submit(id, requestId, 'exact\ntext').body.error.code, 'request_conflict');
  assert.equal(f.submit(other, requestId, '  exact\ntext  ').body.error.code, 'request_conflict');
  await f.app().executions.idle();
  f.reopen();
  assert.equal(f.submit(id, requestId, '  exact\ntext  ').body.state, 'completed');
  assert.equal(f.calls.length, 1);
  assert.equal(f.calls[0].content, '  exact\ntext  ');
  assert.match(f.calls[0].sessionKey, /^mock:cortana:app:/);
});

test('unknown lookup stays unknown and never dispatches or invents a replacement identity', async t => {
  const f = setup(t); const id = await f.create(); const requestId = randomUUID();
  assert.equal(f.lookup(requestId).body.error.code, 'request_unknown');
  assert.equal(f.calls.length, 0);
  assert.equal(f.submit(id, requestId).status, 202);
  await f.app().executions.idle();
  assert.equal(f.lookup(requestId).body.requestId, requestId);
  assert.equal(f.calls.length, 1);
});

test('busy/global bounds reject new identities; accepted work keeps its original binding after another creation', async t => {
  const resolvers = [];
  const f = setup(t, { run: input => new Promise(resolve => resolvers.push(() => resolve(complete(input)))) });
  const first = await f.create(), requestId = randomUUID();
  assert.equal(f.submit(first, requestId).status, 202);
  assert.equal(f.submit(first).body.error.code, 'conversation_busy');
  const second = await f.create();
  assert.equal(f.submit(second).status, 202);
  const third = await f.create();
  assert.equal(f.submit(third).status, 429);
  const originalBinding = f.app().store.conversation(first).session_key;
  assert.equal(f.submit(first, requestId).status, 200);
  assert.equal(f.submit(first).body.error.code, 'stale_conversation');
  assert.equal(f.app().store.conversation(first).session_key, originalBinding);
  await new Promise(setImmediate);
  for (const resolve of resolvers) resolve();
  await f.app().executions.idle();
  assert.equal(f.lookup(requestId).body.state, 'completed');
});

test('ambiguous agent error becomes uncertain, blocks further turns and never retries', async t => {
  let calls = 0;
  const f = setup(t, { run: async () => { calls++; throw new Error('PRIVATE raw tool or token output'); } });
  const id = await f.create(); const requestId = randomUUID();
  assert.equal(f.submit(id, requestId).status, 202);
  await f.app().executions.idle();
  const outcome = f.lookup(requestId);
  assert.equal(outcome.body.state, 'uncertain');
  assert.ok(!JSON.stringify(outcome).includes('PRIVATE'));
  f.reopen();
  assert.equal(f.submit(id, requestId).body.state, 'uncertain');
  assert.equal(f.submit(id).body.error.code, 'conversation_busy');
  assert.equal(calls, 1);
});

test('a documented known failure is distinct from an ambiguous effect', async t => {
  const f = setup(t, { run: async input => ({ ...input, state: 'failed', failureCode: 'agent_failed' }) });
  const id = await f.create(); const requestId = randomUUID();
  f.submit(id, requestId); await f.app().executions.idle();
  assert.equal(f.lookup(requestId).body.state, 'failed');
  assert.equal(f.lookup(requestId).body.failureCode, 'agent_failed');
  assert.equal(f.submit(id).status, 202);
  await f.app().executions.idle();
});

test('acceptance rollback never dispatches or returns false 202', async t => {
  const f = setup(t); const id = await f.create(); const requestId = randomUUID();
  f.app().store.db.exec(`CREATE TRIGGER fail_accept BEFORE INSERT ON executions BEGIN SELECT RAISE(ABORT, 'fixture'); END`);
  assert.equal(f.submit(id, requestId).status, 503);
  assert.equal(f.lookup(requestId).status, 404);
  assert.equal(f.calls.length, 0);
});

test('completion persistence failure becomes uncertain without duplicate dispatch', async t => {
  const f = setup(t); const id = await f.create(); const requestId = randomUUID();
  f.app().store.db.exec(`CREATE TRIGGER fail_complete BEFORE UPDATE ON executions WHEN NEW.state='completed'
    BEGIN SELECT RAISE(ABORT, 'fixture'); END`);
  assert.equal(f.submit(id, requestId).status, 202);
  await f.app().executions.idle();
  assert.equal(f.lookup(requestId).body.state, 'uncertain');
  assert.equal(f.lookup(requestId).body.result, null);
  assert.equal(f.submit(id, requestId).body.state, 'uncertain');
  assert.equal(f.calls.length, 1);
});

test('submission validates UTF8 bytes, exact text and forbidden authority fields', async t => {
  const f = setup(t); const id = await f.create();
  for (const value of [{ requestId: randomUUID(), content: '' }, { requestId: randomUUID(), content: '  ' },
    { requestId: randomUUID(), content: '😀'.repeat(4001) }, { requestId: randomUUID(), content: '\ud800' },
    { requestId: randomUUID(), content: 'valid', toolPolicy: 'admin' }]) {
    assert.equal(f.call('POST', `/conversations/${id}/messages`, value).status, 400);
  }
  assert.equal(f.submit(id, randomUUID(), '😀'.repeat(4000)).status, 202);
  await f.app().executions.idle();
});

test('recovery keeps original owner/target association and rejects request-body/query overrides', async t => {
  const f = setup(t); const id = await f.create(); const requestId = randomUUID();
  f.submit(id, requestId); await f.app().executions.idle();
  const other = await f.create();
  assert.equal(f.lookup(requestId).body.conversationId, id);
  assert.equal(f.call('GET', `/requests/${requestId}?conversationId=${other}`).status, 400);
  assert.equal(f.lookup('bad').status, 400);
  assert.equal(f.call('GET', `/requests/${requestId}?owner=other`).status, 400);
  assert.equal(f.call('GET', `/requests/${requestId}`, {}).status, 400);
});

test('execution metadata does not persist user/reply/tool content or expose binding hashes', async t => {
  const f = setup(t); const id = await f.create(); const requestId = randomUUID();
  const content = 'PRIVATE synthetic payload not a transcript database';
  f.submit(id, requestId, content); await f.app().executions.idle();
  assert.ok(!readFileSync(join(f.directory, 'app.sqlite')).includes(Buffer.from(content)));
  const result = f.lookup(requestId);
  assert.deepEqual(Object.keys(result.body).sort(), ['acceptedAt', 'conversationId', 'failureCode', 'kind', 'requestId', 'result', 'resultAvailability', 'state', 'updatedAt']);
});

test('observation deadline produces uncertainty without cancelling or replaying known work', async t => {
  let finish;
  const f = setup(t, { run: input => new Promise(resolve => { finish = () => resolve(complete(input)); }) });
  const id = await f.create(); const requestId = randomUUID();
  f.submit(id, requestId); await new Promise(setImmediate);
  f.advance(20 * 60 * 1000);
  assert.equal(f.lookup(requestId).body.state, 'uncertain');
  finish();
  await f.app().executions.idle();
  assert.equal(f.lookup(requestId).body.state, 'completed');
});
