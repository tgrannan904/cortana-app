import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, readdirSync, rmSync, statSync, chmodSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { randomBytes } from 'node:crypto';
import { App } from '../src/app.mjs';

const token = () => randomBytes(32).toString('base64url');
function setup(t, options = {}) {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-auth-'));
  const app = new App({ directory, owner: 'fixed-owner', ...options });
  const credential = token();
  app.credentials.enroll(credential);
  t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
  const request = (overrides = {}) => app.handle({ method: 'GET', path: '/app/v1/health',
    headers: { authorization: `Bearer ${credential}` }, body: Buffer.alloc(0), ...overrides });
  return { app, credential, request, directory };
}

test('readiness authenticates and returns only the fixed safe shape', t => {
  const { request } = setup(t);
  const result = request();
  assert.equal(result.status, 200);
  assert.deepEqual(result.body, { status: 'ready' });
  assert.equal(result.headers['Cache-Control'], 'no-store');
  assert.equal(result.headers['Content-Type'], 'application/json');
});

test('all routes require a valid app bearer credential', t => {
  const { request } = setup(t);
  for (const path of ['/app/v1/health', '/app/v1/conversations', '/gateway']) {
    for (const authorization of ['', 'Basic abc', `Bearer ${token()}`, 'Bearer x\ny']) {
      const result = request({ path, headers: { authorization } });
      assert.equal(result.status, 401);
      assert.equal(result.body.error.code, 'unauthorized');
    }
  }
});

test('manual replacement and revocation keep the same owner across app instances', t => {
  const { app, credential, request, directory } = setup(t);
  const replacement = token();
  app.credentials.enroll(replacement);
  const reopened = new App({ directory, owner: 'fixed-owner' });
  t.after(() => reopened.close());
  assert.equal(reopened.credentials.authenticate(replacement), 'fixed-owner');
  reopened.credentials.revoke(credential);
  assert.equal(request().status, 401);
  assert.equal(request({ headers: { authorization: `Bearer ${replacement}` } }).status, 200);
  assert.throws(() => new App({ directory, owner: 'different-owner' }));
});

test('state and credential files are private and contain no plaintext bearer', t => {
  const { directory, credential } = setup(t);
  assert.equal(statSync(directory).mode & 0o777, 0o700);
  const names = readdirSync(directory);
  assert.ok(names.length > 0);
  for (const name of names) {
    assert.equal(statSync(join(directory, name)).mode & 0o777, 0o600);
    assert.ok(!readFileSync(join(directory, name)).includes(Buffer.from(credential)));
  }
});

test('unsafe pre-existing state permissions fail closed', t => {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-unsafe-'));
  t.after(() => rmSync(directory, { recursive: true, force: true }));
  chmodSync(directory, 0o755);
  assert.throws(() => new App({ directory, owner: 'owner' }));
});

test('health rejects unknown query parameters, bodies and unsupported methods', t => {
  const { request } = setup(t);
  assert.equal(request({ path: '/app/v1/health?owner=other' }).status, 400);
  assert.equal(request({ body: Buffer.from('{}') }).status, 400);
  assert.equal(request({ method: 'DELETE' }).status, 405);
  assert.equal(request({ path: '/app/v1/gateway' }).status, 404);
});

test('oversized bodies reject before parsing and errors never echo secrets or content', t => {
  const { request, credential } = setup(t);
  const result = request({ method: 'POST', path: '/app/v1/conversations',
    headers: { authorization: `Bearer ${credential}`, 'content-type': 'application/json' },
    body: Buffer.from('PRIVATE-CONTENT'.repeat(6000)) });
  assert.equal(result.status, 413);
  assert.ok(!JSON.stringify(result).includes('PRIVATE-CONTENT'));
  assert.ok(!JSON.stringify(result).includes(credential));
  assert.match(result.body.error.correlationId, /^[0-9a-f-]{36}$/);
});

test('authenticated token bucket is shared across credentials for the fixed owner', t => {
  let now = 1000;
  const { request, app } = setup(t, { clock: () => now });
  const replacement = token();
  app.credentials.enroll(replacement);
  for (let i = 0; i < 10; i++) assert.equal(request().status, 200);
  const limited = request({ headers: { authorization: `Bearer ${replacement}` } });
  assert.equal(limited.status, 429);
  assert.equal(limited.headers['Retry-After'], '1');
  now += 1000;
  assert.equal(request().status, 200);
});

test('invalid authentication is bounded without an unbounded per-IP cache', t => {
  let now = 0;
  const { request } = setup(t, { clock: () => now });
  for (let i = 0; i < 20; i++) assert.equal(request({ headers: {} }).status, 401);
  const limited = request({ headers: {} });
  assert.equal(limited.status, 429);
  assert.equal(limited.body.error.code, 'rate_limited');
  assert.equal(request().status, 200);
  now = 1000;
  assert.equal(request({ headers: {} }).status, 401);
});
