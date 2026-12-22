import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import { mkdtempSync, readFileSync, readdirSync, copyFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { App } from '../src/app.mjs';
import { FakeSessions } from '../src/sessions.mjs';

const visible = content => ({ kind: 'assistant', visibility: 'visible', complete: true, content });
function setup(t, run = async input => ({ ...input, state: 'completed', replies: [visible('Complete current reply')] })) {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-current-results-'));
  let now = 1_800_000_000_000;
  let calls = 0;
  const agent = { run: input => { calls++; return run(input); } };
  const options = { directory, owner: 'fixed-owner', clock: () => now, agent, sessionProvider: new FakeSessions() };
  let app = new App(options);
  const credential = randomBytes(32).toString('base64url');
  app.credentials.enroll(credential);
  t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
  const call = (method, path, value) => {
    now += 1000;
    return app.handle({ method, path: '/app/v1' + path,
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
  const submit = (id, requestId, content = '  PRIVATE_INPUT_SENTINEL\n ') => call('POST', `/conversations/${id}/messages`, { requestId, content });
  const lookup = requestId => call('GET', `/requests/${requestId}`);
  return { directory, credential, call, create, submit, lookup, calls: () => calls, app: () => app,
    reopen: () => { app.close(); app = new App(options); } };
}

test('retained safety: wrong target and foreign owner cannot access or dispatch an accepted request', async t => {
  const f = setup(t); const id = await f.create(), requestId = randomUUID();
  assert.equal(f.submit(id, requestId).status, 202);
  await f.app().executions.idle();
  const other = await f.create();
  assert.equal(f.call('GET', `/conversations/${other}/requests/${requestId}`).status, 404);
  assert.equal(f.lookup(requestId).body.conversationId, id);
  assert.equal(f.submit(other, requestId).body.error.code, 'request_conflict');
  f.app().store.db.prepare('UPDATE conversations SET owner=? WHERE id=?').run('foreign-owner', id);
  assert.equal(f.lookup(requestId).status, 404);
  assert.equal(f.submit(id, randomUUID()).status, 404);
  assert.equal(f.calls(), 1);
});

test('retained safety: rollback before acceptance never dispatches and preserves the original binding', async t => {
  const f = setup(t); const id = await f.create(), requestId = randomUUID();
  const binding = { ...f.app().store.conversation(id) };
  f.app().store.db.exec(`CREATE TRIGGER fail_current_accept BEFORE INSERT ON executions BEGIN SELECT RAISE(ABORT, 'PRIVATE_ERROR'); END`);
  assert.equal(f.submit(id, requestId).status, 503);
  await f.app().executions.idle();
  assert.equal(f.calls(), 0);
  assert.equal(f.lookup(requestId).status, 404);
  assert.deepEqual({ ...f.app().store.conversation(id) }, binding);
});

test('complete multipart output is request-bound, ordered, untruncated and sanitized', async t => {
  const parts = ['# Complete Markdown VISIBLE_RESPONSE_SENTINEL\n\n' + 'Long visible reply. '.repeat(230000), 'Second complete part'];
  const f = setup(t, async input => ({ ...input, state: 'completed', replies: [
    visible(parts[0]), { kind: 'reasoning', visibility: 'visible', complete: true, content: 'PRIVATE_INTERNAL' },
    { kind: 'tool_result', visibility: 'visible', complete: true, content: 'PRIVATE_TOOL' },
    { ...visible('PRIVATE_HIDDEN'), visibility: 'hidden' }, visible(parts[1])
  ], reasoning: 'PRIVATE_INTERNAL', toolPayload: { secret: 'PRIVATE_TOOL' } }));
  const id = await f.create(), requestId = randomUUID();
  const accepted = f.submit(id, requestId);
  assert.equal(accepted.body.kind, 'message');
  assert.equal(accepted.body.resultAvailability, 'pending');
  assert.equal(accepted.body.result, null);
  await f.app().executions.idle();
  const done = f.lookup(requestId);
  assert.equal(done.body.state, 'completed');
  assert.equal(done.body.requestId, requestId);
  assert.equal(done.body.conversationId, id);
  assert.equal(done.body.resultAvailability, 'ready');
  assert.deepEqual(done.body.result.replies.map(part => part.content), parts);
  for (const reply of done.body.result.replies) assert.deepEqual(Object.keys(reply).sort(), ['content', 'id']);
  assert.equal(new Set(done.body.result.replies.map(part => part.id)).size, 2);
  assert.ok(!JSON.stringify(done).includes('PRIVATE_'));
  assert.deepEqual(f.lookup(requestId).body, done.body);
  const duplicate = f.submit(id, requestId);
  assert.equal(duplicate.status, 200);
  assert.deepEqual(duplicate.body, done.body);
  assert.equal(f.calls(), 1);
  for (const name of readdirSync(f.directory)) {
    const bytes = readFileSync(join(f.directory, name));
    for (const sentinel of ['PRIVATE_INPUT_SENTINEL', 'PRIVATE_INTERNAL', 'PRIVATE_TOOL', 'VISIBLE_RESPONSE_SENTINEL', parts[0], parts[1]]) {
      assert.ok(!bytes.includes(Buffer.from(sentinel)), `${name} persisted content`);
    }
  }
});

test('verified completion with unavailable or incomplete text stays completed, never a partial response', async t => {
  for (const replies of [undefined, [], [visible(''), { ...visible('TRUNCATED_SNAPSHOT'), complete: false }], [visible('\ud800')]]) {
    const f = setup(t, async input => ({ ...input, state: 'completed', replies }));
    const id = await f.create(), requestId = randomUUID(); f.submit(id, requestId);
    await f.app().executions.idle();
    const done = f.lookup(requestId).body;
    assert.equal(done.state, 'completed');
    assert.equal(done.resultAvailability, 'unavailable');
    assert.equal(done.result, null);
    assert.ok(!JSON.stringify(done).includes('TRUNCATED_SNAPSHOT'));
    assert.equal(f.submit(id, requestId).body.state, 'completed');
    assert.equal(f.calls(), 1);
  }
});

test('reply loss on restart or metadata-only restore preserves verified completion and duplicate protection', async t => {
  const f = setup(t); const id = await f.create(), requestId = randomUUID();
  f.submit(id, requestId); await f.app().executions.idle();
  const metadata = { ...f.app().store.db.prepare('SELECT * FROM executions WHERE request_id=?').get(requestId) };
  f.reopen();
  const lost = f.lookup(requestId).body;
  assert.equal(lost.state, 'completed');
  assert.equal(lost.resultAvailability, 'unavailable');
  assert.equal(lost.result, null);
  assert.equal(f.submit(id, requestId).body.state, 'completed');
  assert.equal(f.calls(), 1);
  assert.equal(f.app().executions.row(metadata.id).payload_binding, metadata.payload_binding);
  f.app().close();
  const restoredDirectory = mkdtempSync(join(tmpdir(), 'cortana-current-restore-'));
  t.after(() => rmSync(restoredDirectory, { recursive: true, force: true }));
  copyFileSync(join(f.directory, 'app.sqlite'), join(restoredDirectory, 'app.sqlite'));
  const restored = new App({ directory: restoredDirectory, owner: 'fixed-owner', agent: { run: () => assert.fail('Restore replayed') } });
  t.after(() => restored.close());
  restored.credentials.enroll(f.credential);
  const response = restored.handle({ method: 'GET', path: `/app/v1/requests/${requestId}`,
    headers: { authorization: `Bearer ${f.credential}` }, body: Buffer.alloc(0) });
  assert.equal(response.body.state, 'completed');
  assert.equal(response.body.resultAvailability, 'unavailable');
});

for (const field of ['requestId', 'sessionKey', 'executionId']) {
  test(`mismatched ${field} cannot supply another operation's result or verified completion`, async t => {
    const f = setup(t, async input => ({ ...input, [field]: 'foreign', state: 'completed', replies: [visible('PRIVATE_WRONG_OPERATION')] }));
    const id = await f.create(), requestId = randomUUID(); f.submit(id, requestId);
    await f.app().executions.idle();
    const result = f.lookup(requestId).body;
    assert.equal(result.state, 'uncertain');
    assert.equal(result.resultAvailability, 'not_applicable');
    assert.equal(result.result, null);
    assert.ok(!JSON.stringify(result).includes('PRIVATE_'));
    assert.equal(f.submit(id, requestId).body.state, 'uncertain');
    assert.equal(f.calls(), 1);
  });
}

test('unknown lookup and failed status never invent text or allow execution replay', async t => {
  const f = setup(t, async input => ({ ...input, state: 'failed', failureCode: 'agent_failed' }));
  const id = await f.create(), requestId = randomUUID();
  assert.equal(f.lookup(requestId).body.error.code, 'request_unknown');
  assert.equal(f.calls(), 0);
  f.submit(id, requestId); await f.app().executions.idle();
  const failed = f.lookup(requestId).body;
  assert.equal(failed.state, 'failed');
  assert.equal(failed.result, null);
  assert.equal(failed.resultAvailability, 'not_applicable');
  assert.equal(f.submit(id, requestId).body.state, 'failed');
  assert.equal(f.calls(), 1);
});
