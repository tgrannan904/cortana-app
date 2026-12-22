# S1 — mock backend owner review

Status: **owner-approved**. This historical record describes S1 before T11; the owner subsequently authorized T11 mock-only. Current results and stop boundary are in [T11 review](t11-review.md). D2 is owner-approved with the three live gates still open. T8–T10 are complete locally using synthetic credentials/data and a fake agent. No files have been staged or committed by the agent, and nothing has been pushed. The existing owner change to `ios/Cortana/CredentialStore.swift` was left untouched.

## Results and TDD evidence

All commands below run from `server/`:

| Increment | RED observed before implementation | GREEN / verification |
|---|---|---|
| T8 authentication/state | 9/9 tests failed against the scaffold | 9/9 passed |
| T8 loopback transport/admin and error correction | 4 failures with 8 prior cases passing | Full 12/12 passed; syntax checks passed |
| T9 conversation metadata | All 9 new cases failed before routes/store existed | Full 21/21 passed; syntax checks passed |
| T10 execution state | All 12 new cases failed before execution routes/schema existed | Full 33/33 passed |
| T10 real process interruption | All 3 new child-process tests failed before fault-boundary hooks | Full 36/36 passed |
| Review correction: resource identifier bounds | New ASCII/length-bound test failed with 404 instead of validation rejection; existing symlink protection independently passed | Full **38/38 passed, 0 failed, 0 skipped** |

Final automated regression: `npm test`. Final JavaScript build/syntax validation: `npm run check` (passes). JavaScript runs directly; there is no compilation or TypeScript build to claim. Test runner is Node's built-in runner; no third-party dependencies or test framework were installed. The source was reviewed for correctness, simplicity, separation, input/auth boundaries and bounded resource use. No additional general-purpose framework or worker service was introduced.

Separate runtime smoke: launched `src/main.mjs` on an ephemeral loopback port with private temporary state and a generated synthetic credential; verified health, conversation creation, submission, completed lookup, graceful stop/start and recovery of the same completed execution identity. The first sandboxed smoke could not establish startup; the approved outside-sandbox retry passed. No production service, route or credential was involved. Temporary smoke/test state was cleaned up. This smoke is separate from the 38 automated cases.

The iOS suite was not rerun: this increment modifies no iOS source. Prior 53/53 simulator results are historical C3 evidence, not a new verification of the owner's separate iOS edit. No physical-device or live OpenClaw result is claimed here.

## Implementation decisions

- Dependency-free Node ES modules, built-in HTTP/test runner/SQLite. Locally verified Node v25.8.1; SQLite binding is a release candidate on that runtime. `engines >=24` states API compatibility intent, not tested support for every Node 24 patch. No runtime was installed or upgraded. A supported, patched production runtime remains to be verified before deployment; this local runtime is not a production recommendation.
- One server-controlled owner, independent of credential/device identity. Manual stdin-only enrollment/revocation stores credential digests in a 0600 atomic/fsynced file under a 0700 current-owner state directory. Recheck credentials on every request, including reused HTTP connections. Rotation/revocation does not delete conversation/execution metadata. No registration/recovery HTTP API.
- Protected app-owned SQLite metadata/execution state, separate from OpenClaw, alarm state and Shared Knowledge. Parameterized SQL, unique request constraints, immediate transactions, FULL synchronization and rollback tests. Server-generated `mock:cortana:app:...` bindings are synthetic and are never returned to clients; no native session is created.
- Closed request schemas, validated JSON/UTF-8, exact text preservation, strict title/pagination/request-ID/resource-ID bounds and safe content-free errors. Archive/restore changes only app metadata and retains accepted execution relationships.
- Immutable conversation snapshots with opaque owner/resource/filter-bound cursors. Five-minute lifetime; restart/expiry/eviction requires fresh read-only traversal. Snapshot/cache/list/storage limits fail explicitly rather than truncating or expiring retained application records; exact local limits are in [development.md](development.md).
- Persist acceptance and owner/request/conversation binding before scheduling. Same identity/input returns the original state; exact changed content or conversation conflicts. One active turn per conversation, two globally; uncertain work holds those bounds. Persist a keyed exact-payload binding, not user/reply/tool contents. No transcript store or replay queue was introduced.
- Startup marks unfinished work uncertain rather than redispatching. A known terminal result remains durable; actual process interruption after acceptance, after the running-state commit and after a synthetic effect leaves the original identity uncertain. Duplicate POSTs and read-only lookups never repeat the fake effect. Twenty-minute observation expiry is uncertainty/review authority, not retry/cancellation authority; a later result from the already-known in-flight fake may reconcile completion.
- HTTP is explicitly local/mock-only: hardcoded IPv4 loopback, bounded headers/body/connections/timeouts, no browser CORS, TLS deployment, routing, alarm endpoint, Gateway client, streaming or iOS transport integration. Request/content logging is disabled; output is constant operational startup/admin/error text. Production logging retention remains a deployment concern, with no content logging enabled here.

## Security findings and limits

The focused review found and fixed two boundary errors using failing tests: the invalid-auth rate-limit response carried the wrong error code; conversation-scoped resource IDs needed the documented ASCII/length validation. No raw SQL exception, bearer credential, user text, internal session binding or tool output is returned in error responses. Real SQLite abort triggers cover acceptance and completion persistence failure; they are not mocked transaction calls.

Private state and no-follow checks prevent using a public final state directory, credential-file symlink or database-file symlink as normal state. The intended operation is one API process and one manual administrator at a time, not a multi-process service cluster. Local in-memory rate/cursor limits reset on restart. These constraints must be considered in the later production packet; no distributed limiter, lock service or extra infrastructure is added.

The local API's effective owner/session checks are proven only against app-owned synthetic metadata. They do not prove Gateway token privilege, runtime Cortana/session isolation, initialization, calendar/knowledge authority or tool policies. The fake agent makes no outbound calls and cannot establish native durable recovery guarantees. No native database or production configuration was read or changed in this implementation.

## Deliberate partial contract and plan deviations

There is **no product-scope or specification amendment**. Work stops at S1 after T10, as the owner clarified; T11 requires explicit approval. T8/T10 were split into focused test-first slices and several small source modules rather than the plan's estimated file count. All increments remain uncommitted because the owner's latest instruction supersedes earlier incremental-commit guidance.

The API is a partial mock implementation through T10. In particular, `GET .../messages`, complete visible-history capture/retrieval and persistent message associations are **not implemented**; those belong to T11 and the still-open history decision. Completed fake executions store synthetic assistant-message references only, not durable visible transcripts. Accepted user text is held in memory for the current fake dispatch and is not reconstructed from metadata after a crash. Interrupted work becomes uncertain. This must not be represented as satisfying the full contract's atomic original-user-message capture or completed-visible-history durability requirements. Those requirements are preserved and remain outstanding for the history path and eventual live design. No duplicate transcript infrastructure is introduced to mask that gap.

The local HTTP allowance is solely for synthetic development on loopback. It does not amend the trusted private HTTPS requirement for an eventual deployed app API. Numerical bounds remain local/provisional until compared with the verified native interface. Production backup/restore coverage is not established by opening/restarting a local SQLite file, and no backup system or production restore was built/run.

## Remaining blockers and owner decision

The same three gates remain open:

1. Native complete, indefinite user/visible-assistant transcript retention through compaction/restart; Gate B remains unresolved. Prefer the native capability. Any necessary protected transcript-store alternative still requires a separately approved design before implementation.
2. Least-privilege Gateway credentials and verified Cortana/app-session isolation and effective policies; token mode/API checks alone do not close Gate A.
3. Controlled native durable request/status recovery verification, including ambiguous dispatch and deduplication lifetime; mock success does not establish this.

Exact installed RPC semantics, applicable policy/initialization evidence, native visible-output projection, existing backup coverage, production runtime and routing/deployment evidence remain dependent discovery/design work. Existing Gateway configuration, Discord and alarm integration are preserved. No production test plan, configuration change or live integration is approved by this checkpoint.

**S1 approval was received, followed by explicit mock-only T11 authorization.** No staging, commit, push or production action follows automatically; the current pre-live-work stop is recorded in [T11 review](t11-review.md).
