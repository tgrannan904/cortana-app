import { Credentials } from './auth.mjs';
import { ApiError, Bucket, failure, requireThat, response } from './core.mjs';
import { Store } from './store.mjs';
import * as validate from './validation.mjs';
import { Executions, FakeAgent } from './executions.mjs';
import { Sessions, FakeSessions } from './sessions.mjs';

export class App {
  constructor({ directory, owner, clock = Date.now, agent = new FakeAgent(), sessionProvider = new FakeSessions(), fault = () => {} }) {
    this.credentials = new Credentials(directory, owner);
    this.authorized = new Bucket(10, clock);
    this.unauthorized = new Bucket(20, clock);
    this.store = new Store(directory, owner, clock);
    this.sessions = new Sessions(this.store, sessionProvider, fault);
    this.executions = new Executions(this.store, agent, fault, this.sessions);
  }
  handle({ method, path, headers = {}, body = Buffer.alloc(0) }) {
    try {
      const authorization = headers.authorization;
      const token = typeof authorization === 'string' && /^Bearer [A-Za-z0-9_-]{43}$/.test(authorization)
        ? authorization.slice(7) : '';
      if (!this.credentials.authenticate(token)) {
        const allowed = this.unauthorized.take();
        return failure(allowed ? 401 : 429, allowed ? 'unauthorized' : 'rate_limited');
      }
      if (!this.authorized.take()) return failure(429, 'rate_limited');
      requireThat(Buffer.isBuffer(body) && body.length <= 65536, 413, 'request_too_large');
      requireThat(typeof path === 'string' && path.startsWith('/app/v1/') && path.length <= 4096,
        404, 'not_found');
      requireThat(['GET', 'POST'].includes(method), 405, 'method_not_allowed');
      if (path.split('?')[0] === '/app/v1/health') {
        requireThat(method === 'GET', 405, 'method_not_allowed');
        requireThat(path === '/app/v1/health' && body.length === 0);
        return response(200, { status: 'ready' });
      }
      const [pathname, queryText = '', extraQuery] = path.split('?');
      requireThat(extraQuery === undefined && !path.includes('#'));
      if (method === 'GET') requireThat(body.length === 0);
      if (pathname === '/app/v1/conversations') {
        requireThat(method === 'POST', 405, 'method_not_allowed');
        requireThat(queryText === '');
        const value = validate.json(body, headers['content-type']);
        validate.object(value, ['requestId', 'previousConversationId', 'acknowledgeOutstanding'], ['requestId', 'previousConversationId', 'acknowledgeOutstanding']);
        requireThat(value.previousConversationId === null || typeof value.previousConversationId === 'string');
        if (value.previousConversationId !== null) validate.resourceId(value.previousConversationId);
        requireThat(typeof value.acknowledgeOutstanding === 'boolean');
        validate.uuid(value.requestId);
        const result = this.sessions.create(value);
        return response(result.status, result.body);
      }
      const requestMatch = /^\/app\/v1\/requests\/([^/]+)$/.exec(pathname);
      if (requestMatch) {
        requireThat(method === 'GET', 405, 'method_not_allowed');
        requireThat(queryText === '');
        validate.uuid(requestMatch[1]);
        return response(200, this.store.creation(requestMatch[1]) ? this.sessions.lookup(requestMatch[1]) : this.executions.lookup(requestMatch[1]));
      }
      const conversationMatch = /^\/app\/v1\/conversations\/([^/]+)$/.exec(pathname);
      if (conversationMatch) {
        requireThat(method === 'GET', 405, 'method_not_allowed');
        requireThat(queryText === '');
        validate.resourceId(conversationMatch[1]);
        return response(200, this.sessions.validate(conversationMatch[1]));
      }
      const messageMatch = /^\/app\/v1\/conversations\/([^/]+)\/messages$/.exec(pathname);
      if (messageMatch) {
        requireThat(method === 'POST', 405, 'method_not_allowed');
        requireThat(queryText === '');
        const conversationId = messageMatch[1];
        validate.resourceId(conversationId);
        this.store.conversation(conversationId);
        const value = validate.json(body, headers['content-type']);
        validate.object(value, ['requestId', 'content'], ['requestId', 'content']);
        validate.uuid(value.requestId);
        requireThat(typeof value.content === 'string' && value.content.isWellFormed() &&
          value.content.trim().length > 0 && Buffer.byteLength(value.content) <= 16000);
        const result = this.executions.submit(conversationId, value.requestId, value.content);
        return response(result.status, result.body);
      }
      return failure(404, 'not_found');
    } catch (error) {
      return error instanceof ApiError ? failure(error.status, error.code) : failure(503, 'unavailable');
    }
  }
  close() {
    if (this.store.db.isOpen) { this.executions.close(); this.sessions.close(); this.store.close(); }
  }
}
