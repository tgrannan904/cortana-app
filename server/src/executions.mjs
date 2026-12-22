import { createHmac, randomBytes } from 'node:crypto';
import { opaque } from './store.mjs';
import { requireThat } from './core.mjs';

const bindPayload = (key, conversationId, content) => createHmac('sha256', key)
  .update(JSON.stringify([conversationId, content])).digest('hex');

// Project only explicit complete visible parts from this operation, never raw SDK objects.
function visibleReplies(parts, root) {
  if (!Array.isArray(parts)) return null;
  const visible = parts.filter(part => part?.kind === 'assistant' && part.visibility === 'visible');
  if (!visible.length || visible.some(part => part.complete !== true || typeof part.content !== 'string' ||
      !part.content.isWellFormed() || !part.content.trim())) return null;
  return { replies: visible.map((part, index) => ({ id: `${root}_${index}`, content: part.content })) };
}

// Synthetic completed result only; no Gateway/live adapter exists.
export class FakeAgent {
  async run(input) { return { ...input, state: 'completed', replies: [
    { kind: 'assistant', visibility: 'visible', complete: true, content: 'Synthetic completed response.' }
  ] }; }
}

export class Executions {
  constructor(store, agent, fault, sessions) {
    this.store = store;
    this.agent = agent;
    this.fault = fault;
    this.sessions = sessions;
    this.currentResults = new Map();
    this.tasks = new Set();
    this.closed = false;
    // Retain the existing schema: assistant_message_id stores an opaque reply identity root, never text.
    store.db.exec(`CREATE TABLE IF NOT EXISTS executions (
      id TEXT PRIMARY KEY, owner TEXT NOT NULL, conversation_id TEXT NOT NULL REFERENCES conversations(id),
      request_id TEXT NOT NULL, payload_binding TEXT NOT NULL, state TEXT NOT NULL
        CHECK(state IN ('pending','running','completed','failed','uncertain')),
      accepted_at TEXT NOT NULL, updated_at TEXT NOT NULL, assistant_message_id TEXT, failure_code TEXT,
      UNIQUE(owner,request_id));
      CREATE UNIQUE INDEX IF NOT EXISTS one_active_conversation ON executions(owner,conversation_id)
        WHERE state IN ('pending','running','uncertain');`);
    store.db.prepare('INSERT OR IGNORE INTO settings(key,value) VALUES (?,?)')
      .run('payload_binding_key', randomBytes(32).toString('hex'));
    this.bindingKey = Buffer.from(store.db.prepare('SELECT value FROM settings WHERE key=?').get('payload_binding_key').value, 'hex');
    store.db.prepare(`UPDATE executions SET state='uncertain',failure_code='interrupted',updated_at=?
      WHERE owner=? AND state IN ('pending','running')`).run(store.now(), store.owner);
  }
  row(id) { return this.store.db.prepare('SELECT * FROM executions WHERE id=? AND owner=?').get(id, this.store.owner); }
  submit(conversationId, requestId, content) {
    const binding = bindPayload(this.bindingKey, conversationId, content);
    const accepted = this.store.transaction(() => {
      const conversation = this.store.conversation(conversationId);
      requireThat(!this.store.creation(requestId) && !this.store.db.prepare('SELECT 1 FROM conversations WHERE owner=? AND create_request=?').get(this.store.owner, requestId), 409, 'request_conflict');
      const existing = this.store.db.prepare('SELECT * FROM executions WHERE owner=? AND request_id=?')
        .get(this.store.owner, requestId);
      if (existing) {
        requireThat(existing.conversation_id === conversationId && existing.payload_binding === binding, 409, 'request_conflict');
        return { fresh: false, row: existing };
      }
      requireThat(this.store.active()?.id === conversationId, 409, 'stale_conversation');
      const active = this.store.db.prepare(`SELECT conversation_id FROM executions WHERE owner=?
        AND state IN ('pending','running','uncertain')`).all(this.store.owner);
      requireThat(!active.some(row => row.conversation_id === conversationId), 409, 'conversation_busy');
      requireThat(active.length < 2, 429, 'rate_limited');
      requireThat(this.sessions.available(conversation), 409, 'binding_changed');
      const id = opaque('e'); const now = this.store.now();
      this.store.db.prepare('INSERT INTO executions VALUES (?,?,?,?,?,?,?,?,NULL,NULL)')
        .run(id, this.store.owner, conversationId, requestId, binding, 'pending', now, now);
      this.store.db.prepare('UPDATE conversations SET updated_at=? WHERE id=? AND owner=?')
        .run(now, conversationId, this.store.owner);
      return { fresh: true, row: this.row(id), binding: conversation };
    });
    if (accepted.fresh) {
      // Discard an older completed body when a new turn is accepted for this target.
      for (const [id, result] of this.currentResults) {
        if (result.conversationId === conversationId) this.currentResults.delete(id);
      }
      this.fault('afterAcceptance');
      const task = Promise.resolve().then(() => this.run(accepted.row, accepted.binding, content));
      this.tasks.add(task);
      void task.then(() => this.tasks.delete(task), () => this.tasks.delete(task));
    }
    return { status: accepted.fresh ? 202 : 200, body: this.view(accepted.row) };
  }
  update(id, state, messageId = null, failureCode = null) {
    this.store.transaction(() => {
      this.store.db.prepare(`UPDATE executions SET state=?,assistant_message_id=?,failure_code=?,updated_at=?
        WHERE id=? AND owner=?`).run(state, messageId, failureCode, this.store.now(), id, this.store.owner);
      const row = this.row(id);
      this.store.db.prepare('UPDATE conversations SET updated_at=? WHERE id=? AND owner=?')
        .run(this.store.now(), row.conversation_id, this.store.owner);
    });
  }
  async run(row, admitted, content) {
    if (this.closed) return;
    try {
      const binding = this.store.conversation(row.conversation_id);
      if (binding.session_key !== admitted.session_key || binding.session_id !== admitted.session_id ||
          binding.lifecycle_revision !== admitted.lifecycle_revision || !this.sessions.available(binding)) {
        this.update(row.id, 'failed', null, 'binding_changed'); return; // Verified zero agent dispatches.
      }
      this.update(row.id, 'running');
      this.fault('afterRunning');
      const result = await this.agent.run({ executionId: row.id, sessionKey: admitted.session_key, requestId: row.request_id, content,
        expectedExistingSessionId: admitted.session_id, expectedExistingSessionLifecycleRevision: admitted.lifecycle_revision });
      this.fault('afterEffect');
      if (this.closed) return;
      requireThat(result?.requestId === row.request_id && result?.sessionKey === admitted.session_key && result?.executionId === row.id);
      if (result.state === 'failed' && result.failureCode === 'agent_failed') this.update(row.id, 'failed', null, 'agent_failed');
      else {
        requireThat(result.state === 'completed');
        const root = opaque('m');
        let reply = null;
        try { reply = visibleReplies(result.replies, root); } catch { /* Text loss does not undo verified completion. */ }
        this.update(row.id, 'completed', root); // Persist verified status independently of body availability.
        if (reply) {
          // Only current operation bodies in RAM, bounded by the existing global concurrency of two.
          this.currentResults.set(row.id, { conversationId: row.conversation_id, reply });
          while (this.currentResults.size > 2) this.currentResults.delete(this.currentResults.keys().next().value);
        }
      }
    } catch {
      if (!this.closed) {
        try { this.update(row.id, 'uncertain', null, 'reconciliation_required'); }
        catch { /* No success claim; persistent running state is uncertain on restart/lookup deadline. */ }
      }
    }
  }
  lookup(requestId) {
    const row = this.store.db.prepare(`SELECT e.* FROM executions e JOIN conversations c ON c.id=e.conversation_id
      WHERE e.owner=? AND c.owner=? AND e.request_id=?`).get(this.store.owner, this.store.owner, requestId);
    requireThat(row, 404, 'request_unknown');
    if (['pending', 'running'].includes(row.state) && this.store.clock() - Date.parse(row.accepted_at) >= 1200000) {
      this.update(row.id, 'uncertain', null, 'observation_deadline');
      return this.view(this.row(row.id));
    }
    return this.view(row);
  }
  view(row) {
    const result = row.state === 'completed' ? this.currentResults.get(row.id)?.reply ?? null : null;
    return { requestId: row.request_id, kind: 'message', conversationId: row.conversation_id,
      acceptedAt: row.accepted_at, updatedAt: row.updated_at, state: row.state, failureCode: row.failure_code,
      resultAvailability: row.state === 'completed' ? (result ? 'ready' : 'unavailable')
        : ['pending', 'running'].includes(row.state) ? 'pending' : 'not_applicable',
      result: structuredClone(result) };
  }
  async idle() { await Promise.resolve(); await Promise.allSettled([...this.tasks]); }
  close() {
    this.closed = true;
    this.currentResults.clear();
    this.store.db.prepare(`UPDATE executions SET state='uncertain',failure_code='interrupted',updated_at=?
      WHERE owner=? AND state IN ('pending','running')`).run(this.store.now(), this.store.owner);
  }
}
