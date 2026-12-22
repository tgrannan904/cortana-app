import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import { mkdtempSync, readFileSync, existsSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { App } from '../src/app.mjs';

for (const phase of ['afterAcceptance', 'afterRunning', 'afterEffect']) {
  test(`SIGKILL ${phase}: durable identity becomes uncertain and is never redispatched`, async t => {
    const directory = mkdtempSync(join(tmpdir(), 'cortana-crash-'));
    const credential = randomBytes(32).toString('base64url');
    let app = new App({ directory, owner: 'fixed-owner' });
    app.credentials.enroll(credential);
    t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
    const call = (method, path, value) => app.handle({ method, path: `/app/v1${path}`,
      headers: { authorization: `Bearer ${credential}`, 'content-type': 'application/json' },
      body: value ? Buffer.from(JSON.stringify(value)) : Buffer.alloc(0) });
    call('POST', '/conversations', { requestId: randomUUID(), previousConversationId: null, acknowledgeOutstanding: false });
    await app.sessions.idle();
    const id = app.store.active().id;
    const binding = app.store.conversation(id);
    const record = JSON.stringify({ sessionKey: binding.session_key, sessionId: binding.session_id, lifecycleRevision: binding.lifecycle_revision, agentId: 'cortana' });
    const requestId = randomUUID();
    app.close();
    const crashed = spawnSync(process.execPath, ['tests/helpers/crash-child.mjs', directory, id, requestId, phase, record],
      { timeout: 5000, encoding: 'utf8' });
    assert.equal(crashed.signal, 'SIGKILL');
    assert.equal(crashed.error, undefined);
    let dispatchedAgain = 0;
    app = new App({ directory, owner: 'fixed-owner', agent: { run: async () => { dispatchedAgain++; } } });
    const recovered = call('GET', `/requests/${requestId}`);
    assert.equal(recovered.status, 200);
    assert.equal(recovered.body.state, 'uncertain');
    assert.equal(recovered.body.failureCode, 'interrupted');
    const replay = call('POST', `/conversations/${id}/messages`, { requestId, content: 'Synthetic crash-boundary turn' });
    assert.equal(replay.status, 200);
    assert.equal(replay.body.requestId, recovered.body.requestId);
    assert.equal(replay.body.state, 'uncertain');
    const fresh = call('POST', `/conversations/${id}/messages`, { requestId: randomUUID(), content: 'Different turn' });
    assert.equal(fresh.body.error.code, 'conversation_busy');
    await app.executions.idle();
    assert.equal(dispatchedAgain, 0);
    const effects = join(directory, 'synthetic-effects');
    assert.equal(existsSync(effects) ? readFileSync(effects, 'utf8') : '', phase === 'afterEffect' ? 'effect\n' : '');
  });
}

for (const phase of ['afterCreationAcceptance', 'afterCreationRunning', 'afterCreationEffect']) {
  test(`SIGKILL ${phase}: creation identity survives without replacement or a second factory call`, async t => {
    const directory = mkdtempSync(join(tmpdir(), 'cortana-create-crash-'));
    const credential = randomBytes(32).toString('base64url');
    let app = new App({ directory, owner: 'fixed-owner' }); app.credentials.enroll(credential);
    t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
    const value = { requestId: randomUUID(), previousConversationId: null, acknowledgeOutstanding: false };
    const headers = { authorization: `Bearer ${credential}`, 'content-type': 'application/json' };
    const call = (method, path, value) => app.handle({ method, path: '/app/v1' + path, headers,
      body: value === undefined ? Buffer.alloc(0) : Buffer.from(JSON.stringify(value)) });
    call('POST', '/conversations', value); await app.sessions.idle();
    const previous = app.store.active().id, requestId = randomUUID(); app.close();
    const crashed = spawnSync(process.execPath, ['tests/helpers/creation-crash-child.mjs', directory, previous, requestId, phase],
      { timeout: 5000, encoding: 'utf8' });
    assert.equal(crashed.error, undefined); assert.equal(crashed.signal, 'SIGKILL');
    let dispatches = 0;
    app = new App({ directory, owner: 'fixed-owner', sessionProvider: { create: () => { dispatches++; }, read: () => null } });
    assert.equal(call('GET', `/requests/${requestId}`).body.state, 'uncertain');
    assert.equal(call('POST', '/conversations', { requestId, previousConversationId: previous, acknowledgeOutstanding: false }).body.state, 'uncertain');
    await app.sessions.idle();
    assert.equal(app.store.active().id, previous); assert.equal(dispatches, 0);
    const effects = join(directory, 'creation-effects');
    assert.equal(existsSync(effects) ? readFileSync(effects, 'utf8') : '', phase === 'afterCreationEffect' ? 'created\n' : '');
  });
}
