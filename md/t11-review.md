# T11 — mock visible-history review

Status: **complete locally; stopped before T12/live adapter work**. The owner approved S1 and authorized T11 under Red → Green → Refactor, with all three live gates open and no staging, commits or pushes. [PLAN.md](PLAN.md) records completion and the stop boundary. No specification requirement was relaxed or production transcript database approved/created.

## Test-first increments and verification

Commands run from `server/`:

| Increment | RED evidence before corresponding implementation | GREEN |
|---|---|---|
| History projection, endpoint and pagination | All 9 new history cases failed. Positive controls were added during RED so an unrelated 400 response could not make a cursor/query test pass | Full 47/47 regression |
| Fake user/reply capture and recovery relationships | All 10 new capture cases failed | Full 57/57 regression |
| Original-text integrity, assistant-role association and provider read errors | 3 new cases failed while the prior 9 history cases passed | Full 60/60 regression |
| Provider prepare/publication error sanitization | 2 new cases failed while prior capture cases passed | Full 62/62 regression |
| Bounded metadata read before provider fetch | New resource-bound case failed | Final **63 passed / 0 failed / 0 skipped** |

Final `npm test` and `npm run check` pass; `git diff --check` passes. No package, runtime, global tool or iOS implementation was changed. JavaScript runs directly, with syntax validation rather than a compilation result. The shared exact-payload-binding helper was extracted so submission deduplication and user-history integrity use the same encoding; projection, source capture and HTTP routing remain separate responsibilities. Existing successful fake-agent fixtures now supply explicit visible completion text, with their assertions preserved. An identifier-only result has its own negative test and remains uncertain; no fallback reply is fabricated to keep tests green.

A separate real-process HTTP smoke used private temporary state, a generated synthetic credential and an ephemeral loopback port. It verified create/submit, two message pages, exact original Markdown/whitespace, archived history, restart, persisted execution lookup, missing-provider-history 503, and no history fabrication/redispatch on duplicate submission. The approved outside-sandbox invocation passed and cleaned up temporary state. This smoke is not part of the 63 automated cases. No physical-device, native OpenClaw or production result is claimed.

## Implemented behavior

- `GET /app/v1/conversations/{id}/messages` returns stable newest-sequence-first pages through the existing short-lived opaque snapshot mechanism. The client contract still displays loaded messages in ascending order. Cursors bind the fixed owner, resource and conversation; expired/restarted/evicted snapshots require a fresh read-only traversal. No message is split or silently truncated.
- The `History` boundary resolves the app-owned session mapping server-side. It validates request ownership, message identity, positive unique sequence, timestamps, content types and completed-assistant association, then returns only the seven documented Message fields. It excludes system/tool/reasoning/context-summary events and incomplete assistant output; unknown/nested provider fields never enter the DTO.
- Exact accepted user text is checked against the existing protected keyed payload binding. A compacted summary or whitespace rewrite fails closed instead of being displayed as the original. This detects loss/substitution; it cannot reconstruct missing content or prove native retention.
- The fake provider stages original user data without publishing it during a SQLite transaction. An acceptance rollback leaves no orphan provider record. After metadata commit, publication occurs before 202/dispatch. A publication failure leaves the known execution uncertain, returns a fixed safe error, and never dispatches or retries it.
- Fake completion requires explicit visible reply text and publishes that text to the fake source before reporting completed metadata. A failed completion commit retains the visible source reply while status stays uncertain; repeated identities do not duplicate user/reply records or execution effects. A known failure remains distinct from an ambiguous outcome.
- Archive/restore affects app metadata only. Archived history remains readable, accepted work can complete, and replay of an accepted identity after archive does not change provider contents or retention. No Shared Knowledge or native OpenClaw session mutation exists.
- Provider failures are normalized to safe 503 responses and cannot choose public status/error text. Scope, duplicate/invalid identities, malformed content, missing originals or missing completion references fail closed rather than returning a misleading partial history. Local bounds reject explicitly without deleting retained metadata or publishing truncated content.

## Fake source and durability limits

`FakeHistoryProvider` is an **in-memory synthetic provider**, not a persistent transcript implementation. Its record shape is application-owned test data, not an asserted OpenClaw RPC/event schema. It has no disk writer, network client, native database reader or production configuration. The fixture contains only synthetic text/markers. Metadata SQLite still stores no user/reply/tool text; no transcript table, extra database or backup engine was added.

Restart/compaction tests retain synthetic provider backing while creating a fresh provider and reopening metadata. The fixture models context compaction by removing internal/context-summary records while keeping originals. An isolated restore test copies the closed synthetic metadata SQLite file and supplies a cloned retained fake backing, then verifies exact history, owner identity, replacement credential access, archive state and message/execution associations. These establish local relationships only; they are not native compaction, durable external history, production backup or actual Lume restore evidence.

**The default mock CLI loses its in-memory history on process exit.** Execution metadata survives, but a fresh provider cannot satisfy retrieval of earlier completed history; the endpoint returns 503 rather than fabricating or replaying it. A completed execution status alone is therefore not a promise that this mock's history is available after a fresh-process restart. Independent metadata/provider publication is not a proven atomic durable native capture protocol. The full original-user/visible-assistant persistence requirement remains binding on the eventual verified native path or a separately approved fallback design.

Local resource limits: fake backing is bounded to 4 MiB without expiration/deletion; a history load bounds provider records and execution metadata to 10,000 each; existing snapshots remain bounded to 1 MiB, with the five-minute/128-token cache. Over-budget loads fail 503 and over-budget completion publication becomes uncertain; content is not truncated and records are not expired to make space. A complete roughly 78 KiB Markdown reply is tested as one message. These are explicit mock limits, not verified native payload/retention capabilities. Histories exceeding the local snapshot budget may be unavailable even though their synthetic source data remains; a real supported paginated provider and production response limits must resolve that constraint before live acceptance. No unconditional full-scale native-history claim follows from these fixtures.

## Security review and scope

The focused review covered ownership/session binding, visible-only projection, exact user-text integrity, provider errors, capacity/failure behavior and no replay. The corresponding failing tests exposed and corrected role/reference confusion and unsafe provider error propagation. Existing authentication/revocation, metadata rollback, concurrency and three real SIGKILL recovery cases remain green.

The iPhone implementation and its existing owner edit to `CredentialStore.swift` are unchanged. All operations in this task were local; no SSH, Gateway connection, credentials from production, service restart, Serve change, alarm invocation or Discord operation occurred. No staging, commit or push was performed. T11 was divided into focused test-first slices; there is no product-scope deviation or new production transcript infrastructure.

## Stop boundary and outstanding gates

T12 is the next task in plan order and begins live adapter code. **Stop here before T12**; T13/T14 and later work were not started. This is the owner's requested pre-live-work stop, not a new numbered checkpoint or replacement for existing gates.

All three gates remain open:

1. Complete, indefinite native original-user/visible-assistant history through compaction/restart; Gate B remains unresolved. Native history remains preferred. A separate protected transcript store requires demonstrated need and explicit design approval before implementation.
2. Least-privilege Gateway credentials, Cortana/app-session isolation, policy/initialization preservation and visible-output semantics. The fake provider does not verify these.
3. Controlled native durable request/status recovery and deduplication semantics, including uncertain dispatch. Local metadata/fake tests do not establish native guarantees or exactly-once tool effects.

Existing backup coverage, installed interface details, production runtime/limits and any controlled test/deployment packet remain subject to their approved discovery and production-action boundaries. Owner review of T11 does not waive any of these prerequisites or authorize production modifications.
