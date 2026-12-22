# D2.1 — architecturally approved minimal V1 API

Status: **D2.1 architecture/five-endpoint direction and best-effort disconnected original-response recovery owner-approved, 2026-12-21.** The approved requirements are in [SPEC.md](SPEC.md) and [PLAN.md](PLAN.md). Complete visible connected replies, verified-status/dedup persistence in the existing API database, tracked uncertainty/no automatic resubmission, side-effect-safe wording and supported backend `agent` expected-session guards remain mandatory. Some interrupted executions may remain inconclusive. [Installed-source findings](d2-1-source-followup.md) are reused; actual runtime/adapter verification remains in existing T12–T15 tasks. No new discovery absent a concrete implementation blocker. T5.1 and T11.1/T11.2 are owner-approved. The five-route lifecycle/Operation shape is now implemented against synthetic providers under T9.1/T10.1 and awaits owner review. This is not native/production acceptance; T4.1 is not started.

Use the existing `/app/v1` prefix, dedicated authenticated API, fixed owner, Cortana-only server mappings and existing metadata SQLite. No history/catalog/rename/archive/search/streaming endpoint, transcript store or new service. The iPhone never receives native session/run/entry keys or Gateway credentials.

## Current local implementation inventory after T9.1/T10.1

All five routes are implemented against synthetic providers. This is local functional evidence, not native or production verification; every route remains authenticated, closed-schema and no-store. T11.1/T11.2 are owner-approved. T9.1/T10.1 implementation is complete and awaits owner review; T4.1 is unstarted.

| Exposed route | Implemented synthetic behavior |
| --- | --- |
| `GET /app/v1/health` | Authenticated API readiness; no body/query. |
| `GET /app/v1/conversations/{conversationId}` | Validate the known active binding’s exact synthetic key, physical identity, Cortana agent and revision. Return available/unavailable without replacement; stale 409, unknown/foreign 404, inspection failure 503. No messages. |
| `POST /app/v1/conversations` | Closed `{requestId,previousConversationId,acknowledgeOutstanding}`. Durable creation Operation: 202 fresh, 200 known identical identity. Verify the factory receipt before atomically switching the active pointer. |
| `POST /app/v1/conversations/{conversationId}/messages` | Closed `{requestId,content}`. Fresh work requires the current available binding; 202 accepted/200 identical known intent. Pin original physical identity for queued dispatch; preserve original target after New Chat. |
| `GET /app/v1/requests/{requestId}` | Owner-scoped creation or message Operation, independently of active chat and original body availability. No body/query; unknown/foreign is identical 404. |

New Chat requires explicit outstanding-work acknowledgement when known message operations remain pending/running/uncertain. It never cancels or resubmits them. Original response IDs/contents, when available in RAM, remain associated only with their original request/conversation; active validation never includes them. Cross-kind request conflicts are checked transactionally in the existing database.

No catalog/history/name/archive/restore/pagination or old conversation-scoped request route exists. Active pointer, creation intent/state and exact session identity are persisted as non-content metadata in the existing SQLite database. Default fake native records are RAM-only; loss of those records produces unavailable context, not silent adoption or replacement. The native adapter/runtime obligations and client persistence/notice routing remain later tasks. See [T9.1/T10.1 review, persisted fields and evidence](t9-1-t10-1-review.md).

## Common rules

Every route requires the dedicated app bearer credential over trusted private Tailscale HTTPS, including readiness and known-request lookup. Credentials authenticate the fixed owner; replacing a credential does not reassign operations. Validate closed schemas, canonical UUID request IDs, opaque app IDs and JSON content type. Reject unknown fields/query parameters before native dispatch. Responses and errors use JSON and `Cache-Control: no-store`; disable disk HTTP caching on the client. Never put message content in URLs, logs, errors, SQLite, preferences or recovery markers.

Client fields cannot select owner, agent, native session, RPC, role, model/provider, permissions, tools or delivery destination. The API constructs native parameters from its protected mappings and an explicit method allowlist. These constraints also apply to nested fields and assistant-generated content. Safe errors retain the existing shape: `{"error":{"code":"safe_enum","message":"fixed safe text","correlationId":"opaque"}}`.

## Five routes

| Route under `/app/v1` | Closed input | Success and meaning |
|---|---|---|
| `GET /health` | No body/query | `200 {"status":"ready"}` when the app API is ready; safe `503` otherwise. Not proof that a turn or tool will succeed. |
| `GET /conversations/{conversationId}` | Known opaque active ID, no body/query | `200 {"conversationId":"opaque","availability":"available"}` only after verifying the stored native binding still exists unchanged. `availability:"unavailable"` informs the owner that context cannot currently be resumed. Temporary connectivity failure is `503`, not proof of expiry. No messages, session mutation or replacement. Unknown/foreign IDs return identical `404 conversation_not_found`; a superseded active ID returns `409 stale_conversation` without selecting another chat. |
| `POST /conversations` | `{"requestId":"UUID","previousConversationId":null,"acknowledgeOutstanding":false}`; previous ID is the currently displayed binding, or null only for first use | `202 Operation` after durable creation intent, or `200 Operation` for an already known identical identity. Only a completed creation result supplies the new opaque conversation ID. This is the explicit New Chat action, not native reset. |
| `POST /conversations/{conversationId}/messages` | `{"requestId":"UUID","content":"exact original text"}` | `202 Operation` after durable app acceptance, before/independent of native completion; identical known identity returns `200 Operation` without dispatch. Only the current available binding accepts a new message intent. |
| `GET /requests/{requestId}` | Original UUID only; no body/query | `200 Operation` for a known same-owner creation or message request, independently of the current active chat. It may include the complete available current-operation result. Unknown/foreign IDs return identical `404 request_unknown`, which is **not** permission to submit again. |

There is no GET conversation list, old-chat reopen flow, cancellation route or generic native reader. A conversation-ID validation route cannot be used to browse former chats. Recovery reads the original operation mapping, not the current active conversation mapping. No server execution ID is required to recover a lost acceptance acknowledgement.

## Operation shape

The approved wire direction is the same for acceptance, duplicate replay and status lookup:

```json
{
  "requestId": "UUID",
  "kind": "message",
  "conversationId": "opaque-original-conversation",
  "state": "running",
  "acceptedAt": "UTC ISO-8601",
  "updatedAt": "UTC ISO-8601",
  "failureCode": null,
  "resultAvailability": "pending",
  "result": null
}
```

- `kind`: `new_chat` or `message`. For creation, `conversationId` is null until the verified replacement is committed. Message operations always retain their original opaque conversation ID.
- `state`: `pending`, `running`, `completed`, `failed`, `uncertain`. Acceptance means the API durably recorded the intent; `running` requires supported native admission evidence. A timeout does not prove failure. Verified turn completion does not confirm a particular external side effect; known failure does not imply effects were rolled back.
- `failureCode`: null or a fixed safe enum, e.g. `native_unavailable`, `binding_changed`, `rejected_before_dispatch`, `execution_failed`, `outcome_unknown`, `response_unavailable`, `response_too_large`. No raw upstream diagnostic text.
- `resultAvailability`: `pending`, `ready`, `unavailable`, `too_large`, or `not_applicable`. Availability is distinct from execution state: a previously verified completion may later have an unavailable native result. Report that honestly without replay or fabrication.
- Completed creation result: `{"conversationId":"new-opaque-ID"}`. The client changes its active ID only for its still-pending matching creation intent; a delayed/replayed result must never roll back a later New Chat.
- Completed message result: `{"replies":[{"id":"opaque-stable-reply-ID","content":"complete visible assistant text"}]}` in native-authoritative visible order. The array covers **this operation only**. Preserve all genuine visible reply parts; do not assume one transcript entry equals one visible reply or take only the last assistant row. Exact decoder/identity/order/projection behavior must pass existing T12.3/T15 verification; this is not a reason for historical discovery.
- Persist reply identity/reference metadata, not reply text. Repeated retrieval must return the same opaque reply IDs for the same native result. Client display merge uses `(requestId, reply.id)`; status notices use request ID. Never deduplicate by text/time or inject an old operation into the new chat.

Execution status is persisted in the existing API database independently of reply availability. After disconnection, original reply recovery is best effort. Verified completion with no complete body returns its known `completed` state, unavailable result and **“Request finished. The original response is unavailable.”** Missing execution evidence remains `uncertain` and tracked with **“Outcome uncertain. This request may still complete. Do not resend it.”** Neither status confirms a specific external effect. Do not persist content, replay a request or fetch old transcripts to recover text.

Only validated complete visible output is returned as `ready`. Exclude reasoning, prompts, tool calls/results, activity, control/protocol content and synthetic error replacements. Do not expose raw `unknown` SDK message/event objects or infer safe text solely from `role:"assistant"`. Do not rewrite original submitted user text by round-tripping it through native display/history: keep it in the current display's memory only.

## New Chat semantics

The server atomically claims `(fixedOwner, requestId)` and binds the exact operation kind/input before issuing at most one native creation attempt. The existing active pointer is replaced by compare-and-set against `previousConversationId`, only after the new Cortana key/ID binding is verified. A stale competing creation fails safely; a late result cannot replace a newer pointer. Native keys are fresh server-generated app-namespace keys, never adopted Discord/other-agent sessions. No previous native session is reset, archived, renamed or deleted.

Before New Chat, the UI confirms that outstanding/uncertain work may still finish. Set `acknowledgeOutstanding:true` after that disclosure. The server rejects an unacknowledged transition when it knows outstanding work exists. This flag conveys lifecycle acknowledgement, not tool authorization or permission to cancel. Client-only unknown markers also trigger the disclosure even if the server has no matching acceptance record yet.

An ambiguous creation remains uncertain; keep the prior active binding and creation marker. Do not repeat `sessions.create` or adopt a matching-looking session merely because it exists after a timeout. Resolve only through supported operation-specific creation evidence. Same creation identity never issues a second native creation, even if native deduplication expires.

## Message acceptance and safety

Use one owner-wide UUID namespace across creation and message intents. Bind operation kind, exact original target and exact message bytes (or exact creation fields) to the UUID. Same UUID with different input/target/kind returns `409 request_conflict`. Use the existing protected server payload-equality mechanism; store no plaintext or client content digest. Check known identities before current-active/busy rejection so a replay of an old accepted operation returns its original status without dispatch or reactivation.

Atomically record durable acceptance and enforce uniqueness/concurrency before returning `202`. One active/unresolved message per original native session; retain the existing global cap of two, with no unbounded queue. New Chat itself may succeed while work is outstanding; lack of a message-execution slot does not cancel old work and may reject a new send with `409 busy`. Do not clear an occupied/uncertain session slot merely because the active conversation changed. Native tool-level conflict and authorization rules remain in force across sessions.

Before each new dispatch, verify exact stored Cortana key **and native session identity**, then require supported atomic native protection against missing/replaced targets. Use the source-confirmed supported backend `agent` expected-existing-session constraint, including a verified lifecycle revision when available. Read-before-send alone is insufficient. Runtime missing/replaced-target and exact-parameter acceptance remains T12.2/T15.2 work; no silent replacement or additional discovery by default.

## Existing bounds and unresolved response boundary

Reuse rather than expand established mock values: JSON request body 64 KiB UTF-8; nonblank user text at most 16,000 UTF-8 bytes; opaque IDs at most 128 ASCII characters; canonical UUID request IDs; authenticated rate 60/minute with burst 10; one message/session and two globally; app HTTP timeout 15 seconds; foreground status polling 2 seconds initially, backing off to 10 seconds. Body and text limits apply independently, before dispatch, with no trimming of accepted content. Native compatibility is unverified. Existing invalid-auth/log/storage protections must remain; no native policy limit is changed.

A 20-minute observation deadline changes UI to reconciliation/review; it neither cancels execution, releases dedup protection nor authorizes replay. No automatic time reset of conversations.

**Exact current-response decoder/frame bounds remain implementation/runtime verification in T12.3/T15.2, not an unapproved architecture.** The source must provide complete visible output within a verified bounded retrieval envelope, or explicit unavailable/too-large semantics. Never treat the retired whole-history snapshot ceiling as a current-reply limit, split history into a new API, silently truncate, persist a response cache or claim completion delivery from a clipped preview. Use the approved full connected `agent` result path and the smallest compatible bounded decoder; resolve a concrete blocker narrowly if implementation exposes one.

## Errors and recovery action

| Error | Client action |
|---|---|
| `400 invalid_request`, `413 request_too_large` | Correct input only after definitive rejection before acceptance; retain text only in memory. |
| `401 unauthorized` | Clear private display, stop access, replace/re-enroll app credential; keep non-content recovery markers. |
| `404 conversation_not_found`, `409 stale_conversation` | Do not substitute a native target or silently replace. Inform user; explicit New Chat only. |
| `404 request_unknown` | Retain unresolved identity; poll/reconcile, never automatic POST/replacement UUID. |
| `409 request_conflict`, `busy`, `outstanding_confirmation_required` | Explain the specific safe condition; no automatic mutation retry. |
| `429 rate_limited` | Respect Retry-After for reads; do not automatically replay a POST. |
| `503 unavailable` or transport/TLS/timeout | Preserve exact original operation identity if dispatch outcome is unknown. No raw upstream details or inferred cancellation. |

A received HTTP error is definitive non-execution only if supported server evidence establishes rejection before acceptance/dispatch. A late original POST may still arrive after a lost acknowledgement; once New Chat has changed the pointer, a never-accepted old-target intent must fail stale-target checks without native dispatch. Unknown lookup remains unresolved unless authoritative evidence settles it. Full crash/restore rules and native verification priorities are in [recovery.md](recovery.md).
