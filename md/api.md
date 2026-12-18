# V1 application API contract

T2 complete: client-facing mock contract, independent of OpenClaw discovery. This describes the new app API, not an existing gateway interface. Prefix `/app/v1` and all OpenClaw-dependent limits remain provisional until D2. All examples are synthetic. Implement no live transport before the security gates pass.

## Authentication and authority

Every route, including readiness and recovery, requires the dedicated app bearer credential over trusted private HTTPS. Credentials resolve to the fixed server-controlled owner; they never identify the conversation owner themselves. No app response exposes gateway/alarm credentials or internal session identifiers. No browser request receives app authentication.

Input schemas are closed: reject unknown fields. Never accept owner, agent, session, role, tool policy/calls, model/provider, delivery target, system instructions or gateway method from the client. Server-generated conversation, message and execution identifiers are opaque. Request identities are fresh client-generated UUIDs assigned once per intended operation, not once per HTTP attempt. Correlation IDs in safe errors are diagnostic only and do not replace request identity.

## JSON shapes

Dates are UTC ISO-8601 strings; IDs are strings. Nullable fields below are explicit JSON nulls. Responses contain visible app data only.

| Shape | Fields |
|---|---|
| Conversation | `id`, `title`, `createdAt`, `updatedAt` (strings); `archived` (boolean) |
| Message | `id`, `conversationId`, `createdAt`, `content` (strings); `role` (`user` or `assistant`); `sequence` (positive integer); `requestId` (UUID string) |
| Execution | `id`, `conversationId`, `requestId`, `acceptedAt`, `updatedAt` (strings); `state` (below); `assistantMessageId` (string or null); `failureCode` (safe enum or null) |
| Page | `items` (array of one documented resource type); `nextCursor` (opaque string or null) |
| Error | `error`: object with `code`, `message`, `correlationId` (strings) |

`content` is original user text or a visible completed assistant response. It is not a tool transcript or a compacted context summary. Do not silently trim, truncate, render as HTML or reconstruct accepted messages from summaries. Titles are plain text; duplicate titles are allowed. New conversations receive the default title `New conversation`, without a model call.

## Operations

All successful JSON responses use `Content-Type: application/json` and `Cache-Control: no-store`. Mutation bodies require JSON content type. List cursor/limit parameters and every ID are validated; unknown parameters fail validation. Error responses use the same safe envelope and no raw upstream errors.

| Method and route | Input | Success / result |
|---|---|---|
| `GET /health` | No body | `200 {"status":"ready"}` or safe `503 unavailable`; no host configuration |
| `GET /conversations` | `archived=false` (default) or `true`, optional `cursor`, `limit` | `200 Page<Conversation>` |
| `POST /conversations` | `{"requestId":"<UUID>"}` | `201 Conversation`; replay same identity returns same resource with `200` |
| `PATCH /conversations/{id}` | One or both of `title` (string), `archived` (boolean) | `200 Conversation`; set-state semantics allow same-value replay |
| `GET /conversations/{id}/messages` | Optional `cursor`, `limit` | `200 Page<Message>`; archived history remains readable |
| `POST /conversations/{id}/messages` | `{"requestId":"<UUID>","content":"<original text>"}` | `202 Execution` once acceptance is durable; this is not completion |
| `GET /conversations/{id}/requests/{requestId}` | No body; original request identity | `200 Execution` for a known accepted request; safe `404 request_unknown` otherwise |

No DELETE, generic RPC, tool, session-selection or streaming endpoint. Restore is `PATCH {"archived":false}`. No metadata action changes underlying OpenClaw sessions or persistent knowledge. Sending to an archived conversation fails with `409 conversation_archived`; a previously accepted turn may complete there. A successful creation reserves an app-owned conversation/session binding; actual initialization follows the verified existing first-message procedure.

Opening a conversation uses its record and message-history endpoint, not a client-supplied session. `assistantMessageId` identifies the complete visible reply retrievable in message history. Never infer a tool effect or delivery from the presence of a pending execution. Known failures may have visible user messages; uncertain turns remain clearly marked rather than disappearing from history.

## Execution and lost-acknowledgement recovery

States: `pending`, `running`, `completed`, `failed`, `uncertain`.

- Atomically persist the owner-scoped request identity, validated payload binding, app conversation, original user message and acceptance before returning `202`. Use a uniqueness constraint, not a check-then-insert race. A resource/dispatch failure before durable acceptance must not be reported as accepted.
- Server-side payload binding includes exact original content and conversation identity. Reuse of an accepted request identity with identical input returns its existing execution/status without dispatch; different input/conversation conflicts with `409 request_conflict`. Do not expire deduplication records while retained conversations could replay those identities. Scope creation/message identity namespaces explicitly; message identities cannot migrate between conversations.
- For an already accepted identity, authenticate and verify its exact input binding before checking current archive/busy state; return that existing execution without dispatch even if it has since been archived. A different payload still conflicts.
- Only one active turn per conversation: reject a different overlapping turn with `409 conversation_busy`. Global bounds are below. An uncertain turn blocks conflicting new turns until safely resolved or owner-reviewed; timeout is not permission to start over.
- `pending` → `running` → `completed` or known `failed`; an ambiguous dispatch or interrupted turn becomes `uncertain`. Reconcile uncertainty only through supported evidence, never a blind re-execution. Accepted work outlives the client connection. Completed output and its history association must be durable before reporting completion.
- Before dispatch, the client may persist only request UUID, opaque conversation ID, server/fixed-owner scope, submission phase and timestamp. No message body, content hash, offline send queue or transcript database. Unresolved identities survive credential rotation for the same owner.
- If the app closes or disconnects before `202`, look up the original UUID without the message body or server execution ID. A known result recovers status/history. `404 request_unknown`, timeout or unavailable lookup means unresolved, not proof that the original POST was rejected: it may still arrive. Keep the original marker and show an actionable unresolved state; never automatically POST it again, mint a replacement UUID or reconstruct missing text.
- An explicit definitive validation rejection can be shown as rejected. Unknown transport outcome cannot. Owner-reviewed reconciliation may release the blocked operation only once its outcome is established or the risk is consciously reviewed; V1 does not promise exactly-once tool effects.

Completed turns return only the final visible response. Poll status while the app is active, initially every 2 seconds, backing off to at most once per 10 seconds when pending for longer or unavailable. No background-task guarantee or streaming.

## Pagination and order

Default page size 20; maximum 50. Conversation lists sort by `updatedAt` descending, then opaque ID as a stable tie-breaker. Message pages return newest sequence first and traverse older snapshots; the client merges by ID and displays loaded messages in ascending sequence order. This T5 refinement keeps new replies visible without downloading the entire transcript. Cursors are opaque, authenticated-owner/resource/filter-bound server tokens. A cursor pins an app list/history snapshot so traversal neither skips nor repeats records as new messages arrive or metadata changes. A fresh list fetch reflects archive/rename changes; do not silently reuse a cursor with a different filter or conversation. Invalid cursors return `400 invalid_cursor`; expired snapshots return `410 cursor_expired` and require a fresh traversal. Initial cursor lifetime: 5 minutes. No internal session/path/SQL details in cursors.

## Initial contract bounds

These are concrete starting limits for mocks and later validation; D2 must confirm OpenClaw compatibility before live implementation. Reducing a limit later must produce an explicit client validation error, never truncation.

| Boundary | Initial value |
|---|---|
| Request JSON body | 64 KiB UTF-8 bytes |
| User text | 16,000 UTF-8 bytes; reject empty/whitespace-only text without altering accepted original text |
| Title | 1–80 Unicode scalar values, nonblank plain text; no control characters |
| IDs and cursors | Resource ID ≤128 ASCII characters; request UUID in canonical UUID form; cursor ≤2 KiB |
| Pagination | 20 default, 1–50 inclusive |
| Concurrency | 1 active turn/conversation, 2 globally; no unbounded pending queue |
| Authenticated rate | 60 requests/minute/owner with burst 10; `429` and `Retry-After` on excess |
| HTTP client timeout | 15 seconds; loss of acknowledgement does not cancel accepted work |
| Execution observation deadline | 20 minutes before explicit reconciliation/review; not an automatic retry/cancellation authority |

Server implementation must additionally bound response decoding, storage/log growth and invalid-auth traffic appropriately for one owner. Message history pagination cannot split/truncate one accepted message. If upstream replies can exceed a safe envelope, resolve that constraint explicitly in D2 rather than silently losing content. No gateway tool/internal output is forwarded to pad a response.

## Errors and client action

| Status / code | Action |
|---|---|
| `400 invalid_request`, `invalid_cursor` | Correct request; never show raw parser/stack output |
| `401 unauthorized` | Clear private in-memory display; require owner enrollment/replacement; do not expose token |
| `404 conversation_not_found` | Unknown/manipulated/foreign namespace indistinguishable; no leaked ownership |
| `404 request_unknown` | Lost-ack lookup stays unresolved; not retry authority |
| `409 request_conflict`, `conversation_busy`, `conversation_archived` | Explain conflict; no automatic write retry |
| `410 cursor_expired` | Restart read-only traversal |
| `413 request_too_large` | Reject before execution; retain original text only in memory if app remains open |
| `429 rate_limited` | Respect `Retry-After`; do not automatically replay a POST |
| `503 unavailable` | Show unavailable; reconcile any unacknowledged POST by original identity later |

An HTTP failure after dispatch can still have an unknown outcome. Only evidence of rejection before acceptance is definitive. Human-readable errors are fixed safe strings with a correlation ID, not conversation content, prompts, tool results, paths or secrets.

## Synthetic review cases

`ios/CortanaTests/Fixtures/app-api.json` supplies two conversation records, one page of visible message examples, a pending/completed/uncertain execution, and unknown-lookup/conflicting-reuse errors. Fixture content is deliberately sample data and must never be presented as live production history.

T2 is documentation/static data only; it implements no runtime behavior. Reviewed cases for subsequent tests: same/different-payload duplicate identity; delayed original POST after unknown lookup; app termination before acknowledgement; archived turn completion; two conversation histories; wrong owner/session fields rejected; message/list pagination boundaries and expired cursor. Behavioral tests precede implementations in the corresponding tasks. The T3 shell implements only injected in-memory list/create/open, not this complete server contract.
