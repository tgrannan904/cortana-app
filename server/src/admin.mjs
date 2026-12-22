import { Credentials } from './auth.mjs';

// Manual local administration only; no enrollment or revocation HTTP endpoint.
try {
  const [directory, operation, extra] = process.argv.slice(2);
  if (!directory || extra || !['enroll', 'revoke'].includes(operation) || process.stdin.isTTY) {
    throw new Error('Invalid administration input');
  }
  const chunks = [];
  let length = 0;
  for await (const chunk of process.stdin) {
    length += chunk.length;
    if (length > 1024) throw new Error('Input bound exceeded');
    chunks.push(chunk);
  }
  const token = Buffer.concat(chunks).toString('utf8').trim();
  const credentials = new Credentials(directory, 'cortana-owner');
  credentials[operation](token);
  console.log('Local credential records updated.');
} catch {
  console.error('Local credential administration failed; check private state and stdin input.');
  process.exitCode = 1;
}
