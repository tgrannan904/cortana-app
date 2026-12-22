import { randomBytes } from 'node:crypto';
import { appendFileSync } from 'node:fs';
import { join } from 'node:path';
import { App } from '../../src/app.mjs';
import { FakeSessions } from '../../src/sessions.mjs';

const [directory, conversationId, requestId, phase, serializedRecord] = process.argv.slice(2);
const agent = { run: async input => {
  appendFileSync(join(directory, 'synthetic-effects'), 'effect\n', { mode: 0o600 });
  return { ...input, state: 'completed', replies: [{ kind: 'assistant', visibility: 'visible', complete: true, content: 'Synthetic visible completion' }] };
} };
const sessionProvider = new FakeSessions();
const record = JSON.parse(serializedRecord); sessionProvider.records.set(record.sessionKey, record);
const app = new App({ directory, owner: 'fixed-owner', agent, sessionProvider,
  fault: point => { if (point === phase) process.kill(process.pid, 'SIGKILL'); } });
const credential = randomBytes(32).toString('base64url');
app.credentials.enroll(credential);
const result = app.handle({ method: 'POST', path: `/app/v1/conversations/${conversationId}/messages`,
  headers: { authorization: `Bearer ${credential}`, 'content-type': 'application/json' },
  body: Buffer.from(JSON.stringify({ requestId, content: 'Synthetic crash-boundary turn' })) });
await app.executions.idle();
app.close();
// Failure to reach the requested fault boundary is a failed test, never a passing crash.
process.exit(result.status === 202 ? 3 : 4);
