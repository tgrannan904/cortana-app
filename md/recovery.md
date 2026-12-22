# D2.1 — minimal execution and New Chat recovery contract

Status: **architecturally owner-approved, 2026-12-21**, aligned with [SPEC.md](SPEC.md) and [api.md](api.md). Normal connected complete visible output is mandatory; disconnected original response recovery is best effort. Known execution status/dedup metadata persists in the existing API database independently of reply availability. Some interrupted executions may remain inconclusive and tracked; no automatic resubmission. Gate 3/runtime verification remains outstanding in existing tasks; this document implements no code or production action.

Reuse the [installed-source findings](d2-1-source-followup.md): backend `agent` supports expected-existing-session guards, native wait observations are bounded rather than durable app state, audit evidence is best-effort and terminal-reply snapshots are capped at 4,096 characters. Preserve the mandatory guards and durable app status; never present a clipped snapshot as complete. No additional discovery unless a concrete implementation blocker arises.

## Minimal durable state

| Location | Allowed durable data | Excluded |
|---|---|---|
| iPhone | Existing protected app credential; opaque active conversation ID scoped to configured server/fixed owner; independent outstanding request UUID/kind/original opaque conversation association/submission phase and necessary timestamps | Native keys/run IDs, user text, response/notice text, drafts, offline queue, raw content digests, old-chat catalog |
| Existing app metadata SQLite | Fixed owner/credential relationships; active opaque ID and protected exact native mapping; creation intent and expected prior active ID; original request UUID/kind/target; protected equality binding; acceptance/dispatch/execution phase; native acceptance/run/reply references; terminal/result-availability facts and stable opaque reply IDs | Message/response plaintext, history snapshots, native transcript copy, tool/reasoning/prompt payloads |
| OpenClaw | Its existing native state, context and records under unchanged native policies | No application-driven retention/backup/maintenance change |
| RAM | Current draft/display, input while attempting its one dispatch, complete validated current response or old-operation notice while displayed | No disk HTTP cache, debug payload logs or persistent notification bodies |

Keep identity/tombstone protection for previously used request IDs; never evict it simply to accept an old UUID as new. This is small non-content execution safety metadata, not indefinite transcript retention. Storage/capacity failures fail closed. Existing backup infrastructure must cover the necessary non-content relationships; no new backup platform or transcript restore is required.

## Acceptance and dispatch boundaries

1. The client assigns a UUID **once per intended operation**, persists its non-content marker before POST, and keeps original message text only in memory. A UUID is not regenerated per network attempt.
2. The server authenticates, validates the closed input and atomically claims fixed-owner/UUID uniqueness with exact-input binding. Known identical intents return the original operation before evaluating a newly changed active pointer or busy state. Conflicting reuse fails. New message intents must target the current available binding; old accepted operations never retarget.
3. Persist app acceptance before acknowledging it. Persist the exact native target and dispatch intent before the one native send/create attempt. Do not add a durable content queue. If native work has been admitted, it must continue independently of iPhone connectivity and New Chat, using the supported native capability once verified.
4. Store validated native acceptance/run references when received. Recognize terminal execution only through authoritative matching evidence; match key + physical session + original operation/run, not “latest message”, timing or text equality. Return complete verified visible output during normal connected operation. Following disconnection, recover the complete original body only best effort; never substitute capped snapshots.
5. Client status reads use original UUID without original text, native ID or a still-active old chat. No automatic native/app POST replay after unknown outcome. Repeating an already accepted HTTP identity must start zero additional native turns.

| Interruption/evidence | Safe behavior |
|---|---|
| Client stops before any send | A known unsent draft is discarded with process termination. Never queue it for later transmission. |
| Client loses POST acknowledgement | Keep the marker; authenticated GET by original UUID. A 404 may race a delayed original POST and remains unresolved. |
| Server dies before a durable dispatch-intent claim | If durable evidence proves no dispatch was possible, record a known pre-dispatch failure; lost in-memory content is not reconstructed/submitted after restart. |
| Server dies after dispatch-intent claim but before recording native acceptance | Reconcile only through supported operation-specific evidence. If no exact native lookup exists or evidence is missing, remain uncertain; do not call send/create again. |
| Native run is known pending/running | Observe by exact reference while foregrounded; loss of socket/app/API does not mean canceled. |
| Native terminal run and complete safe reply verified | Persist only terminal/native reply-reference metadata, deliver complete result in RAM. Later loss of native result is explicit unavailable, not permission to re-execute. |
| Turn completion verified, full original reply unavailable | Persist the verified completion in the existing API database and show “Request finished. The original response is unavailable.” Omit truncated snapshot text; do not infer a specific external effect or change known completion into uncertainty. |
| Native session missing, run lookup unknown, timeout or observation deadline elapsed | Preserve original UUID/target and uncertainty unless authoritative evidence proves the outcome. No new UUID/replacement target as a recovery shortcut. |
| Authentication removal/revocation | Clear private display and stop access; retain non-content tracking. Credential replacement for the same fixed owner can recover known UUIDs. |

A native completed turn does not prove every consequential tool effect succeeded or was undone. Preserve existing authorization, conflict handling and readback. Known run failure can follow partial effects; uncertainty is distinct from failure. No exactly-once downstream-effect claim is added.

## Active-session lifecycle

Normal relaunch restores only the opaque active ID and known outstanding markers. Validate that ID against the protected unchanged native binding without reading old messages. Display starts empty; native context can still be available. Background/lock does not intentionally clear either binding or live in-memory display. No elapsed-time reset or silent fallback.

No binding → offer explicit New Chat. Native session missing/expired/replaced → disclose context unavailable before replacement. A transient network error is not definitive expiry. Do not adopt another session or use preflight resolution alone as proof that a later send cannot create/rotate a target. The installed atomic guard remains a native-fit blocker.

New Chat has its own durable creation UUID and expected previous active ID. The prior active ID remains until canonical new binding verification and compare-and-set succeed. An uncertain create never gets a second native create attempt; only supported creation-specific evidence may settle it. Any successfully created but unselected/ambiguous native target is left untouched pending separate owner direction, not automatically deleted or reused.

## New Chat while an operation is outstanding

- Show a confirmation that previous work is not canceled and may complete. Declining changes nothing. The confirmation does not bypass calendar/knowledge authorization.
- On confirmed successful New Chat, switch the active pointer and clear displayed messages. Keep every earlier unresolved UUID and original mapping independently; never cancel, remove its tracking, release its uncertain execution slot or auto-submit it in the new session.
- The global two-turn cap and one-turn/session constraint remain. A new conversation can be created even when sends must wait or receive a safe busy response. No unbounded offline/native queue is introduced.
- Recover known old operations by UUID on foreground/relaunch. Render their eventual safe outcome as a lightweight **in-app status notice**, keyed by that UUID, with content only in memory. Do not add a conversation/execution history screen or native push dependency.
- A reply may enter normal chat rows only when its original conversation ID equals the current active ID. Otherwise it belongs only in the operation notice. Recheck this condition at publication, including after awaited work, credential change and a newer New Chat.
- Keep client markers until the outcome has been surfaced/acknowledged, or explicitly remains unresolved. Remove a resolved marker only after that handling; server dedup metadata is retained. Repeated reads/notices cannot duplicate execution; deduplicate live notices by UUID and chat reply parts by `(requestId, reply.id)`.
- A previously unaccepted delayed old-target POST arriving after the switch must fail active-target checks without native dispatch. A previously accepted same-UUID replay still returns its original status without dispatch. Unknown lookup alone cannot settle the client marker.

## Minimum remaining backup/restore requirements

Reuse existing backup operations for the **app's non-content metadata and protected credential recovery/reissuance**. Shared Knowledge verification and a VM backup with restore testing skipped do not establish this coverage. Establish the actual included app state paths, consistent SQLite method and a latest successful applicable backup; verify an isolated synthetic recovery of active mapping, outstanding original-operation associations and duplicate protection during the existing T16.2 task.

A stale/restored database may lack evidence of effects that already occurred. Recovery must not resume dispatch from restored pending rows or treat absent UUIDs as permission to replay. Keep mutations fail-closed until the existing owner-reviewed recovery/reconciliation procedure establishes safe operation; credential recovery/rotation must preserve fixed-owner semantics. Do not overwrite production to test this, invent a background replay queue, require native transcript backups or claim guarantees from an untested VM/Shared Knowledge backup.

## Approved outcome presentation and implementation boundary

Verified completion with no complete original body: **“Request finished. The original response is unavailable.”** Missing execution evidence: **“Outcome uncertain. This request may still complete. Do not resend it.”** Keep the messages distinct and accessible. Verified turn completion is never confirmation that a particular external effect succeeded; existing authorization/readback requirements remain. Reply loss alone must not turn verified completion into uncertainty, and missing status must not be promoted into completion.

The owner accepts inconclusive interrupted executions and best-effort original reply recovery. Preserve original identities, independent old-operation tracking, native expected-session constraints and no automatic resubmission. No app transcript store, historical reader or new infrastructure is required. Existing T12–T15 tasks verify these behaviors; architecture approval is not runtime acceptance. Prepare T5.1 for owner review and stop before implementation or production contact.
