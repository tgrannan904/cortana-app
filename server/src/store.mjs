import { DatabaseSync } from 'node:sqlite';
import { openSync, closeSync, lstatSync, constants } from 'node:fs';
import { join } from 'node:path';
import { randomUUID } from 'node:crypto';
import { requireThat } from './core.mjs';

export const opaque = prefix => `${prefix}_${randomUUID().replaceAll('-', '')}`;
export class Store {
  constructor(directory, owner, clock) {
    this.owner = owner;
    this.clock = clock;
    const path = join(directory, 'app.sqlite');
    try { const fd = openSync(path, 'wx', 0o600); closeSync(fd); }
    catch (error) { if (error.code !== 'EEXIST') throw error; }
    const info = lstatSync(path);
    requireThat(info.isFile() && !info.isSymbolicLink() && (info.mode & 0o077) === 0 && info.uid === process.getuid());
    const fd = openSync(path, constants.O_RDONLY | constants.O_NOFOLLOW);
    closeSync(fd);
    this.db = new DatabaseSync(path);
    this.db.exec(`PRAGMA foreign_keys=ON; PRAGMA busy_timeout=1000; PRAGMA journal_mode=DELETE;
      PRAGMA synchronous=FULL; PRAGMA max_page_count=262144;
      CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE IF NOT EXISTS conversations (
        id TEXT PRIMARY KEY, owner TEXT NOT NULL, create_request TEXT NOT NULL,
        session_key TEXT NOT NULL UNIQUE, title TEXT NOT NULL, archived INTEGER NOT NULL CHECK(archived IN (0,1)),
        created_at TEXT NOT NULL, updated_at TEXT NOT NULL, UNIQUE(owner, create_request));`);
    this.db.prepare('INSERT OR IGNORE INTO settings(key,value) VALUES (?,?)').run('owner', owner);
    if (this.db.prepare('SELECT value FROM settings WHERE key=?').get('owner').value !== owner) {
      this.db.close(); throw new Error('Fixed store owner mismatch');
    }
    // Add only non-content identity metadata; legacy rows are never adopted as active.
    const columns = this.db.prepare('PRAGMA table_info(conversations)').all().map(row => row.name);
    for (const name of ['session_id', 'lifecycle_revision']) {
      if (!columns.includes(name)) this.db.exec(`ALTER TABLE conversations ADD COLUMN ${name} TEXT`);
    }
    this.db.exec(`CREATE TABLE IF NOT EXISTS active_conversations (
      owner TEXT PRIMARY KEY, conversation_id TEXT NOT NULL REFERENCES conversations(id));
      CREATE UNIQUE INDEX IF NOT EXISTS bound_session_identity ON conversations(session_id) WHERE session_id IS NOT NULL;
      CREATE TABLE IF NOT EXISTS creation_operations (
        owner TEXT NOT NULL, request_id TEXT NOT NULL, previous_conversation_id TEXT,
        acknowledge_outstanding INTEGER NOT NULL, session_key TEXT NOT NULL UNIQUE,
        conversation_id TEXT REFERENCES conversations(id), state TEXT NOT NULL
          CHECK(state IN ('pending','running','completed','failed','uncertain')),
        accepted_at TEXT NOT NULL, updated_at TEXT NOT NULL, failure_code TEXT, PRIMARY KEY(owner,request_id));
      CREATE UNIQUE INDEX IF NOT EXISTS one_active_creation ON creation_operations(owner)
        WHERE state IN ('pending','running','uncertain');`);
  }
  now() { return new Date(this.clock()).toISOString(); }
  transaction(operation) {
    this.db.exec('BEGIN IMMEDIATE');
    try { const result = operation(); this.db.exec('COMMIT'); return result; }
    catch (error) { this.db.exec('ROLLBACK'); throw error; }
  }
  conversation(id) {
    const row = this.db.prepare('SELECT * FROM conversations WHERE id=? AND owner=?').get(id, this.owner);
    requireThat(row, 404, 'conversation_not_found');
    return row;
  }
  active() {
    const pointer = this.db.prepare('SELECT conversation_id FROM active_conversations WHERE owner=?').get(this.owner);
    return pointer ? this.conversation(pointer.conversation_id) : null;
  }
  creation(requestId) {
    return this.db.prepare('SELECT * FROM creation_operations WHERE owner=? AND request_id=?').get(this.owner, requestId);
  }
  close() { if (this.db.isOpen) this.db.close(); }
}
