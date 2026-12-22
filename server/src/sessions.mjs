import { randomUUID } from 'node:crypto';
import { opaque } from './store.mjs';
import { requireThat } from './core.mjs';

// Synthetic native records only. Inject the same provider to model an API restart
// while the independent native service retains its sessions. Never seed from app mappings.
export class FakeSessions {
  constructor() { this.records = new Map(); }
  async create({ sessionKey }) {
    requireThat(!this.records.has(sessionKey));
    const record = { sessionKey, sessionId: randomUUID(), agentId: 'cortana', lifecycleRevision: '1' };
    this.records.set(sessionKey, record);
    return { ...record };
  }
  read({ sessionKey }) { return this.records.get(sessionKey) ?? null; }
}

const identity = value => typeof value === 'string' && value.length > 0 && value.length <= 128 && /^[\x20-\x7e]+$/.test(value);

export class Sessions {
  constructor(store, provider, fault) {
    this.store = store; this.provider = provider; this.fault = fault;
    this.tasks = new Set(); this.closed = false;
    store.db.prepare(`UPDATE creation_operations SET state='uncertain',failure_code='interrupted',updated_at=?
      WHERE owner=? AND state IN ('pending','running')`).run(store.now(), store.owner);
  }
  matches(record, binding) {
    return record?.agentId === 'cortana' && record.sessionKey === binding.session_key &&
      identity(record.sessionId) && record.sessionId === binding.session_id &&
      (record.lifecycleRevision == null || identity(record.lifecycleRevision)) &&
      (record.lifecycleRevision ?? null) === (binding.lifecycle_revision ?? null);
  }
  available(binding) {
    return this.matches(this.provider.read({ sessionKey: binding.session_key }), binding);
  }
  validate(id) {
    const binding = this.store.conversation(id);
    requireThat(this.store.active()?.id === id, 409, 'stale_conversation');
    return { conversationId: id, availability: this.available(binding) ? 'available' : 'unavailable' };
  }
  create(value) {
    const { requestId, previousConversationId, acknowledgeOutstanding } = value;
    const accepted = this.store.transaction(() => {
      const existing = this.store.creation(requestId);
      if (existing) {
        requireThat(existing.previous_conversation_id === previousConversationId &&
          existing.acknowledge_outstanding === Number(acknowledgeOutstanding), 409, 'request_conflict');
        return { fresh: false, row: existing };
      }
      requireThat(!this.store.db.prepare('SELECT 1 FROM executions WHERE owner=? AND request_id=?').get(this.store.owner, requestId) &&
        !this.store.db.prepare('SELECT 1 FROM conversations WHERE owner=? AND create_request=?').get(this.store.owner, requestId), 409, 'request_conflict');
      if (previousConversationId !== null) this.store.conversation(previousConversationId);
      requireThat((this.store.active()?.id ?? null) === previousConversationId, 409, 'stale_conversation');
      requireThat(!this.store.db.prepare(`SELECT 1 FROM creation_operations WHERE owner=? AND state IN ('pending','running','uncertain')`).get(this.store.owner), 409, 'busy');
      const outstanding = this.store.db.prepare(`SELECT 1 FROM executions WHERE owner=? AND state IN ('pending','running','uncertain')`).get(this.store.owner);
      requireThat(!outstanding || acknowledgeOutstanding, 409, 'outstanding_confirmation_required');
      const now = this.store.now();
      this.store.db.prepare(`INSERT INTO creation_operations VALUES (?,?,?,?,?,NULL,'pending',?,?,NULL)`)
        .run(this.store.owner, requestId, previousConversationId, Number(acknowledgeOutstanding), `mock:cortana:app:${randomUUID()}`, now, now);
      return { fresh: true, row: this.store.creation(requestId) };
    });
    if (accepted.fresh) {
      this.fault('afterCreationAcceptance');
      const task = Promise.resolve().then(() => this.run(accepted.row));
      this.tasks.add(task);
      void task.then(() => this.tasks.delete(task), () => this.tasks.delete(task));
    }
    return { status: accepted.fresh ? 202 : 200, body: this.view(accepted.row) };
  }
  update(requestId, state, failureCode = null) {
    this.store.db.prepare('UPDATE creation_operations SET state=?,failure_code=?,updated_at=? WHERE owner=? AND request_id=?')
      .run(state, failureCode, this.store.now(), this.store.owner, requestId);
  }
  async run(row) {
    if (this.closed) return;
    try {
      this.update(row.request_id, 'running'); this.fault('afterCreationRunning');
      const record = await this.provider.create({ sessionKey: row.session_key, requestId: row.request_id });
      this.fault('afterCreationEffect');
      if (this.closed) return;
      if (record?.state === 'failed' && record.failureCode === 'rejected_before_dispatch') {
        this.update(row.request_id, 'failed', 'rejected_before_dispatch'); return;
      }
      const binding = { session_key: row.session_key, session_id: record?.sessionId,
        lifecycle_revision: record?.lifecycleRevision ?? null };
      requireThat(this.matches(record, binding) && this.available(binding), 503, 'binding_changed');
      this.store.transaction(() => {
        requireThat((this.store.active()?.id ?? null) === row.previous_conversation_id, 409, 'binding_changed');
        const id = opaque('c'), now = this.store.now();
        this.fault('beforeCreationCommit');
        this.store.db.prepare(`INSERT INTO conversations
          (id,owner,create_request,session_key,title,archived,created_at,updated_at,session_id,lifecycle_revision)
          VALUES (?,?,?,?,?,0,?,?,?,?)`).run(id, this.store.owner, row.request_id, row.session_key, '', now, now, binding.session_id, binding.lifecycle_revision);
        this.store.db.prepare(`INSERT INTO active_conversations VALUES (?,?)
          ON CONFLICT(owner) DO UPDATE SET conversation_id=excluded.conversation_id`).run(this.store.owner, id);
        this.store.db.prepare(`UPDATE creation_operations SET state='completed',conversation_id=?,updated_at=?,failure_code=NULL
          WHERE owner=? AND request_id=?`).run(id, now, this.store.owner, row.request_id);
      });
    } catch {
      if (!this.closed) {
        try { this.update(row.request_id, 'uncertain', 'outcome_unknown'); } catch { /* Durable running remains unresolved. */ }
      }
    }
  }
  lookup(requestId) {
    let row = this.store.creation(requestId);
    requireThat(row, 404, 'request_unknown');
    if (['pending', 'running'].includes(row.state) && this.store.clock() - Date.parse(row.accepted_at) >= 1200000) {
      this.update(requestId, 'uncertain', 'observation_deadline'); row = this.store.creation(requestId);
    }
    return this.view(row);
  }
  view(row) {
    requireThat(!row.conversation_id || this.store.db.prepare('SELECT 1 FROM conversations WHERE id=? AND owner=?').get(row.conversation_id, this.store.owner), 404, 'request_unknown');
    return { requestId: row.request_id, kind: 'new_chat', conversationId: row.conversation_id,
      state: row.state, acceptedAt: row.accepted_at, updatedAt: row.updated_at, failureCode: row.failure_code,
      resultAvailability: row.state === 'completed' ? 'ready' : ['pending', 'running'].includes(row.state) ? 'pending' : 'not_applicable',
      result: row.state === 'completed' ? { conversationId: row.conversation_id } : null };
  }
  async idle() { await Promise.resolve(); await Promise.allSettled([...this.tasks]); }
  close() {
    this.closed = true;
    this.store.db.prepare(`UPDATE creation_operations SET state='uncertain',failure_code='interrupted',updated_at=?
      WHERE owner=? AND state IN ('pending','running')`).run(this.store.now(), this.store.owner);
  }
}
