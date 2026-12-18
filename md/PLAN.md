# Implementation Plan: Cortana iPhone App — V1

Status: Approved by the owner with the final adjustments below. T1 initial local verification and owner-confirmed physical installation/signing are complete; exact profile lifecycle details remain unrecorded; D1 began early but is access-blocked. T2 and T3 implementation/verification are complete. Owner approved the native visual design and physical-iPhone installation/testing. T4–T7 are complete; the owner completed the physical-iPhone walkthrough and approved C3. Final signed simulator regression: 53/53 pass; Release build succeeds.

Source: [approved specification](SPEC.md). This plan implements that scope without streaming, custom app locking, additional device support, or a new backup system. Formal VoiceOver testing and unrelated infrastructure/plugin requalification are not gates.

## Approach and decisions

Begin T1 local development verification and D1 read-only OpenClaw discovery early alongside each other to expose architectural blockers. Develop the native app against a small asynchronous API contract and synthetic mock transport independently of discovery, without modifying production. Neither workstream requires a new repository or shared framework. Mock application progress must not wait on external discovery.

Use separate `ios/` and `server/` directories and independent build/test processes. Keep the alarm service untouched. SwiftUI and URLSession are fixed client choices. Select the smallest suitable server runtime after discovering actual interface and service constraints; do not choose a framework or gateway transport based on an assumed endpoint.

The API authenticates an app credential to a fixed owner and maps opaque conversation IDs to server-controlled Cortana sessions. The client has no gateway credentials, session selector, generic tool API, or control over agent authority. A new protected SQLite metadata/execution store is the proposed simple local persistence choice, separate from the alarm database and Shared Knowledge; finalize it against discovery findings. A transcript store is conditional on a separate approved design, not implicitly authorized by this plan.

Message submission and response retrieval are separate operations: persist acceptance and request identity, execute asynchronously, and recover status and a completed response on reconnect. Use ordinary bounded status polling while the app is active, not streaming or iOS background-execution infrastructure. Treat unresolved dispatch/crash outcomes as uncertain rather than replaying them. Serialize turns within each conversation; reject overlap explicitly as the initial simplest behavior.

Before sending a new message, durably record only minimal non-content request metadata if needed: request identity, opaque conversation identity, submission phase and an optional timestamp, scoped to the configured server/owner. Do not persist message text, a payload-derived content hash, replies, credentials outside Keychain, or a local transcript database. After a lost submission acknowledgement or app closure, recover by the original request identity using an authenticated status lookup that does not require the message body. A missing/unknown lookup is not permission to resend: the original submission may still be in flight. Do not mint a new identity or automatically resend; retain an unresolved state until safely reconciled or reviewed. Remove resolved local markers after reconciliation. Preserve unresolved identities across app closure and same-owner credential replacement; key their scope to the server and fixed owner, not the bearer token. Never apply a marker to a different server/owner.

Use supported history retrieval if it guarantees complete original visible messages. Otherwise stop for transcript-store design approval. Protect state and logs, reuse existing backup infrastructure, and keep operational procedures manual where appropriate for one owner.

All repository Markdown documents belong in `md/`, except `AGENTS.md`, which is the only Markdown file at the repository root. This document contains the ordered task checklist and checkpoints; keep task tracking here rather than duplicating it in another plan or tracker. Paths below are anticipated, not files already present. Each task should fit one focused session and roughly 1–5 files; split a task before execution if discovery or generated project structure makes it larger. Splitting must not expand scope.

## Dependencies and approval boundaries

```mermaid
flowchart TD
    A[T1 Local environment] --> B[T2 Mock API contract]
    B --> C[T3–T7 Native app with mocks]
    D[D1 Read-only OpenClaw discovery] --> E[D2 Integration decisions]
    B --> E
    E --> F[T8–T11 Local server with fake adapter]
    E --> G{Security and history gates satisfied?}
    F --> G
    G -->|Yes| H[T12–T13 Live adapter implementation]
    G -->|No| I[Stop for limitation or transcript design review]
    C --> J[T14 Client and local API integration]
    F --> J
    H --> K[T15 Authorized live verification]
    J --> K
    K --> L[T16 Deployment and recovery packet]
    L --> M[Owner approval of production actions]
    M --> N[T17 Private deployment]
    N --> O[T18 Focused acceptance and handover]
```

“Live adapter implementation” is code work only after Gate A and the relevant Gate B decision; it is not permission to execute turns or change Lume. Local server work uses synthetic fake adapters. If D2 is blocked, T1–T7 remain independently actionable; provisional contract details may be refined before client/server integration.

Plan approval authorizes only the work covered by that approval. Separate existing gates remain: fallback transcript-store approval; agreed live test plan/owner authorization; and production deployment, service restart, routing or policy changes. Checkpoints below record evidence and findings; they do not introduce additional approval gates. Stop for an unmet mandatory gate or material design/scope change.

## Tasks: independent client workstream

### T1 — Verify the local development target

- [x] Verify the initial local environment and record simulator readiness plus unresolved physical-device/signing follow-ups in `md/development.md`. Actual phone deployment settings remain deferred, not verified.
- **Status:** Initial verification complete. Xcode 26.3 / iOS SDK 26.2 / available iOS 26.3.1 iPhone simulator verified. The initial inventory found no connected phone or valid local signing identity; the owner subsequently confirmed successful physical installation/testing, working signing and resolution of the Developer Program agreement issue. Exact phone OS/profile lifecycle details were not independently recorded.
- **Acceptance:** record verified Xcode/SDK and simulator availability; record actual phone/signing details when available and clearly mark anything unresolved. Phone connectivity, signing or provisioning issues must not block simulator-based development; defer final device deployment settings until verified. Do not install SDKs or alter signing identities as incidental discovery.
- **Verify:** read-only local tool/device inventory and owner-assisted device/team selection where needed; no production access.
- **Depends on:** plan approval only.
- **Likely files:** `md/development.md` (small).

### T2 — Define the mockable asynchronous app contract

- **Status:** Complete — `md/api.md` and synthetic `ios/CortanaTests/Fixtures/app-api.json` reviewed against A3/A5/A6/A8/A9. JSON parsed successfully; no runtime functionality added by T2. Build authorized through T3; use `design/Cortana_UI_Mockup.html` for the initial native visual design and stop afterward for owner review. TDD is mandatory for all new behavior; record RED/GREEN evidence and regression checks. The owner now authorizes incremental local build commits through T7; never push to GitHub without an explicit instruction.

- [x] Document conversation, message, execution and safe-error models; authenticated readiness; create/list/rename/archive/restore; message submission/status/history. Specify stable pagination, request identities, uncertain states and no passthrough fields.
- **Acceptance:** authenticated recovery lookup by the original request identity requires no lost message body and distinguishes known execution from unknown/unresolved lookup without authorizing replay; synthetic examples cover complete and uncertain responses; exact initial input/page/rate/concurrency/time bounds are documented for local contract work, with any OpenClaw-dependent limits labeled provisional. No real session/gateway specifics are needed for mocks.
- **Verify:** review request/state examples against the spec's A3/A5/A6/A8/A9; cover duplicate identity with same/different payload and archive during execution. Use one contract document and a compact fixture set, not generated shared packages.
- **Depends on:** T1 for local conventions; no D1 dependency.
- **Likely files:** `md/api.md`, `ios/CortanaTests/Fixtures/app-api.json` (small).

**Checkpoint C1:** verified local target and reviewable contract; no assumed live transport. Record a provisional integration-dependent detail rather than blocking mock UI work.

### T3 — Run a minimal native shell with mock conversations

- **Status:** Complete — native preview built/launched on the verified iPhone simulator; 10 unit + 2 UI tests pass, no skips. Debug test build and Release build verified. Owner visual-design review approved. Physical-iPhone installation/testing and working signing are owner-confirmed; the Developer Program agreement issue is resolved. T4 is starting.
- **Increment record:** T3a project/test scaffolding; T3b RED/GREEN in-memory list/create/select model; T3c RED/GREEN native presentation; T3d visual contrast correction and restored-source regression/build. Source organized into small view/model files; generated configuration, tests and screenshot artifacts made this larger than the original estimated file list without expanding functionality.
- **Evidence:** [T3 review](t3-review.md), [actual commands](development.md), and `design/screenshots/`. Unit RED: 8/10 cases failed; model GREEN: 10/10. UI RED: 2/2 failed; final regression: 12/12 pass. Focused mutation: both existing selection tests caught inverted equality; correct source restored.
- [x] Create the smallest native project and injected transport; show synthetic active conversations and create/open a new one in memory.
- **Acceptance:** app builds and launches on the simulator; attempt owner-iPhone installation when verified signing/provisioning permits, recording any device-only blocker without blocking simulator development. Default titles and opaque identifiers need no agent call. No credentials or production connection are required.
- **Verify:** simulator build/launch and a focused mock create/open check; record any successful physical-device install separately. After the initial native shell works, present it for an owner visual-design review before expanding its visual design; this review does not block independent discovery or server work. Record exact executable build/test commands and verified simulator destination in `md/development.md` once the project exists.
- **Depends on:** T1–T2.
- **Likely files:** `ios/Cortana.xcodeproj/project.pbxproj`, `ios/Cortana/CortanaApp.swift`, `ios/Cortana/AppTransport.swift`, `ios/Cortana/ConversationList.swift`, `md/development.md` (medium).

### T4 — Complete a mock asynchronous chat turn

- **Status:** Complete — mock chat/composer and bounded foreground polling work; atomic protected request metadata supports lost-ack recovery without content persistence. Test-first evidence: 9/9 initial chat tests RED; UI composer RED; conflict regression RED before its safety fix. Final: 23/23 tests pass, no skips; simulator Debug build verified by the test run. See `md/c3-review.md`.

- [x] Add composer, message display and execution state with completed responses and active-app status polling through the transport abstraction.
- **Acceptance:** pending/running/completed/failed/uncertain states are visible; a request marker is durable before dispatch if needed. Closing/disconnecting before acknowledgement recovers using the original identity without resubmitting or persisting message content. Unknown lookup stays unresolved. No streaming, persistent draft queue or transcript cache.
- **Verify:** focused state/transport tests for a successful turn, lost acknowledgement with app termination, delayed original acceptance, reconnect and uncertain outcome; manually inspect loading/error/empty states. Mock state is test data, not production storage.
- **Depends on:** T3.
- **Likely files:** `ios/Cortana/ChatView.swift`, `ios/Cortana/ChatState.swift`, `ios/Cortana/AppTransport.swift`, `ios/CortanaTests/ChatStateTests.swift`, `ios/Cortana/RequestRecoveryStore.swift` (medium).

### T5 — Browse and organize mock history

- **Status:** Complete — snapshot paging, rename, archive/read/restore and archived-send protection are implemented against the in-memory server. All 8 new model tests and the archive UI test were RED before implementation; final full regression is 32/32 passing with no skips. See `md/c3-review.md`.

- [x] Add paged history, rename, archive, Archived Conversations and restore through the mock contract.
- **Acceptance:** two conversations remain distinct; archived history stays readable, sending requires restore, and an accepted completion after archive remains available. Archive never calls an OpenClaw mutation.
- **Verify:** compact fixture exercising two pages, rename, archive/restore and interleaved conversations; focus state tests on ordering/identity, not duplicating every SwiftUI rendering detail.
- **Depends on:** T4.
- **Likely files:** `ios/Cortana/ConversationList.swift`, `ios/Cortana/ChatState.swift`, `ios/Cortana/ArchivedConversations.swift`, `ios/Cortana/AppTransport.swift`, `ios/CortanaTests/ConversationTests.swift` (medium).

**Checkpoint C2:** mock conversation lifecycle and durable-status UX work on the local target. Builds and focused tests pass. Discovery delays do not block T6–T7.

### T6 — Render safe Markdown

- **Status:** Complete — native Foundation parsing + SwiftUI text/table/code rendering, inert HTML/images, and explicit HTTPS hostname confirmation. New safety tests and link UI test were RED first; the final full regression is 40/40 passing with no skips. No WebView, remote image loader or third-party package.

- [x] Add required Markdown formatting, including tables and code, and a confirmed system-browser HTTPS link path showing the parsed hostname.
- **Acceptance:** no remote images, HTML execution, automatic resource loading, unsupported schemes or credential forwarding; link labels cannot disguise the confirmed destination. Select a minimal rendering approach after checking native support; justify any required dependency rather than adding a web framework by default.
- **Verify:** one focused malicious/ordinary Markdown fixture plus link-policy tests and manual formatting checks (A10); observe no automatic external requests.
- **Depends on:** T4; can follow T5 in one working sequence.
- **Likely files:** `ios/Cortana/MarkdownView.swift`, `ios/Cortana/ExternalLinkPolicy.swift`, `ios/Cortana/ChatView.swift`, `ios/CortanaTests/MarkdownSafetyTests.swift` (medium).

### T7 — Add manual credentials and native privacy behavior

- **Status:** Complete — device-only unlocked Keychain, manual credential controls, privacy/access clearing with late-response guards, opaque native lifecycle cover and ordinary-path Good Morning preview. All 11 new unit cases and both new UI flows were RED before implementation. Final signed simulator regression: 53/53 pass, no skips; final Release build succeeds. See `md/c3-review.md` for fixes, evidence and review artifacts.

- [x] Add manual credential settings backed by device-only, unlocked Keychain access; clear private display state on credential removal/authentication failure; obscure app-switcher content.
- **Acceptance:** no custom lock, plaintext credential preferences, persistent HTTP transcript cache, or transcript logging; use native labels/text scaling and light/dark appearance. Add the Good Morning control through the ordinary mock message path, clearly marked until its live request is verified.
- **Verify:** focused Keychain/error-state tests and manual snapshot, appearance, large-text and settings checks. No formal VoiceOver audit. Inspect app-managed storage/log settings rather than building an instrumentation platform.
- **Depends on:** T5–T6.
- **Likely files:** `ios/Cortana/CredentialStore.swift`, `ios/Cortana/SettingsView.swift`, `ios/Cortana/CortanaApp.swift`, `ios/Cortana/ChatView.swift`, `ios/CortanaTests/CredentialTests.swift` (medium).

**Checkpoint C3 — accepted by the owner:** T4–T7 are complete. The owner reports completing the physical-iPhone walkthrough and explicitly approves C3. This is owner-reported device evidence, separate from the agent-run signed simulator suite: 46 unit + 7 UI tests pass (53 total), no skips, and signed Release build succeeds. No exact device test count or additional OS/model details were supplied. See [C3 review](c3-review.md) and [development evidence](development.md). Acceptance covers the mock client checkpoint; it does not establish live integration readiness. **Do not begin T8.**

## Tasks: discovery and local server workstream

### D1 — Inspect installed interfaces without changing production

- [ ] Perform specification Gate A using installed docs/help and narrowly scoped read-only inspection; identify applicable prior accepted infrastructure/plugin evidence.
- **Acceptance:** document actual Cortana/session binding, policy provenance, completed-response/history/recovery capabilities and limits, service authority and relevant route constraints. No turns, sessions, synthetic writes, restarts or configuration changes. Mark unproven properties explicitly.
- **Verify:** sanitized capability/evidence table with source/version and unresolved properties. Do not export tokens, config secrets or private transcripts; if safe read-only access is unavailable, report the blocker while client work continues.
- **Status:** Started alongside T1; installed-interface inspection remains outstanding after service-account sudo required a password. The owner will execute the [read-only discovery packet](d1-discovery-commands.md) manually on Lume and return sanitized results. No packet commands have been executed by the agent. Gate A remains unpassed; see [discovery evidence](openclaw-discovery.md).
- **Depends on:** plan approval only; independent of T1–T7.
- **Likely files:** `md/openclaw-discovery.md` (small).

### D2 — Resolve the integration and persistence design

- [ ] Select supported transport/runtime and least practical service identity; finalize owner/session mapping, durable execution state, numeric contract limits, and the history source. Review existing backup coverage for this state.
- **Acceptance:** Gate A findings support the proposed boundary, or live work stops. Gate B either confirms complete durable supported history or produces a separate protected-transcript design for owner approval before that store is implemented. Identify backup gaps and necessary changes only; do not build another backup system.
- **Verify:** compare chosen design with A1/A4/A5/A8/A13; document which claims need controlled tests and which existing evidence applies. If history is unresolved, keep subsequent transcript/live tasks conditional rather than silently weakening durability.
- **Depends on:** D1 and T2.
- **Likely files:** `md/integration-design.md`, `md/api.md`, `md/recovery.md` (medium).

**Checkpoint D:** read-only findings and design are recorded; security gates and any transcript-design approval are explicit. No production modification or live execution has occurred.

### T8 — Run an authenticated local API with a fake adapter

- [ ] Establish the independent server runtime/build/test commands, minimal loopback server and authenticated readiness. Implement manual credential validation/revocation against the fixed owner, with safe errors/logging and bounded requests.
- **Acceptance:** synthetic credential rotation preserves owner identity; unauthorized/revoked requests fail; app token and gateway/alarm credentials remain separate. No production secrets or live OpenClaw calls are needed.
- **Verify:** focused authentication/schema/limit tests; capture exact executable local-run/test/check commands in `md/development.md`. Review least-authority state/secret paths.
- **Depends on:** D2 for runtime and finalized local contract; no live adapter.
- **Likely files:** `server/<build-manifest>`, `server/src/app.<ext>`, `server/src/auth.<ext>`, `server/tests/auth_test.<ext>`, `md/development.md` (medium; substitute chosen runtime paths after D2).

### T9 — Persist conversation lifecycle metadata

- [ ] Implement fixed-owner conversation creation, active/archived pagination, rename, archive and restore against protected app metadata, using synthetic session bindings locally.
- **Acceptance:** metadata survives service restart; IDs remain owner/app scoped; archive affects metadata only; Shared Knowledge, alarm state and OpenClaw internal stores are not edited.
- **Verify:** lifecycle, pagination and manipulated-ID tests using two synthetic conversations and restart/reopen of local state. Check transaction failure behavior on relevant boundaries.
- **Depends on:** T8.
- **Likely files:** `server/src/store.<ext>`, `server/src/conversations.<ext>`, `server/tests/conversations_test.<ext>`, `server/tests/store_test.<ext>` (medium).

### T10 — Track asynchronous executions durably with a fake agent

- [ ] Persist request identities, acceptance and execution status; reject same-conversation overlap; recover pending/completed/uncertain state through authenticated API operations.
- **Acceptance:** authenticated lookup by original request identity works before the client knows a server execution ID; an unknown lookup cannot authorize replay. Same identity/same payload never repeats execution; changed payload conflicts; restart around dispatch leaves a recoverable or explicit uncertain result, not an automatic retry. No speculative claims of exactly-once tool effects.
- **Verify:** focused duplicate/concurrency tests and fault injection at acceptance, dispatch and completion persistence; ensure logs exclude payload contents. Fake-agent call counts verify duplicate suppression.
- **Depends on:** T9.
- **Likely files:** `server/src/executions.<ext>`, `server/src/store.<ext>`, `server/src/app.<ext>`, `server/tests/executions_test.<ext>`, `server/tests/recovery_test.<ext>` (medium).

**Checkpoint S1:** local authenticated metadata/execution API survives focused restart tests with synthetic data; exact runtime commands are recorded. No production adapter yet.

### T11 — Implement the approved visible-history path locally

- [ ] Add the history abstraction and stable message pagination. Use a fake supported-history provider locally; implement a separate transcript store only if Gate B approved that design.
- **Acceptance:** original user/visible assistant messages remain complete and ordered; internal/tool/system content is excluded. Persistence relationships support archive, restart and backup recovery without writing personal knowledge.
- **Verify:** compact fixture spanning pages, simulated compaction and restarted providers; if an approved transcript store is needed, test its capture/recovery boundaries. Split that conditional store work into focused subtasks before execution if it exceeds five files.
- **Depends on:** T10, D2 and any required transcript-store approval.
- **Likely files:** `server/src/history.<ext>`, `server/src/executions.<ext>`, `server/tests/history_test.<ext>`, `server/tests/fixtures/history.json` (medium; conditional store paths follow its approved design).

## Tasks: converge on the live integration

### T12 — Implement the constrained Cortana binding

- [ ] Implement the verified OpenClaw adapter's session creation/binding, initialization and supported history retrieval; keep it behind the same narrow interface as the fake.
- **Acceptance:** server-selected Cortana identity and app-session namespace cannot be overridden by input; Discord/other-agent IDs fail; existing initialization and policy are preserved. No generic RPC/tool route is exposed.
- **Verify:** adapter tests using synthetic recorded protocol shapes, not private transcripts. Actual production calls wait for T15 authorization. Interface facts come from D1, not unrelated release documentation.
- **Depends on:** D2, T11, passed Gate A and applicable Gate B decision/approval.
- **Likely files:** `server/src/openclaw_adapter.<ext>`, `server/src/history.<ext>`, `server/tests/adapter_scope_test.<ext>`, `server/tests/adapter_history_test.<ext>` (medium).

### T13 — Connect completed execution and recovery semantics

- [ ] Connect durable execution tracking to supported dispatch/status/history mechanisms, explicitly retaining uncertainty where dispatch outcome cannot be reconciled.
- **Acceptance:** accepted work is not tied to an iPhone connection; completed replies exclude internal output; restarts reconcile supported execution identities without repeating writes. Good Morning uses the verified conversational request, not the alarm endpoint.
- **Verify:** adapter boundary fault tests and synthetic initialization/completion/error shapes; identify the minimal remaining live checks. No live tool effects are triggered as part of local verification.
- **Depends on:** T12.
- **Likely files:** `server/src/openclaw_adapter.<ext>`, `server/src/executions.<ext>`, `server/tests/adapter_execution_test.<ext>`, `md/integration-design.md` (medium).

### T14 — Connect the native app to the local API

- [ ] Implement URLSession transport with authenticated calls, trusted TLS, bounded decoding, no disk transcript cache, and active-app status recovery, including pre-acknowledgement request markers and body-free identity lookup. Keep mock mode available for tests.
- **Acceptance:** synthetic local end-to-end conversation/archive/recovery and credential replacement match the contract; no automatic uncertain resubmission, credential-bearing errors, or persisted transcripts. Do not add a TLS bypass to make local testing convenient; use transport-level tests or a properly trusted development endpoint.
- **Verify:** focused URLSession tests and one local synthetic client/API walkthrough covering two conversations and a lost connection; verify Good Morning follows ordinary execution handling.
- **Depends on:** T7 and T11; independent of T12–T13 for local fake-server checks.
- **Likely files:** `ios/Cortana/URLSessionTransport.swift`, `ios/Cortana/AppTransport.swift`, `ios/Cortana/ChatState.swift`, `ios/CortanaTests/TransportTests.swift`, `md/development.md` (medium).

**Checkpoint I:** local app/API integration works; adapter code has passed narrow automated boundary tests. Gate A/B evidence is recorded. No new production service or routing has been installed.

### T15 — Verify the live adapter under an agreed test plan

- [ ] Present the minimal live test actions, synthetic records, expected effects and cleanup for owner authorization; then verify app-specific session isolation, initialization, history and recovery through the selected interface without publicly deploying the service.
- **Acceptance:** new app boundary is proven with representative read and authorized calendar/knowledge write interactions; retain full visible history and no duplicate effects. Reuse accepted plugin evidence for unchanged rules rather than rerunning complete plugin suites. Unproven critical properties block exposure.
- **Verify:** approved synthetic test results and scoped negative tests; execute representative writes only when authorized and verify cleanup/readback. Compaction or restart testing on production requires explicit inclusion; use isolated tests/prior evidence where valid, and identify remaining gaps honestly.
- **Depends on:** T13–T14 and owner approval of live actions. No public/private routing deployment is implied.
- **Likely files:** `md/live-test-plan.md`, `md/acceptance.md`, plus up to three directly affected adapter/test files if findings require fixes (medium).

### T16 — Prepare the deployment and recovery packet

- [ ] Prepare a separately managed service definition, protected state/secret paths, staging/rollback instructions, surgical Serve route change and manual credential procedure. Include new state in existing backup coverage and rehearse synthetic restore in isolation.
- **Acceptance:** preserve root/alarm routing and all current restrictions; document necessary service-account authority and actual backup gaps. Packet shows exact proposed production actions and how to reverse only this integration. No production configuration is applied yet.
- **Verify:** local service/config validation where possible, review installed Serve behavior from D1/D2, and isolated restore of history/archive/owner/execution relationships using the applicable existing mechanism. Reuse existing restore evidence only where it actually covers the new state.
- **Depends on:** T15 and the persistence decisions from D2/T11.
- **Likely files:** `server/deploy/cortana-app.service`, `md/deployment.md`, `md/recovery.md`, `md/acceptance.md` (medium).

**Checkpoint P:** present the concrete deployment/rollback packet and scoped regression checks. Wait for owner approval before production installation, routing changes, service actions or further live effects.

### T17 — Deploy the private app service as approved

- [ ] Apply only the approved service/state/credential/Serve changes, leaving the existing alarm service and agent policies untouched.
- **Acceptance:** new service is loopback-only behind authenticated private HTTPS; unsupported routes and unwanted access fail. Existing root/alarm path behavior remains unchanged under a non-delivering approved regression check.
- **Verify:** new-service readiness/authentication/isolation, approved route-diff checks, and service recovery checks. Reuse accepted tailnet/network/plugin evidence where unchanged; no broad security audit, forced briefing or unrelated job run.
- **Depends on:** T16 and explicit deployment approval.
- **Likely files:** `md/deployment.md`, `md/acceptance.md`; production files only as enumerated in the approved packet (small repository change).

### T18 — Complete proportionate device acceptance and handover

- [ ] Verify the actual iPhone over Wi-Fi/cellular, credential lifecycle, archive/restore and reconnect recovery against the deployed app service. Record outstanding limitations and manual operating/recovery steps.
- **Acceptance:** A1–A14 each have a concise applicable result or justified reused evidence; no critical new-boundary gap is hidden by mocks. New-service reboot behavior is demonstrated under the agreed plan or covered by applicable accepted evidence; no unrelated infrastructure retesting. No streaming or formal VoiceOver gate.
- **Verify:** one focused owner walkthrough plus relevant automated test totals, local build/install evidence, synthetic backup/restore evidence and targeted regression results. Do not repeat tests that already passed unless changed behavior or a failure warrants it.
- **Depends on:** T17 and authorization for any remaining live/reboot/device actions.
- **Likely files:** `md/acceptance.md`, `md/development.md`, `md/deployment.md`, `md/recovery.md` (medium).

**Checkpoint complete:** present acceptance results, actual installation/provisioning lifecycle, manual credential/recovery procedures and known limitations. The owner decides whether V1 is accepted; deferred roadmap work does not start automatically.

## Evidence and test scope

| Evidence | New work to demonstrate | Reuse where applicable |
|---|---|---|
| App (A2/A3/A7/A9–A11) | Actual target install, mock/local/live core flows, Keychain/privacy, safe Markdown, recovery UX | Native platform behavior; no custom accessibility certification |
| Boundary (A1/A5/A6/A8/A12) | Auth/owner/session scope, durable identity, uncertainty/no replay, affected authorization path | Existing calendar/knowledge rules and accepted plugin tests |
| History/recovery (A4/A13) | Complete visible history through chosen source, new state coverage and synthetic restore | Existing backup tooling and applicable recovery evidence |
| Deployment (A14) | New service/routing/recovery and affected root/alarm behavior | Existing tailnet isolation, gateway/alarm schedules and unchanged infrastructure acceptance |

A small evidence table in `md/acceptance.md` records result, source/version and relevance for each acceptance ID. No enterprise test program, coverage quota, performance SLA or extra infrastructure is introduced. Prior evidence is useful only while the relevant component/configuration assumptions remain valid. Local mocks never substitute for proving new live session or authority boundaries.

## Risks and decision points

| Risk | Response within approved scope |
|---|---|
| Supported interface cannot enforce Cortana/session scope | Stop live integration; present limitation and safe alternative. Continue mock work. |
| Compaction loses complete original messages | Gate B: request explicit protected transcript-store design approval; no silent cache workaround. |
| Crash leaves write outcome unknown | Durable request identity/status, reconcile if supported, otherwise uncertain/manual review; no automatic replay. |
| Device/SDK/signing mismatch | Discover actual local values in T1 and record installation lifecycle; do not add legacy-device support. |
| Markdown native support is incomplete | Assess the smallest safe renderer/dependency for required formatting; never enable active web content to fill the gap. |
| Serve route handling affects alarm path | Verify installed behavior, stage a surgical change and rollback, then test the affected route without delivery. |
| Backup omits new state | Extend existing coverage only where needed and verify synthetic restoration; no replacement backup platform. |
| Runtime or gateway assumptions change the contract | Update affected design/contracts and local fixtures; request review for material architecture/scope changes. |

Initial local and remote access checks are recorded in `md/development.md` and `md/openclaw-discovery.md`. Installed OpenClaw interfaces remain uninspected. Runtime/transport, numerical limits, physical-device/signing values, history guarantees and deployment commands remain explicit discovery outputs, not established facts. Exact executable commands must be recorded as each real project/runtime is established, before its verification is claimed; placeholders above are not runnable instructions.

Current action: record owner acceptance of C3, commit and push the completed checkpoint as explicitly requested, and prepare D1 commands for manual owner execution. Await sanitized discovery results. Do not begin T8, backend implementation, live integration or production actions. Gate A/Gate B remain in force. The checkpoint push authorization does not authorize deployment or further implementation.
