import { requireThat } from './core.mjs';

export function object(value, allowed, required = []) {
  requireThat(value !== null && typeof value === 'object' && !Array.isArray(value));
  requireThat(Object.keys(value).every(key => allowed.includes(key)) && required.every(key => Object.hasOwn(value, key)));
}
export function uuid(value) {
  requireThat(typeof value === 'string' && /^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/.test(value));
}
export function resourceId(value) {
  requireThat(typeof value === 'string' && value.length <= 128 && /^[\x20-\x7e]+$/.test(value));
}
export function json(body, contentType) {
  requireThat(typeof contentType === 'string' && /^application\/json(?:;\s*charset=utf-8)?$/i.test(contentType));
  try { return JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(body)); }
  catch { requireThat(false); }
}
