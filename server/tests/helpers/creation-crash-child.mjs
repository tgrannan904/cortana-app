import { randomBytes } from 'node:crypto';
import { appendFileSync } from 'node:fs';
import { join } from 'node:path';
import { App } from '../../src/app.mjs';
import { FakeSessions } from '../../src/sessions.mjs';
const [directory, previousConversationId, requestId, phase] = process.argv.slice(2);
const sessionProvider = new FakeSessions();
const create = sessionProvider.create.bind(sessionProvider);
sessionProvider.create = async input => {
  const record = await create(input);
  appendFileSync(join(directory, 'creation-effects'), 'created\n', { mode: 0o600 });
  return record;
};
const app = new App({ directory, owner: 'fixed-owner', sessionProvider,
  fault: point => { if (point === phase) process.kill(process.pid, 'SIGKILL'); } });
const credential = randomBytes(32).toString('base64url'); app.credentials.enroll(credential);
const accepted = app.handle({ method: 'POST', path: '/app/v1/conversations',
  headers: { authorization: `Bearer ${credential}`, 'content-type': 'application/json' },
  body: Buffer.from(JSON.stringify({ requestId, previousConversationId, acknowledgeOutstanding: false })) });
await app.sessions.idle(); app.close();
process.exit(accepted.status === 202 ? 3 : 4);
