import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { App } from '../src/app.mjs';

function setup(t) {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-conversations-'));
  let now = 1_800_000_000_000;
  let app = new App({ directory, owner: 'fixed-owner', clock: () => now });
  const credential = randomBytes(32).toString('base64url');
  app.credentials.enroll(credential);
  t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
  const call = (method, path, value, raw) => {
    now += 1000;
    return app.handle({ method, path: `/app/v1${path}`,
      headers: { authorization: `Bearer ${credential}`, 'content-type': 'application/json' },
      body: raw ?? (value === undefined ? Buffer.alloc(0) : Buffer.from(JSON.stringify(value))) });
  };
  const create = (requestId = randomUUID()) => call('POST', '/conversations', { requestId, previousConversationId: null, acknowledgeOutstanding: false });
  return { call, create, directory, app: () => app, advance: ms => { now += ms; }, reopen: () => {
    app.close(); app = new App({ directory, owner: 'fixed-owner', clock: () => now });
  } };
}

test('create is durable/idempotent and never returns internal owner/session fields', async t => {
  const f = setup(t);
  const requestId = randomUUID();
  const first = f.create(requestId);
  assert.equal(first.status, 202);
  assert.equal(first.body.kind, 'new_chat');
  assert.equal(first.body.result, null);
  await f.app().sessions.idle();
  const id = f.call('GET', `/requests/${requestId}`).body.result.conversationId;
  assert.equal(f.create(requestId).status, 200);
  assert.equal(f.create(requestId).body.result.conversationId, id);
  f.reopen();
  assert.equal(f.create(requestId).body.result.conversationId, id);
  assert.equal(f.app().store.db.prepare('SELECT COUNT(*) AS count FROM conversations WHERE owner=?').get('fixed-owner').count, 1);
});

test('strict creation schemas reject authority overrides, malformed JSON/UTF8 and UUIDs', t => {
  const f = setup(t);
  const invalid = [null, [], {}, { requestId: 'not-a-uuid' },
    { requestId: randomUUID(), agent: 'other' }, { requestId: randomUUID(), session: 'discord' },
    { requestId: randomUUID(), owner: 'other' }, { requestId: randomUUID(), role: 'admin' }];
  for (const value of invalid) {
    const candidate = value && typeof value === 'object' && !Array.isArray(value)
      ? { previousConversationId: null, acknowledgeOutstanding: false, ...value } : value;
    assert.equal(f.call('POST', '/conversations', candidate).status, 400);
  }
  assert.equal(f.call('POST', '/conversations', undefined, Buffer.from('{')).status, 400);
  assert.equal(f.call('POST', '/conversations', undefined, Buffer.from([0xff])).status, 400);
  assert.equal(f.app().store.db.prepare('SELECT COUNT(*) AS count FROM conversations WHERE owner=?').get('fixed-owner').count, 0);
});

test('unknown/foreign conversations and injection-shaped paths fail without leaking authority', async t => {
  const f = setup(t);
  f.create(); await f.app().sessions.idle();
  const id = f.app().store.active().id;
  f.app().store.db.prepare('UPDATE conversations SET owner=? WHERE id=?').run('other-owner', id);
  for (const path of [id, 'discord-session', "' OR 1=1--"]) {
    assert.equal(f.call('POST', `/conversations/${path}/messages`, { requestId: randomUUID(), content: 'No foreign dispatch' }).status, 404);
  }
  assert.equal(f.app().store.db.prepare('SELECT COUNT(*) AS count FROM conversations WHERE owner=?').get('fixed-owner').count, 0);
});

test('SQLite transaction failure cannot report a created conversation', t => {
  const f = setup(t);
  f.app().store.db.exec(`CREATE TRIGGER fail_creation BEFORE INSERT ON creation_operations BEGIN SELECT RAISE(ABORT, 'private fixture'); END`);
  const rejected = f.create();
  assert.equal(rejected.status, 503);
  assert.ok(!JSON.stringify(rejected).includes('private fixture'));
  assert.equal(f.app().store.db.prepare('SELECT COUNT(*) AS count FROM conversations WHERE owner=?').get('fixed-owner').count, 0);
});
