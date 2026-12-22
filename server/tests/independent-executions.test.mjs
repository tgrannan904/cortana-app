import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import { mkdtempSync, readFileSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { App } from '../src/app.mjs';
import { FakeSessions } from '../src/sessions.mjs';

function setup(t) {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-independent-'));
  let now = 1_800_000_000_000;
  const provider = new FakeSessions(), calls = [], finishes = new Map();
  let uncertain = false;
  const agent = { run: input => {
    calls.push(input);
    if (uncertain) return Promise.reject(Error('PRIVATE_AGENT_FAILURE'));
    return new Promise(resolve => finishes.set(input.requestId, (state = 'completed') => resolve({ ...input, state,
      failureCode: state === 'failed' ? 'agent_failed' : null,
      replies: [{ kind: 'assistant', visibility: 'visible', complete: true, content: `PRIVATE_RESPONSE_${input.requestId}` }] })));
  } };
  const options = { directory, owner: 'fixed-owner', clock: () => now, sessionProvider: provider, agent };
  let app = new App(options);
  const credential = randomBytes(32).toString('base64url'); app.credentials.enroll(credential);
  t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
  const call = (method, path, value) => {
    now += 1000;
    return app.handle({ method, path: '/app/v1' + path,
      headers: { authorization: `Bearer ${credential}`, 'content-type': 'application/json' },
      body: value === undefined ? Buffer.alloc(0) : Buffer.from(JSON.stringify(value)) });
  };
  const create = async (previous = null, ack = false) => {
    const value = { requestId: randomUUID(), previousConversationId: previous, acknowledgeOutstanding: ack };
    assert.equal(call('POST', '/conversations', value).status, 202); await app.sessions.idle();
    return call('GET', `/requests/${value.requestId}`).body.result.conversationId;
  };
  const submit = (id, requestId = randomUUID(), content = 'PRIVATE_ORIGINAL_INPUT') => call('POST', `/conversations/${id}/messages`, { requestId, content });
  return { app: () => app, provider, calls, finishes, directory, call, create, submit,
    lookup: requestId => call('GET', `/requests/${requestId}`), fail: () => { uncertain = true; },
    reopen: () => { app.close(); app = new App(options); } };
}

for (const phase of ['pending', 'running', 'uncertain']) {
  test(`New Chat preserves ${phase} work; fresh stale intents fail and old replies stay bound to the old chat`, async t => {
    const f = setup(t), first = await f.create(), requestId = randomUUID();
    if (phase === 'uncertain') f.fail();
    f.submit(first, requestId);
    if (phase === 'running') await new Promise(setImmediate);
    if (phase === 'uncertain') await f.app().executions.idle();
    assert.equal(f.lookup(requestId).body.state, phase);
    const blocked = f.call('POST', '/conversations', { requestId: randomUUID(), previousConversationId: first, acknowledgeOutstanding: false });
    assert.equal(blocked.body.error.code, 'outstanding_confirmation_required');
    const binding = { ...f.app().store.conversation(first) };
    const second = await f.create(first, true);
    const native = { ...f.provider.read({ sessionKey: binding.session_key }) };
    assert.equal(f.submit(first, requestId).status, 200);
    assert.equal(f.submit(first, requestId, 'Conflicting content').body.error.code, 'request_conflict');
    assert.equal(f.submit(second, requestId).body.error.code, 'request_conflict');
    const lateId = randomUUID();
    assert.equal(f.submit(first, lateId).body.error.code, 'stale_conversation');
    assert.equal(f.lookup(lateId).body.error.code, 'request_unknown');
    assert.equal(f.calls.length, 1);
    if (phase !== 'uncertain') {
      f.finishes.get(requestId)(); await f.app().executions.idle();
      const done = f.lookup(requestId).body;
      assert.equal(done.conversationId, first);
      assert.equal(done.state, 'completed');
      assert.equal(done.result.replies[0].content, `PRIVATE_RESPONSE_${requestId}`);
      assert.equal(f.calls[0].expectedExistingSessionId, binding.session_id);
    } else {
      f.provider.records.delete(binding.session_key);
      assert.equal(f.lookup(requestId).body.state, 'uncertain');
      assert.equal(f.submit(first, requestId).body.state, 'uncertain');
      assert.equal(f.calls.length, 1);
    }
    const active = f.call('GET', `/conversations/${second}`);
    assert.deepEqual(active.body, { conversationId: second, availability: 'available' });
    assert.ok(!JSON.stringify(active).includes('PRIVATE_RESPONSE_'));
    if (phase !== 'uncertain') assert.deepEqual(f.provider.read({ sessionKey: binding.session_key }), native);
    for (const name of readdirSync(f.directory)) {
      const bytes = readFileSync(join(f.directory, name));
      assert.ok(!bytes.includes(Buffer.from('PRIVATE_ORIGINAL_INPUT')));
      assert.ok(!bytes.includes(Buffer.from('PRIVATE_RESPONSE_')));
    }
  });
}

test('global slots and uncertain old operations remain occupied across repeated New Chat transitions', async t => {
  const f = setup(t), first = await f.create(), a = randomUUID();
  f.submit(first, a); await new Promise(setImmediate);
  const second = await f.create(first, true), b = randomUUID();
  f.submit(second, b); await new Promise(setImmediate);
  const third = await f.create(second, true), c = randomUUID();
  assert.equal(f.submit(third, c).status, 429);
  assert.equal(f.calls.length, 2);
  assert.equal(f.submit(first, a).status, 200);
  assert.equal(f.submit(second, b).status, 200);
  f.finishes.get(b)('failed'); await new Promise(setImmediate);
  assert.equal(f.lookup(b).body.state, 'failed');
  assert.equal(f.submit(third, c).status, 202); await new Promise(setImmediate);
  assert.equal(f.calls.length, 3);
  f.finishes.get(a)(); f.finishes.get(c)(); await f.app().executions.idle();
  assert.equal(f.lookup(a).body.conversationId, first);
  assert.equal(f.lookup(c).body.conversationId, third);
  assert.notEqual(f.lookup(a).body.result.replies[0].content, f.lookup(c).body.result.replies[0].content);
});

test('restart retains the new active binding and uncertain old execution without redispatch or content reload', async t => {
  const f = setup(t), first = await f.create(), requestId = randomUUID();
  f.submit(first, requestId); await new Promise(setImmediate);
  const second = await f.create(first, true);
  f.reopen();
  assert.equal(f.call('GET', `/conversations/${second}`).body.availability, 'available');
  assert.equal(f.lookup(requestId).body.conversationId, first);
  assert.equal(f.lookup(requestId).body.state, 'uncertain');
  assert.equal(f.lookup(requestId).body.result, null);
  assert.equal(f.submit(first, requestId).body.state, 'uncertain');
  assert.equal(f.submit(first).body.error.code, 'stale_conversation');
  assert.equal(f.calls.length, 1);
});

test('session identity changes prevent fresh dispatch but never rewrite a known terminal outcome', async t => {
  const f = setup(t), id = await f.create(), requestId = randomUUID();
  f.submit(id, requestId); await new Promise(setImmediate); f.finishes.get(requestId)(); await f.app().executions.idle();
  const binding = f.app().store.conversation(id), record = f.provider.records.get(binding.session_key);
  f.provider.records.set(binding.session_key, { ...record, sessionId: randomUUID() });
  assert.equal(f.call('GET', `/conversations/${id}`).body.availability, 'unavailable');
  assert.equal(f.lookup(requestId).body.state, 'completed');
  assert.equal(f.submit(id, requestId).status, 200);
  assert.equal(f.submit(id).body.error.code, 'binding_changed');
  assert.equal(f.calls.length, 1);
});

test('an accepted queued turn revalidates its original session before dispatch without creating a replacement', async t => {
  const f = setup(t), id = await f.create(), requestId = randomUUID();
  assert.equal(f.submit(id, requestId).status, 202);
  f.provider.records.delete(f.app().store.conversation(id).session_key);
  await new Promise(setImmediate);
  if (f.finishes.has(requestId)) f.finishes.get(requestId)();
  await f.app().executions.idle();
  assert.equal(f.calls.length, 0);
  assert.equal(f.lookup(requestId).body.state, 'failed');
  assert.equal(f.lookup(requestId).body.failureCode, 'binding_changed');
  assert.equal(f.app().store.active().id, id);
  assert.equal(f.provider.records.size, 0);
});

test('queued execution pins the admitted physical identity even if the stored mapping is rebound before dispatch', async t => {
  const f = setup(t), id = await f.create(), requestId = randomUUID();
  const binding = f.app().store.conversation(id);
  f.submit(id, requestId);
  const changed = randomUUID();
  f.app().store.db.prepare('UPDATE conversations SET session_id=? WHERE id=?').run(changed, id);
  f.provider.records.set(binding.session_key, { ...f.provider.records.get(binding.session_key), sessionId: changed });
  await new Promise(setImmediate);
  if (f.finishes.has(requestId)) f.finishes.get(requestId)();
  await f.app().executions.idle();
  assert.equal(f.calls.length, 0);
  assert.equal(f.lookup(requestId).body.state, 'failed');
  assert.equal(f.lookup(requestId).body.failureCode, 'binding_changed');
});
