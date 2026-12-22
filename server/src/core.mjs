import { randomUUID } from 'node:crypto';

export class ApiError extends Error {
  constructor(status, code) { super(code); this.status = status; this.code = code; }
}

export function response(status, body, headers = {}) {
  return { status, body, headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store', ...headers } };
}

export function failure(status, code) {
  return response(status, { error: { code, message: code.replaceAll('_', ' '), correlationId: randomUUID() } },
    status === 429 ? { 'Retry-After': '1' } : {});
}

export function requireThat(condition, status = 400, code = 'invalid_request') {
  if (!condition) throw new ApiError(status, code);
}

export class Bucket {
  constructor(capacity, clock) { this.capacity = capacity; this.clock = clock; this.left = capacity; this.last = clock(); }
  take() {
    const now = this.clock();
    this.left = Math.min(this.capacity, this.left + Math.max(0, now - this.last) / 1000);
    this.last = now;
    if (this.left < 1) return false;
    this.left -= 1;
    return true;
  }
}
