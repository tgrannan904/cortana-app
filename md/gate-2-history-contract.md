# Gate 2 — native history contract and preparation stop

Status (2026-12-20): **offline preparation stopped at a demonstrated original-user-text projection blocker**. No runtime procedure has executed. Gate 2 remains open; Gate 3 and T12 remain unstarted. No application implementation, Gateway connection, messages, session/configuration changes, cleanup, dependencies or transcript store were introduced.

## Approved retention architecture

The owner approved proposed global `session.maintenance.maxDiskBytes: false`, but explicitly did not authorize applying it. Global storage-growth impact is accepted subject to appropriate disk monitoring and verified native-history backup coverage before production deployment. Preserve other maintenance, existing authentication, initialization, tool policies and integrations. This approval does not waive complete original-user/visible-assistant history or approve a duplicate transcript store.

## Exact inspected request contract

Owner-supplied installed `sessions-CLLc4meF.mjs:2165–2194,2356–2374` defines closed parameter objects:

| RPC | Required parameters | Optional parameters confirmed in installed schema |
|---|---|---|
| `chat.history` | Nonempty `sessionKey` | Nonempty `agentId`; string `cursor`; integer `limit` from 1 through `CHAT_HISTORY_MAX_ENTRIES`; integer `maxBytes` at least 1024; nonnegative integer `offset`; positive integer `pendingBefore`; bounded unique `inputRunIds`; nonempty `messageId`, `sessionId`; `maxChars` and `toolResultMaxChars` from 1 through 500,000 |
| `chat.message.get` | Nonempty `sessionKey`, `messageId` | Nonempty `agentId`, `sessionId`; `maxChars` from 1 through `CHAT_MESSAGE_MAX_CHARS` |

The named maximum-entry and full-message constants were not resolved in this pass; do not substitute SDK values. The installed reference documents a 512 KiB history message budget and a full-message field maximum of 8,000,000 characters, still subject to the WebSocket envelope. Schema acceptance alone does not establish every parameter combination's semantics. These RPCs remain available only through server-built parameters and the dedicated device-only connection; no generic app RPC or native cursor passthrough is proposed.

Previously inspected `chat-B-2iX_3I.mjs:32–135` selects the canonical session through shared history access, uses the requested physical session ID when present, and returns explicit `not_found`, `not_visible` or `oversized` outcomes. Its visible message envelope is checked against 26,213,376 serialized bytes. Full-message retrieval uses the same display projection; it is not a raw-original-text escape hatch.

## Pagination, ordering and identity

Installed client/session references establish:

- Tail pages expose `hasMore`/`nextOffset`; offsets describe a current projection and are not durable bookmarks through reset/compaction.
- Anchored reads use `messageId` and the returned physical `sessionId`. Directional `olderCursor`/`newerCursor` values continue full pages. Continue through empty filtered pages while the directional cursor exists; an empty page alone is not end of history.
- `windowReset: true` means the selected source is no longer available. Treat it as an interrupted traversal and reopen safely, not successful end-of-history or permission to send messages.
- Native `__openclaw.id` identifies a transcript entry and `seq` its positive record sequence. Neither is a unique display-row identity: siblings can share both. Preserve siblings as an ordered group. Do not deduplicate by text, timestamp, role or native entry ID alone.
- `deltaCursor` is bounded catch-up, not complete-history pagination. Gate 2 does not implement event streaming or execution recovery.
- A truncated row is a reference requiring explicit full-message retrieval from its physical source. Unavailable, not-visible, oversized or still-truncated content is not a complete message. No summary, placeholder or partial prefix may be presented as the original.

The public API retains newest-first pages with ascending display order after merge. A production implementation must bind opaque app cursors to the fixed owner, app conversation, physical source, traversal direction and selected history boundary. Native cursor values/keys must remain server-side. Append handling must exclude newly appended rows from an in-progress older traversal; branch/reset/source changes must cause a safe restart. Exact native snapshot/revision behavior was not established, so equivalence to the mock's immutable full snapshot is not claimed.

A deterministic, stable **display-sibling** identity and app sequence mapping are still unresolved. Do not invent a native block index, reuse transcript `seq` as a unique app sequence, or discard all but one sibling. An approved design must preserve all visible sibling content and ordering without exposing native IDs. Existing app request/execution associations remain required; native entry IDs alone do not prove those associations. Execution recovery semantics remain Gate 3 and were not investigated.

## Original-user projection blocker

The installed path is:

1. `chat-display-projection.core-DeCpIfcP.mjs:761–820`: recovery/display preparation applies `stripEnvelopeFromMessages` by default, then sanitization, filtering and final bounded display preparation.
2. `chat-sanitize-3YZ9nXrw.mjs:20–61`: user-role text fields and text/input-text blocks pass through `stripUserEnvelopeForDisplay`.
3. `user-envelope-display-c4XHAD7a.mjs:4–71`: that function strips internal metadata, recognized channel/timestamp prefixes, standalone message-ID hints and a recognized legacy subagent envelope.

`stripMessageIdHints` removes lines matching `^\s*\[message_id:\s*[^\]]+\]\s*$` outside Markdown code. It takes text alone and does not establish whether a matching line was authored by the user or inserted by OpenClaw. For example, this legitimate original text contains a removable line:

```text
Keep this literal line:
[message_id: synthetic-literal]
End.
```

The hint-removal function removes the middle line. Similarly, recognized bracket prefixes can be stripped, and removal can normalize CRLF in affected text. Ordinary safe Markdown passing a runtime example would not prove fidelity for these valid inputs.

This is installed implementation evidence of a **lossy display transform**, not evidence that stored transcript bytes were deleted. No live user message was submitted to demonstrate it. A documented, supported original-text field/reader that avoids the transform has not been established. No raw internal database reader, unverified HTTP alternative, reconstructed text from a digest/summary, escaped-input workaround or duplicate transcript store is proposed. Existing exact-text payload checks could detect a mismatch and fail closed; they cannot recover the missing text.

## Visible assistant projection

`projectChatDisplayMessagesWithState` can expose separate activity data, suppress control/internal content, merge TTS supplements, synthesize error-display messages and include commentary fallback rows. `projectChatDisplayMessage` can select one projected row or combine fallback content according to options. Therefore, role alone and a generic flattened `content` field are not an established complete-visible-assistant contract.

The future adapter must allowlist verified user/assistant text, exclude activity, tool calls/results, reasoning, internal prompts, control/boundary markers and synthetic diagnostic replacements, and preserve all genuine visible assistant content. Do not discard genuine content simply because multiple messages belong to one request. Exact content-block/phase/sibling rules require further supported evidence. No native projection acceptance or full hidden-content exclusion is claimed by the mock tests.

## Mock size limitation — proposed resolution, not implementation

Inspected `server/src/pagination.mjs` loads the complete result before enforcing a 1 MiB snapshot ceiling. `server/src/history.mjs` also caps execution metadata and provider records at 10,000 and fake backing at 4 MiB. These are explicit mock protections, not acceptable permanent production conversation limits. Increasing them would retain a full-history memory dependency and would not resolve the contract.

The proposed T12 change is a **bounded paginated native provider**, with bounded page/row decoding and short-lived server-owned continuation metadata. Fetch and validate only needed native windows and the corresponding execution associations; never fetch the entire transcript or every execution to produce one page. Keep source transcripts in OpenClaw. Cursor eviction/restart invalidates a traversal token, not retained history. No total-message, total-byte or automatic-history-expiration cap is authorized. Individually oversized messages remain a separate explicit native limitation; bounded pagination does not solve it by splitting or truncating a displayed message.

No code changes are made before T12 approval. Reuse the existing tests as requirements, preserving exact text, archive-read behavior, ownership/cursor isolation, ordering, missing-content failure, duplicate protection and sanitized errors. When implementation is authorized, use TDD for a paged synthetic provider whose aggregate history exceeds 1 MiB and 10,000 records while each page remains bounded. Assert complete traversal, bounded fetches/metadata lookups, preserved siblings and zero dropped/duplicate visible messages. Extend existing tests for reset/empty-page/cursor/source changes, lossy user-text patterns and explicit oversize failure. These tests do not require a duplicate store, new dependency or production fixture. Existing 63/63 mock evidence is reused, not rerun or relabeled as native acceptance.

## Runtime proposal and stop boundary

The retained Gate 1 fixture is:

`agent:cortana:cortana-gate1:b6496556-c22f-443f-aea6-91aa21fa1c6d`

It is empty. Reusing it is appropriate only for a separately approved **read-only baseline**, not proof of original-message projection or two-page traversal. The precise candidate RPC sequence is:

1. One backend connection using the existing dedicated identity, SDK, device credential and tunnel; protocol 4, operator role, request exactly `operator.write`, existing strict grant validation/redacted diagnostics and no shared credential/fallback/retry. Preserve existing credential safeguards.
2. `sessions.resolve` with exactly:

   ```json
   {"key":"agent:cortana:cortana-gate1:b6496556-c22f-443f-aea6-91aa21fa1c6d","agentId":"cortana","allowMissing":true}
   ```

   Require successful resolution to this canonical key and Cortana; reject missing/ambiguous/foreign targets. Discard response content except validated match flags.
3. `chat.history` with exactly:

   ```json
   {"sessionKey":"agent:cortana:cortana-gate1:b6496556-c22f-443f-aea6-91aa21fa1c6d","agentId":"cortana","limit":1,"maxChars":500000}
   ```

   Require a successful full-page response with an empty `messages` array and no continuation indicating undisclosed history. Validate reported source identity against the retained fixture where the response exposes it; missing required evidence or unexpected/pending/activity content is an ambiguous stop. Do not display or persist response content. Stop on the first error or unexpected result; no other RPCs, writes, retries or automatic cleanup. Close the connection.

This is an exact **proposal**, not an executed test or a prepared/tested launcher. It is not recommended as the next operation while the known fidelity blocker is unresolved: an empty-history pass would add little evidence and cannot close Gate 2.

No content-producing or native archive/reset/compaction test is ready for approval. Do not submit a message merely to reproduce the source-level rewrite. A normal first message may trigger existing Cortana initialization/tools; a harmless prompt is not a tool-execution boundary. Do not use `chat.inject`, direct transcript writes, policy overrides, additional scopes or another session to fabricate evidence. The owner's current direction permits preparing a future use of the retained session, but does not authorize changing it now.

If a supported lossless retrieval path is established under a separately scoped owner decision, then prepare the minimum fixture: one synthetic normal turn with exact whitespace/Markdown/Unicode and literal envelope/hint-looking text, at least two visible rows traversed with `limit:1`, repeated read-only traversal for stable identities, and explicit full-message/truncation checks where justified. The exact send schema, content, permitted initialization effects and stop conditions must be presented before approval. Do not claim this incomplete future packet is executable or approved. Runtime archived/restart/compaction coverage remains separate and unexecuted.

## Minimum remaining backup requirements

Before production deployment, using existing backup infrastructure only:

1. Establish inclusion of Cortana's native agent SQLite database, all required retained active/archived generations and authoritative session/archive/cold files, including any custom paths. A supported native self-contained backup can embed verified cold payloads; a file/VM copy needs a documented consistent capture method and required sidecars/files. Do not assume a live main-database-file copy is sufficient.
2. Identify the latest successful native-history backup and retention/access protections. November's VM backup predates the December Gate 1 fixture and was not restore-tested. December 2 Shared Knowledge verification supplies no native-history coverage evidence.
3. Establish applicable synthetic recovery evidence from an isolated restored copy using a supported procedure: active and archived original text, session identities and source generations remain readable. No restore over production, new replica infrastructure or private transcript export. A concrete restore command awaits installed backup-mechanism facts and separate approval.
4. Include future app owner/conversation/archive/execution mappings and protected identity state in existing coverage, preserving correspondence with native history. No transcript text is added to app metadata merely for backups. Full new-app restore acceptance remains a later separately approved task.

Appropriate disk-capacity monitoring and owner-directed growth management are production prerequisites under the accepted global retention risk. No new monitoring service/dependency or formal recovery SLA is introduced.

## Owner decision needed

Retain the approved-but-unapplied global retention architecture. Gate 2 cannot close on the current inspected display contract. The smallest next evidence task would be a narrowly scoped check for a **documented supported lossless original-user representation** in the installed native interface, if the owner authorizes it; that is not implemented or silently assumed. No broader architecture, weaker fidelity requirement, transcript-store design, runtime write or privilege escalation is authorized by this report.


## Subsequent 15-minute projection assessment

The owner authorized a bounded offline assessment of breadth, supported alternatives and whether a narrow V1 fidelity exception would be reasonable. [Assessment](gate-2-projection-assessment.md) found multiple pattern-triggered transformations, including multiline/suffix/code-context and assistant-phase risks, not just standalone message-ID hints. No compliant lossless interface was established in the bounded RPC/HTTP check. A narrow exception and content-producing runtime packet are not recommended; completeness, pagination, ordering, duplicate prevention, retention and hidden-content exclusion remain unchanged. No runtime or policy action occurred.
