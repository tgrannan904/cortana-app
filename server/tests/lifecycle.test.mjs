import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import { mkdtempSync, rmSync, openSync, closeSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { App } from '../src/app.mjs';
import { DatabaseSync } from 'node:sqlite';

class SyntheticSessions {
  records = new Map(); calls = []; paused = false; releases = []; readFailure = false;
  async create(input) {
    this.calls.push(input);
    if (this.paused) await new Promise(resolve => this.releases.push(resolve));
    const record = { sessionKey: input.sessionKey, sessionId: randomUUID(), agentId: 'cortana', lifecycleRevision: '1' };
    this.records.set(record.sessionKey, record);
    return { ...record };
  }
  read({ sessionKey }) { if (this.readFailure) throw Error('PRIVATE_PROVIDER_ERROR'); return this.records.get(sessionKey) ?? null; }
}
function setup(t, extra = {}) {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-lifecycle-'));
  let now = 1_800_000_000_000;
  const provider = new SyntheticSessions();
  const options = { directory, owner: 'fixed-owner', clock: () => now, sessionProvider: provider, ...extra };
  let app = new App(options);
  const credential = randomBytes(32).toString('base64url'); app.credentials.enroll(credential);
  t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
  const call = (method, path, value) => {
    now += 1000;
    return app.handle({ method, path: '/app/v1' + path,
      headers: { authorization: `Bearer ${credential}`, 'content-type': 'application/json' },
      body: value === undefined ? Buffer.alloc(0) : Buffer.from(JSON.stringify(value)) });
  };
  const intent = (previousConversationId = null) => ({ requestId: randomUUID(), previousConversationId, acknowledgeOutstanding: false });
  const create = async (previous = null) => {
    const value = intent(previous), accepted = call('POST', '/conversations', value);
    assert.equal(accepted.status, 202);
    assert.equal(accepted.body.kind, 'new_chat');
    assert.equal(accepted.body.conversationId, null);
    assert.equal(accepted.body.state, 'pending');
    await app.sessions.idle();
    const done = call('GET', `/requests/${value.requestId}`);
    assert.equal(done.body.state, 'completed');
    return { id: done.body.result.conversationId, value, operation: done.body };
  };
  return { directory, call, intent, create, provider, app: () => app, reopen: () => {
    app.close(); app = new App(options);
  } };
}

test('one durable active binding resumes empty; repeated New Chat never reactivates an older session', async t => {
  const f = setup(t), first = await f.create();
  const firstRecord = { ...f.app().store.conversation(first.id) };
  assert.deepEqual(f.call('GET', `/conversations/${first.id}`).body, { conversationId: first.id, availability: 'available' });
  f.reopen();
  assert.equal(f.call('GET', `/conversations/${first.id}`).body.availability, 'available');
  assert.equal(f.provider.calls.length, 1);
  const second = await f.create(first.id);
  assert.notEqual(first.id, second.id);
  assert.equal(f.call('GET', `/conversations/${first.id}`).body.error.code, 'stale_conversation');
  const duplicate = f.call('POST', '/conversations', first.value);
  assert.equal(duplicate.status, 200);
  assert.deepEqual(duplicate.body, first.operation);
  assert.equal(f.app().store.active().id, second.id);
  assert.deepEqual({ ...f.app().store.conversation(first.id) }, firstRecord);
  assert.equal(f.provider.records.size, 2);
  assert.equal(f.provider.calls.length, 2);
  assert.ok(!JSON.stringify(duplicate).includes('session'));
});

test('concurrent duplicate creation claims one attempt; a competing identity cannot dispatch', async t => {
  const f = setup(t); f.provider.paused = true;
  const value = f.intent();
  assert.equal(f.call('POST', '/conversations', value).status, 202);
  assert.equal(f.call('POST', '/conversations', value).status, 200);
  assert.equal(f.call('POST', '/conversations', f.intent()).body.error.code, 'busy');
  await new Promise(setImmediate);
  assert.equal(f.provider.calls.length, 1);
  f.provider.releases.shift()(); await f.app().sessions.idle();
  const completed = f.call('GET', `/requests/${value.requestId}`).body;
  assert.equal(completed.state, 'completed');
  assert.equal(f.provider.records.size, 1);
  assert.equal(f.call('POST', '/conversations', value).body.result.conversationId, completed.conversationId);
});

test('stale New Chat compare-and-set and changed duplicate input cannot replace the active binding', async t => {
  const f = setup(t), first = await f.create(), second = await f.create(first.id);
  assert.equal(f.call('POST', '/conversations', f.intent(first.id)).body.error.code, 'stale_conversation');
  assert.equal(f.call('POST', '/conversations', f.intent()).body.error.code, 'stale_conversation');
  assert.equal(f.call('POST', '/conversations', { ...second.value, acknowledgeOutstanding: true }).body.error.code, 'request_conflict');
  assert.equal(f.app().store.active().id, second.id);
  assert.equal(f.provider.calls.length, 2);
});

test('missing/rebound synthetic sessions are disclosed without mutation, replacement or hidden data', async t => {
  const f = setup(t), first = await f.create();
  const key = f.app().store.conversation(first.id).session_key;
  const original = f.provider.records.get(key);
  for (const record of [null, { ...original, sessionId: randomUUID() }, { ...original, agentId: 'other' }, { ...original, lifecycleRevision: '2' }]) {
    f.provider.records.set(key, record);
    assert.deepEqual(f.call('GET', `/conversations/${first.id}`).body, { conversationId: first.id, availability: 'unavailable' });
    assert.equal(f.app().store.active().id, first.id);
  }
  f.provider.readFailure = true;
  const unavailable = f.call('GET', `/conversations/${first.id}`);
  assert.equal(unavailable.status, 503);
  assert.ok(!JSON.stringify(unavailable).includes('PRIVATE_'));
  assert.equal(f.provider.calls.length, 1);
  assert.equal(f.call('GET', '/conversations/unknown').body.error.code, 'conversation_not_found');
  f.app().store.db.prepare('UPDATE conversations SET owner=? WHERE id=?').run('foreign-owner', first.id);
  assert.equal(f.call('GET', `/conversations/${first.id}`).body.error.code, 'conversation_not_found');
});

test('acceptance transaction failure dispatches zero creations; completion failure preserves the old active target', async t => {
  const f = setup(t), first = await f.create();
  f.app().store.db.exec(`CREATE TRIGGER reject_creation_accept BEFORE INSERT ON creation_operations BEGIN SELECT RAISE(ABORT, 'PRIVATE_SQL_ERROR'); END`);
  const rejected = f.call('POST', '/conversations', f.intent(first.id));
  assert.equal(rejected.status, 503);
  assert.equal(f.provider.calls.length, 1);
  f.app().store.db.exec('DROP TRIGGER reject_creation_accept');
  f.app().store.db.exec(`CREATE TRIGGER reject_binding_commit BEFORE INSERT ON conversations BEGIN SELECT RAISE(ABORT, 'PRIVATE_SQL_ERROR'); END`);
  const value = f.intent(first.id);
  assert.equal(f.call('POST', '/conversations', value).status, 202);
  await f.app().sessions.idle();
  const uncertain = f.call('GET', `/requests/${value.requestId}`).body;
  assert.equal(uncertain.state, 'uncertain');
  assert.equal(uncertain.conversationId, null);
  assert.equal(f.app().store.active().id, first.id);
  assert.equal(f.call('POST', '/conversations', value).body.state, 'uncertain');
  assert.equal(f.provider.calls.length, 2);
  assert.ok(!JSON.stringify(uncertain).includes('PRIVATE_'));
});

test('interrupted creation remains uncertain across restart; late completion and duplicates cannot recreate or switch', async t => {
  const f = setup(t), first = await f.create(); f.provider.paused = true;
  const old = f.app(), value = f.intent(first.id);
  f.call('POST', '/conversations', value); await new Promise(setImmediate);
  f.reopen();
  assert.equal(f.call('GET', `/requests/${value.requestId}`).body.state, 'uncertain');
  assert.equal(f.call('POST', '/conversations', value).body.state, 'uncertain');
  assert.equal(f.call('POST', '/conversations', f.intent(first.id)).body.error.code, 'busy');
  f.provider.releases.shift()(); await old.sessions.idle();
  assert.equal(f.app().store.active().id, first.id);
  assert.equal(f.provider.calls.length, 2);
  assert.equal(f.provider.records.size, 2);
});

test('late factory completion cannot overwrite a newer active pointer', async t => {
  const f = setup(t), first = await f.create(), second = await f.create(first.id);
  f.provider.paused = true; const value = f.intent(second.id);
  f.call('POST', '/conversations', value); await new Promise(setImmediate);
  // Simulate an independent authorized pointer change while the factory is suspended.
  f.app().store.db.prepare('UPDATE active_conversations SET conversation_id=? WHERE owner=?').run(first.id, 'fixed-owner');
  f.provider.releases.shift()(); await f.app().sessions.idle();
  assert.equal(f.app().store.active().id, first.id);
  assert.equal(f.call('GET', `/requests/${value.requestId}`).body.state, 'uncertain');
  assert.equal(f.provider.records.size, 3);
});

test('creation and message intents share an owner-wide request namespace', async t => {
  const f = setup(t), first = await f.create();
  assert.equal(f.call('POST', `/conversations/${first.id}/messages`, { requestId: first.value.requestId, content: 'Must conflict' }).body.error.code, 'request_conflict');
  const requestId = randomUUID();
  f.call('POST', `/conversations/${first.id}/messages`, { requestId, content: 'Ordinary message' });
  await f.app().executions.idle();
  assert.equal(f.call('POST', '/conversations', { ...f.intent(first.id), requestId }).body.error.code, 'request_conflict');
  assert.equal(f.provider.calls.length, 1);
});

test('unbounded or malformed synthetic identity metadata cannot be committed as a session', async t => {
  for (const field of ['sessionId', 'lifecycleRevision']) {
    const f = setup(t), first = await f.create();
    const original = f.provider.create.bind(f.provider);
    f.provider.create = async input => {
      const record = { ...await original(input), [field]: 'PRIVATE_BAD_METADATA'.repeat(1000) };
      f.provider.records.set(record.sessionKey, record); return record;
    };
    const value = f.intent(first.id); f.call('POST', '/conversations', value);
    await f.app().sessions.idle();
    assert.equal(f.call('GET', `/requests/${value.requestId}`).body.state, 'uncertain');
    assert.equal(f.app().store.active().id, first.id);
  }
});

test('completed creation lookup cannot reveal an association reassigned to a foreign owner', async t => {
  const f = setup(t), first = await f.create();
  f.app().store.db.prepare('UPDATE conversations SET owner=? WHERE id=?').run('foreign-owner', first.id);
  assert.equal(f.call('GET', `/requests/${first.value.requestId}`).status, 404);
  assert.equal(f.call('GET', `/requests/${first.value.requestId}`).body.error.code, 'request_unknown');
  assert.equal(f.call('POST', '/conversations', first.value).status, 404);
  assert.equal(f.provider.calls.length, 1);
});

test('legacy metadata is preserved without adopting an old session or reusing its creation identity', async t => {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-legacy-binding-'));
  t.after(() => rmSync(directory, { recursive: true, force: true }));
  const path = join(directory, 'app.sqlite'); closeSync(openSync(path, 'wx', 0o600));
  const db = new DatabaseSync(path), oldId = 'c_legacy', oldRequest = randomUUID(), oldKey = 'mock:cortana:app:legacy';
  db.exec(`CREATE TABLE conversations (id TEXT PRIMARY KEY, owner TEXT NOT NULL, create_request TEXT NOT NULL,
    session_key TEXT NOT NULL UNIQUE, title TEXT NOT NULL, archived INTEGER NOT NULL,
    created_at TEXT NOT NULL, updated_at TEXT NOT NULL, UNIQUE(owner,create_request))`);
  db.prepare('INSERT INTO conversations VALUES (?,?,?,?,?,?,?,?)').run(oldId, 'fixed-owner', oldRequest, oldKey, '', 0, '2026-12-21', '2026-12-21'); db.close();
  const provider = new SyntheticSessions();
  const originalNative = { sessionKey: oldKey, sessionId: randomUUID(), agentId: 'cortana', lifecycleRevision: '1' };
  provider.records.set(oldKey, originalNative);
  const app = new App({ directory, owner: 'fixed-owner', sessionProvider: provider }); t.after(() => app.close());
  const credential = randomBytes(32).toString('base64url'); app.credentials.enroll(credential);
  const headers = { authorization: `Bearer ${credential}`, 'content-type': 'application/json' };
  const call = (method, path, value) => app.handle({ method, path: '/app/v1' + path, headers,
    body: value === undefined ? Buffer.alloc(0) : Buffer.from(JSON.stringify(value)) });
  assert.equal(app.store.active(), null);
  assert.equal(call('GET', `/conversations/${oldId}`).body.error.code, 'stale_conversation');
  assert.equal(call('POST', '/conversations', { requestId: oldRequest, previousConversationId: null, acknowledgeOutstanding: false }).body.error.code, 'request_conflict');
  assert.equal(provider.calls.length, 0);
  const before = { ...app.store.conversation(oldId) };
  assert.equal(call('POST', '/conversations', { requestId: randomUUID(), previousConversationId: null, acknowledgeOutstanding: false }).status, 202);
  await app.sessions.idle();
  assert.notEqual(app.store.active().id, oldId);
  assert.deepEqual({ ...app.store.conversation(oldId) }, before);
  assert.deepEqual(provider.read({ sessionKey: oldKey }), originalNative);
  assert.equal(provider.calls.length, 1);
});
