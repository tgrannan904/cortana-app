import { createServer } from 'node:http';
import { failure } from './core.mjs';

// Local mock transport only. No TLS, routing, Gateway client or deployment support.
export async function listenMock(app, { port = 0 } = {}) {
  const server = createServer({ maxHeaderSize: 8192, requestTimeout: 15000, headersTimeout: 5000 }, (req, res) => {
    const send = result => {
      if (res.writableEnded || res.destroyed) return;
      const json = JSON.stringify(result.body);
      res.writeHead(result.status, { ...result.headers, 'Content-Length': Buffer.byteLength(json) });
      res.end(json);
    };
    const authCount = req.rawHeaders.filter((_, index) => index % 2 === 0 &&
      req.rawHeaders[index].toLowerCase() === 'authorization').length;
    if (authCount !== 1) { send(app.handle({ method: req.method, path: req.url, headers: {} })); req.resume(); return; }
    const chunks = [];
    let length = 0;
    req.setTimeout(15000, () => req.destroy());
    req.on('data', chunk => {
      length += chunk.length;
      if (length > 65536) { chunks.length = 0; send(failure(413, 'request_too_large')); }
      else if (!res.writableEnded) chunks.push(chunk);
    });
    req.on('end', () => {
      if (!res.writableEnded) send(app.handle({ method: req.method, path: req.url,
        headers: req.headers, body: Buffer.concat(chunks) }));
    });
    req.on('error', () => send(failure(400, 'invalid_request')));
  });
  server.maxConnections = 32;
  server.maxHeadersCount = 50;
  server.maxRequestsPerSocket = 100;
  server.on('clientError', (_, socket) => socket.end('HTTP/1.1 400 Bad Request\r\nConnection: close\r\nContent-Length: 0\r\n\r\n'));
  await new Promise((resolve, reject) => { server.once('error', reject); server.listen(port, '127.0.0.1', resolve); });
  return server;
}
