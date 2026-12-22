import { App } from './app.mjs';
import { listenMock } from './http.mjs';

try {
  const [directory, portText = '8765', extra] = process.argv.slice(2);
  const port = Number(portText);
  if (!directory || extra || !/^\d+$/.test(portText) || port < 0 || port > 65535) throw new Error('Invalid arguments');
  const app = new App({ directory, owner: 'cortana-owner' });
  const server = await listenMock(app, { port });
  console.log(`Mock-only Cortana API listening on 127.0.0.1:${server.address().port}`);
  const shutdown = () => {
    server.closeAllConnections();
    server.close(() => { app.close(); });
  };
  process.once('SIGINT', shutdown);
  process.once('SIGTERM', shutdown);
} catch {
  console.error('Mock API startup failed; provide a private state directory and valid local port.');
  process.exitCode = 1;
}
