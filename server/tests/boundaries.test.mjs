import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { mkdtempSync, rmSync, symlinkSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { App } from '../src/app.mjs';

test('all conversation-scoped routes enforce the documented ASCII identifier bound', t => {
  const directory = mkdtempSync(join(tmpdir(), 'cortana-bounds-'));
  const app = new App({ directory, owner: 'owner' });
  const credential = randomBytes(32).toString('base64url');
  app.credentials.enroll(credential);
  t.after(() => { app.close(); rmSync(directory, { recursive: true, force: true }); });
  for (const id of ['x'.repeat(129), '会話']) {
    const result = app.handle({ method: 'POST',
        path: `/app/v1/conversations/${id}/messages`,
        headers: { authorization: `Bearer ${credential}` }, body: Buffer.alloc(0) });
    assert.equal(result.status, 400);
  }
});

test('state initialization refuses a symlink rather than creating files through it', t => {
  const parent = mkdtempSync(join(tmpdir(), 'cortana-link-'));
  const target = mkdtempSync(join(tmpdir(), 'cortana-target-'));
  t.after(() => { rmSync(parent, { recursive: true, force: true }); rmSync(target, { recursive: true, force: true }); });
  const link = join(parent, 'state'); symlinkSync(target, link);
  assert.throws(() => new App({ directory: link, owner: 'owner' }));
});
