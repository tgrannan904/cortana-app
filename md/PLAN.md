# Implementation Plan: Cortana iPhone App — V1

Status: **D2.1 architecture and best-effort disconnected original-response recovery are owner-approved — 2026-12-21.** T3.1 remains owner-approved. Complete normal connected visible output, existing-API-database status/dedup persistence, explicit tracked uncertainty/no automatic resubmission, side-effect-safe wording and supported backend `agent` expected-session protection are mandatory. Some interrupted executions may remain inconclusive. D2.1 architectural approval does not pass runtime tests: Gate 1 stays formally closed with accepted limitations, history Gate 2/B stays retired (not passed), and Gate 3/T12 runtime verification remains outstanding. The owner authorized T5.1a and T5.1b sequentially with one review after both. T5.1a and T5.1b are now owner-approved. T11.1/T11.2 are owner-approved. T9.1 and T10.1 are owner-approved. T4.1 and T4.2 are now implemented sequentially and locally verified (100 signed simulator tests after recovery UI simplification; Release passed), awaiting their single owner visual/physical-device review; do not begin T12.1. No production contact or Git publication is authorized. Do not perform additional discovery unless a concrete implementation blocker arises.

Source of truth: [approved SPEC.md](SPEC.md). The owner has approved its revised lifecycle: same native session after relaunch with an empty display; only explicit New Chat intentionally starts fresh; confirmed New Chat may proceed while prior work remains tracked and automatically reconciled; only unacknowledged uncertainty requires a contextual warning. This plan supersedes conflicting history-centric task descriptions and dependencies. Previous evidence remains historical and is not relabeled as new acceptance.

## Objective and implementation boundaries

Deliver a lightweight, private, secure, single-user native iPhone interface to existing Cortana. Reuse SwiftUI/URLSession, existing native rendering and privacy controls, the Node ES-module/built-in HTTP/SQLite API, the verified SDK/device identity, and existing Lume/Tailscale deployment infrastructure. Do not add a transcript store, new plugin/patch, framework, queue service, infrastructure or unnecessary dependency.

Keep one active opaque conversation ID and only the non-content state needed for ownership, session binding, request identity, execution safety and recovery. Persist verified status and duplicate-prevention facts in the existing API database, separately from best-effort original response availability after disconnection. Normal connected replies remain complete; truncated snapshots never substitute for full replies. Verified turn completion does not confirm a particular external effect; missing evidence remains uncertain and tracked without automatic replay, including permanently inconclusive cases accepted by the owner. Messages/drafts/warning bodies remain in memory; only scoped per-operation warning acknowledgement persists with existing non-content safety metadata. Old native sessions remain untouched; native storage, retention, compaction, memory and maintenance are OpenClaw's responsibility. **The global maxDiskBytes=false proposal is withdrawn; no native retention change is planned.**

The API remains the primary application boundary: fixed owner/Cortana, server-owned native targets, explicit upstream RPC allowlist and server-built parameters. Continue using exactly operator.write with the dedicated independently revocable device credential, server-only protected keys, a restricted production service account, redacted diagnostics and no shared-credential fallback. Accepted credential blast radius remains; removing history APIs does not narrow a stolen native credential's authority.

Normal implementation and tests are offline/local until separately approved live actions. A native adapter module may be implemented against verified contracts and injected fakes; that is not permission to connect it to Lume. No staging, commit or push is authorized.

## Preserved completed work and evidence

Completed IDs stay completed in their recorded scope. Follow-up IDs below represent changes required by the new specification; they do not erase prior acceptance.

| ID | Recorded completion / reusable value | Scope adjustment |
|---|---|---|
| T1 | Local Xcode/SDK/simulator verification; owner-confirmed working signing and physical installation | Recheck only changed target/signing facts before installation; no repeated setup |
| T2 | Mock contract, typed models, synthetic fixtures, safe errors and stable request identities | D2.1 revision is architecturally approved; retire obsolete history/catalog shapes in the scheduled cleanup tasks |
| T3 | Native shell and owner-approved initial visual design | T3.1 simplifies layout; preserve theme, accessibility and supplied Home Screen icon |
| T4 | Async chat, foreground status polling and protected non-content request markers | T4.1/T4.2 adapt resume and outstanding-operation handling |
| T5 | Mock history/list/rename/archive/restore, historically accepted | Functionality removed from V1; retire it in T5.1, retaining applicable isolation tests |
| T6 | Native safe Markdown/tables/code and confirmed HTTPS opening | Reuse unchanged; no WebView/media/network renderer |
| T7 | Device-only unlocked Keychain, enrollment/settings, privacy cover, late-response protection and Good Morning control | Preserve; new lifecycle must not regress these controls |
| T8 | Authenticated loopback mock API, protected credentials, validation/redacted errors | Reuse rather than rebuild authentication/server foundation |
| T9 | Protected non-content SQLite, owner/session associations, idempotent creation and transactions | T9.1 retains safety state and replaces catalog lifecycle |
| T10 | Durable execution state/deduplication, conflict/concurrency checks and restart uncertainty | Reuse safety behavior; decouple from active-chat selection/history capture |
| T11 | Mock visible-history/capture implementation and tests | History pipeline is obsolete; preserve visible-only/error/identity lessons in current-turn replacements |
| D1 / D2 | Installed source/docs, Option B design and Gate 1 outcomes | D2.1 architecture is approved; reuse facts and retain runtime verification in T12–T15, without repeated discovery |

Relevant evidence: [C3 review](c3-review.md), [S1 review](s1-review.md), [T11 review](t11-review.md), [development commands](development.md), [Gate 1 decision](gate-1-closure-review.md) and [discovery](openclaw-discovery.md). Historical native simulator regression: 46 unit + 7 UI tests passed; local backend: 63/63 at T11; disposable Gate 1 requester: 121/121 at its last functional change. The supplied icon's simulator build also passed. Counts are evidence snapshots, not targets for the revised suite or new native passes. Local fake-provider compaction/restore tests do not establish native durability and are no longer a history acceptance dependency.

C3/S1 remain accepted checkpoints. The changed shell/lifecycle still needs focused owner review; do not repeat unchanged signing, full plugin suites or completed discovery merely because the plan changed.

## Verification ledger and review workflow

| Existing gate | Current treatment / remaining evidence |
|---|---|
| Gate 1 | **CLOSED, preserved.** Device-only authentication, effective write probes, pairing/approval denials and empty Cortana canonical binding verified. Step 6 ambiguous/not passed; step 7 unexecuted; both retired native closure conditions. Step 8 unexecuted with owner-accepted gap. Diagnostic limitation, non-exhaustive authority evidence, untested destructive revocation and retained synthetic session remain documented. No new enrollment, scope upgrade, inventory repetition or cleanup is scheduled. |
| Historical Gate 2 / Gate B | **RETIRED — removed by owner scope decision, not passed.** No indefinite history retention, historical reconstruction/pagination, fallback transcript store, native transcript backup or global maintenance-change prerequisite. Preserve old findings and unexecuted statuses. |
| Remaining Gate A interface/response evidence | D2.1 architecture is approved from installed-source evidence. T12/T15 still verify complete connected visible output/hidden exclusion, guarded active-session continuation and New Chat. Original response recovery after disconnection is best effort. No additional discovery unless a concrete implementation blocker arises; no historical-reader investigation. |
| Gate 3 | **Open, runtime verification unstarted.** Verify durable API acceptance/observed status/dedup, one dispatch, status-versus-reply availability, verified-completion/unavailable versus uncertain state separation, acknowledged contextual warnings and no replay. Include New Chat while outstanding, no cross-chat replies and no repeat of acknowledged warnings. Inconclusive interrupted executions may remain tracked and uncertain. No exactly-once tool-effect or universal terminal-resolution guarantee, forced restart/compaction or exhaustive fault matrix. |
| T12 mandatory security acceptance | Actual API/adapter tests prove zero upstream dispatches for manipulated owner/agent/native-session/method/policy fields; retain request/operation ownership, Discord/unrelated-session isolation, fixed targets, RPC allowlists, restricted OS account, protected credentials and no fallback. Gate 1 does not replace this evidence. |

There are **no additional verification gates**. Checkpoints below reuse the existing design, local-integration, deployment and acceptance reviews; they organize work and do not add independent qualification programs.

For each separately authorized implementation task: write a focused failing test (RED), implement the smallest change (GREEN), refactor and run affected regression/build checks. Record commands, counts and limitations. Retire tests only when their sole assertion is removed product scope, with the reason recorded; preserve or migrate security/recovery assertions first. Do not remove a failure merely to obtain a green run.

**Complete one leaf task and stop for owner review. Do not start the next task or batch tasks without explicit owner authorization.** Plan approval and task completion do not authorize live calls or production actions. Each task is intended for roughly 1–5 directly affected source/test files; if it expands beyond a focused session, propose a smaller suffix task before starting. Documentation/evidence updates accompany the task but do not justify unrelated refactors. No automatic commit/push.

## Dependency map and execution order

```mermaid
flowchart TD
    D[D2.1 Current contract] --> U[T3.1 Shell]
    U --> H[T5.1 Remove iOS history]
    D --> F[T11.1 Fake current reply]
    F --> B[T11.2 Remove backend history]
    B --> S[T9.1 Active binding]
    S --> E[T10.1 Independent operation status]
    H --> R[T4.1 Resume opaque binding]
    S --> R
    R --> N[T4.2 New Chat and notices]
    E --> N
    D --> A[T12.1 Device adapter boundary]
    S --> L[T12.2 Native lifecycle]
    A --> L
    L --> V[T12.3 Visible current response]
    V --> X[T13.1 Native execution]
    E --> X
    X --> Q[T13.2 Interrupted recovery]
    Q --> T[T14 URLSession integration]
    N --> T
    T --> I[T15.1 Local end-to-end]
    I --> J[T15.2 Approved live lifecycle/recovery]
    J --> K[T15.3 Existing capabilities]
    K --> P[T16.1 Deployment packet]
    P --> W[T16.2 Non-content recovery]
    W --> Z[T17 Approved deployment]
    Z --> Y[T18 Physical iPhone acceptance]
```

The ordered tasks below remain the default sequence; T3.1 was explicitly authorized before D2.1 and both are now architecturally accepted in their recorded scopes. T5.1 is owner-approved; T11.1/T11.2 are owner-approved; T9.1 and T10.1 are owner-approved. T4.1/T4.2 are implemented and verified locally; next is their single owner review and physical-iPhone testing before T12.1. Independent branches or batching require explicit approval; there is no assumed parallel agent work. No further discovery unless a concrete implementation blocker arises. If one does arise, identify the exact missing property and propose the smallest scoped resolution within the existing tasks/approval boundaries; do not reopen history or add speculative infrastructure.

## Remaining task list

### D2.1 — Revise the current-chat and operation contract

- [x] **Purpose:** define the minimum API/native integration architecture. **Architecturally owner-approved, 2026-12-21**, including best-effort original response recovery after disconnection and the documented possibility of inconclusive interrupted executions.
- **Approved direction:** [five-endpoint API](api.md), [recovery semantics](recovery.md) and [installed-source findings](d2-1-source-followup.md). Resume the same opaque active binding; explicit idempotent New Chat; server-owned native identity; request-bound status independent of the active chat and response text. Use supported backend `agent` expected-session constraints. Persist verified status/dedup metadata in the existing API database. Preserve complete connected output; never substitute a clipped snapshot for a complete reply.
- **Evidence and limits:** reuse Gate 1 and the completed source-only follow-up. Native run identity is pre-recordable; `agent.wait` observations are bounded in-memory, exact-run audit evidence best-effort, and terminal reply snapshots sanitized/capped at 4,096 characters. These limits do not authorize replay, indefinite native retention, transcript storage or historical retrieval. Missing evidence remains uncertain and tracked; verified turn completion does not prove a specific external effect.
- **Remaining verification ownership:** T12.1 actual adapter/security boundary; T12.2 missing/replaced-session guards and canonical binding; T12.3 full connected visible output/hidden exclusion and snapshot rejection; T13.1 durable observed status and one dispatch; T13.2 lost-ack/cache-loss/inconclusive recovery; T4.2/T14 contextual warnings, durable acknowledgement and client routing; T15.1–T15.3 local/native/capability acceptance; T16.2 non-content state recovery. No runtime pass is inferred from architecture approval.
- **Completed scope:** documentation and existing/owner-assisted installed-source evidence only; no application implementation or Gateway RPC. The initial 60-minute assessment and separate 30-minute source follow-up stopped within their limits. Their earlier blocker/approval-pending statements are preserved as historical evidence in the linked reports.
- **Discovery rule:** no more discovery unless an actual implementation blocker requires a narrowly scoped resolution. Continue through approved implementation/test tasks, obtaining separate authorization for any production/runtime action.

**Existing Checkpoint D:** architectural direction is owner-approved. The next review is T5.1's proposed local cleanup scope; approval of D2.1 does not authorize T5.1 implementation or production access.

### T3.1 — Simplify the iOS shell

- [x] **Purpose:** expose one chat, New Chat, Good Morning and settings, matching the owner's approved V1 visual reference using native SwiftUI. **Owner-approved after visual review, 2026-12-21**, including documented temporary limitations.
- **Approved visual reference (2026-12-21):** [design/Cortana-V1.png](../design/Cortana-V1.png) supersedes the earlier HTML reference for T3.1. Match layout, spacing, hierarchy, light/dark colors, artwork placement and overall appearance as closely as practical. Reuse the original diamond artwork in [assets/cortana_main.png](../assets/cortana_main.png) for the compact header and larger empty-state artwork; do not approximate it with a system diamond/gradient or extract artwork from the mockup screenshot. Preserve the supplied Home Screen icon.
- **Acceptance:** no History tab or conversation-selection UI; preserve Markdown, credential/settings access and privacy cover. Use native accessible controls, semantic text sizing, adaptive spacing/safe areas and keyboard avoidance rather than fixed screenshot coordinates. Keep the teal user bubbles, readable assistant cards, header actions, empty-state artwork, Good Morning placement and bottom composer hierarchy consistent with the reference. The settings sheet uses native presentation and existing approved functionality; the mockup does not add new preferences or features. Do not hardcode sample conversation/calendar content, names/times or fake connection/version state. Do not recreate phone frames, status bars, Dynamic Island, home indicators, keyboard keys or other simulated iOS system controls. Use injected synthetic states only for tests/previews; no native connection, historical reload or runtime sample-message seeding.
- **Dependencies:** D2.1 in the default sequence; the owner explicitly authorized the offline T3.1 shell first (2026-12-21), then later approved D2.1 architecturally. Preserve completed T3/T6/T7. Neither approval is native execution or production authorization.
- **Tests/review:** RED UI presence/absence and basic composer/navigation tests; simulator build and screenshot comparison with the approved image for empty/chat, settings, dark appearance and keyboard-open states. Verify Dynamic Type/reflow and accessible action labels; use real iOS controls. Reuse existing rendering/privacy assertions and present the result for owner visual review.
- **Likely files:** `ShellView.swift`, `ChatView.swift`, `PreviewTheme.swift`, artwork asset and focused shell/UI tests; split implementation before starting if needed to keep the change reviewable.
- **Effort:** 0.75–1.25 hours. Stop for owner review.
- **Implementation record:** owner accepts the current shell and temporary limitations. Final local evidence: 65/65 tests, no skips, and successful Release simulator build. See [T3.1 evidence, deviations and iPhone walkthrough](t3-1-review.md). No new physical-test result is inferred from visual approval. Native session continuation and independent outstanding-operation/New Chat behavior remain later tasks. D2.1's subsequent documentation stop does not alter T3.1 acceptance.

### T5.1 — Remove obsolete iOS history behavior

- [x] **Purpose:** remove the iOS conversation library/history dependencies while preserving the approved single-chat UI, current-turn replies and execution safety. **Owner authorized T5.1a and T5.1b sequentially on 2026-12-21; both slices implemented, verified and owner-approved.** Dependencies T3.1 and D2.1 are architecturally satisfied; this does not close native runtime verification.
- **Concrete local dependency:** `ChatState.apply` previously fetched a history page after each status result, and Debug fixtures used that reader. T5.1b replaced this with complete request-bound **local mock** results and direct in-memory fixture injection; no history reader remains. It is not backend T11.1, native adapter work, URLSession integration or a transcript store.
- **Overall acceptance:** (1) no catalog/list/title/rename/archive/restore/search/reopen/history-page/cursor functionality or obsolete fixtures in the completed iOS slice; (2) complete current connected mock replies and original live user text remain in RAM, with stable request/reply identity and no duplicate display, and known completion/unavailable text stays distinct from uncertainty; (3) preserve T3.1 appearance/artwork, Markdown/link safety, credentials/privacy/late-response guards, recovery markers and no replay, without production/backend changes. Ordinary startup has no samples or history fetch; visual-test fixtures remain explicitly injected and excluded from normal/Release startup.
- **Authorized review slices:** the source review shows a coupled cleanup spanning more than the original file estimate. Keep the existing T5.1 identifier as the parent, with the two sequential slices below. The owner explicitly approved both sequentially with one checkpoint after T5.1b. The owner has accepted both; T5.1 is closed. These reuse the existing review workflow and introduce no new verification gate.

#### T5.1a — Retire the unused iOS conversation catalog (owner-approved)

- **Changes:** delete the unused `ConversationList.swift`; remove catalog arrays/selection/paging/rename/archive/reopen methods from `ShellModel` while retaining only the current binding, explicit local create, safe errors and display-invalidation guards. Migrate applicable shell/credential late-response assertions to the surviving create/current-binding path before retiring history-only cases. Leave transport-history/current-reply plumbing for T5.1b so this slice still builds and sends mock replies.
- **Acceptance:** no callable shell catalog flow or old conversation list view; explicit local New Chat/current display still work; delayed work cannot restore private display after access removal. Preserve the accepted T3.1 temporary restriction on New Chat during outstanding work until T4.2. This slice alone does not claim all T5.1 history dependencies are removed.
- **Dependencies/files:** approved T3.1/D2.1; owner authorization of this slice. Expected five files: `ios/Cortana/ConversationList.swift`, `ShellModel.swift`, `ios/CortanaTests/ShellTests.swift`, `ConversationTests.swift`, `CredentialTests.swift`. If additional behavioral/source work is required, present a narrower scope before proceeding.
- **Testing:** inventory/migrate security and execution assertions first. Reuse existing T3.1 RED/GREEN and unchanged UI/security tests for pure removal/refactoring; do not manufacture a failing test for deleted unreachable code. Any changed behavior requires a meaningful failing test before its change. Verify explicit empty create, unavailable target, access invalidation and late-create guards; run affected unit tests, applicable UI regression and a simulator build. Record why history-only tests are retired.
- **Effort/checkpoint:** 0.5–1 active hour, AI-assisted development including affected verification. Proceed to the authorized T5.1b after applicable regressions pass; one owner review after both.

#### T5.1b — Remove history transport and fixture dependencies (owner-approved)

- **Changes:** supply current-operation mock results through the existing submission/known-request seam; preserve original submitted text in current display RAM. Remove `messages(...)` history reads, `refreshMessages`, historical resume/pagination/cursors, catalog/update transport members, unused page/archive/title DTO state and hardcoded historical seeds. Move the six-state Debug fixture entry to direct in-memory display injection. Update directly affected protocol test doubles and static fixtures; preserve required owner/target/recovery/security assertions.
- **Acceptance/testing:** RED completion/recovery with zero history reads, multiple complete visible reply parts including text over 4,096 characters, matching request/target IDs, repeated status without duplicated rows, known completed/unavailable response versus retained uncertainty, and no extra submit when evidence is missing. Preserve marker-write-before-send, lost-ack/conflict/unauthorized/late-response protections and Good Morning's ordinary mock request. Keep the approved six-state visual layout, accessibility, Markdown/link and Keychain/privacy regressions. Remove tests only for retired product behavior; no coverage-count quota. Full signed iOS regression and Release simulator build pass before final T5.1 review.
- **Dependencies/files:** T5.1a implementation/regression success and the owner’s joint authorization. Implemented area: `AppTransport.swift`, `ChatState.swift`, `ChatTypes.swift`, Debug fixture plumbing in `CortanaApp.swift`/`ShellView.swift`/`ChatView.swift`, and directly affected chat/shell/credential/UI tests/static fixture. The exact changed files and safety-test migration are recorded in the [T5.1 review](t5-1-review.md).
- **Effort/checkpoint:** 1.5–2 active hours was the planning estimate; implementation and local checks are complete, with owner review pending. Stop before any backend/native/lifecycle implementation.

- **Parent exclusions:** no backend route/store changes; no real native agent/session/RPC, configuration, retention or cleanup; no active-ID persistence (T4.1), outstanding-operation New Chat/notice lifecycle (T4.2), native adapter (T12), native execution (T13), URLSession (T14), new dependencies or visual redesign. Existing status-copy semantics may be represented in the mock; do not implement later lifecycle screens or infrastructure.
- **Parent effort:** approximately **2–3 active hours** was the planning estimate; the owner authorized both sequentially with one final review. Verification commands/environment reuse [development.md](development.md) and the signed [T3.1 review](t3-1-review.md); use fresh result bundle paths, no production connection and no Git publication. Verification is complete for these local slices; see the progress record below.

**T5.1 progress — 2026-12-21:** T5.1a migrated retained safety assertions before deletion (43 unit tests passed), then passed 41 unit + 17 UI tests (58 total). T5.1b recorded behavioral RED evidence (3 failures/1 pass), verified three migrated request/target tests on the old transport before retiring history-only tests, then passed 42 unit tests. A focused overlapping-status RED reproduced a late-result race; the minimal original-marker guard fixed it. Final signed simulator regression: **43 unit + 17 UI = 60 passed, zero failures/skips**. Signed Release simulator build/signature verification passed; Debug fixture keys are absent. All six approved UI-state body images match the T3.1 baseline pixel-for-pixel below the system status bar; large-text layout/actions also pass. Net removal: **358 iOS source/test/fixture lines**, including **268 app-source lines**. No source dependencies/build settings/backend/native changes. See [review, file list and RED/GREEN evidence](t5-1-review.md). Owner approved both slices; T5.1 is closed. T11.1/T11.2 are now jointly authorized; stop after both for their review, before T9.1.

### T11.1 — Replace fake transcript capture with current-operation replies (owner-approved)

- [x] **Purpose:** keep the local fake executable while removing execution's dependency on history publication. **Implementation complete and owner-approved.**
- **Acceptance:** normal connected fake completion delivers complete safe current-response text in RAM. Durable verified status/references use the existing database independently of response availability. Explicit recovery fixtures cover completed-but-response-unavailable and genuinely uncertain execution with different messages; neither fabricates text, implies an external effect succeeded or repeats execution. No transcript publication/store is required.
- **Dependencies:** D2.1; reuse T8/T10 and T11 visible-output/error lessons.
- **Tests/review:** RED full connected result, metadata-only known completion after reply loss, pending/uncertain evidence loss and no replay. Preserve hidden-content/security cases before deleting obsolete capture assertions. Check database/log artifacts with synthetic sentinels; status persistence must succeed without transcript content.
- **Likely files:** `server/src/executions.mjs`, `server/src/app.mjs`, execution/capture tests and fake response fixture.
- **Effort:** 1–2 hours. Owner authorizes continuation to T11.2 after regression success; one review after both.

### T11.2 — Remove backend history and catalog surfaces (owner-approved)

- [x] **Purpose:** reduce the API to current chat and operation functions. **Implementation complete and owner-approved.**
- **Acceptance:** remove history/list/rename/archive/restore endpoints, snapshot cursors, fake transcript provider and history fixtures when no longer referenced. Preserve authenticated readiness, idempotent creation, submissions/status and every relevant validation/authentication boundary. No native/session/content deletion or destructive state cleanup.
- **Dependencies:** T11.1 and D2.1.
- **Tests/review:** RED removed-route/unknown-field rejection and absent-provider dependency tests; migrate overlapping security assertions before retiring history-only tests. Run affected backend regression/syntax checks. Do not replace transcript capture with another cache/store.
- **Likely files:** `server/src/app.mjs`, `history.mjs`, `pagination.mjs`, history tests/fixtures; if removing more than five related files is necessary, split the removal before execution.
- **Effort:** 1–1.5 hours. One owner review after T11.1/T11.2; stop before T9.1.

**T11.1/T11.2 progress — 2026-12-21:** both implemented sequentially and subsequently owner-approved. The following preserves evidence from that completed cleanup checkpoint. T11.1 migrated two ownership/rollback assertions before removal, observed 7 behavioral RED failures/2 passes, then passed 24 focused execution/current-result/crash tests and all 60 regressions plus syntax checks. T11.2 migrated closed-route assertions, observed 5 RED failures/1 pass, passed six route checks and 36 migrated safety tests before deleting remaining obsolete files. Final regression/refactor: **49 passed, zero failed/skipped; syntax checks passed**, including complete current responses over loopback HTTP and all three real SIGKILL boundaries. At that checkpoint, exposed routes were GET health, POST fake creation, POST message and GET owner-scoped request; subsequent lifecycle work below adds active validation. No catalog/history/mutation/pagination surfaces remain. Complete visible parts over 4 MiB survive without clipping; verified completion persists independently of body availability, with no content persistence or replay. Net **329 backend lines removed**, runtime source **153 lines smaller**; all iOS files unchanged. Dormant legacy metadata columns remain solely for nondestructive compatibility. At that checkpoint, the full five-route lifecycle, active pointer/New Chat semantics and cross-kind identity protection were delegated to T9.1/T10.1; their synthetic implementation is recorded below, without new infrastructure or gates. [Detailed review, API inventory, migration matrix and actual RED/GREEN evidence](t11-1-2-review.md). Owner subsequently approved both tasks. T9.1/T10.1 are jointly authorized; stop after both for review, before T4.1.

### T9.1 — Implement the single active-session lifecycle with a fake (owner-approved)

- [x] **Purpose:** replace catalog metadata with a protected active binding and safe New Chat transition. **Implementation complete and owner-approved.**
- **Acceptance:** fixed-owner opaque active ID resumes without messages; explicit creation verifies a fresh fake target before switching; duplicate/stale/uncertain creation never creates extra sessions or replaces a newer binding. Old native-target associations needed by operations remain; no automatic reset or replacement on unavailable context.
- **Dependencies:** T11.2 and D2.1; reuse protected SQLite/transactions/idempotent create from T9.
- **Tests/review:** RED first-use/resume, duplicate create, concurrent/late create, transaction failure and unavailable-target cases. Retain old-operation references across transitions. Choose the smallest schema adjustment; do not build a migration framework or touch native SQLite.
- **Likely files:** `server/src/store.mjs`, `app.mjs`, lifecycle/conversation tests and a controlled fake factory.
- **Effort:** 1.5–2 hours. T9.1/T10.1 are jointly authorized; regress after each, one owner review after both.

### T10.1 — Make operation tracking independent of the active chat (owner-approved)

- [x] **Purpose:** preserve safety when New Chat changes the active pointer. **Implementation complete and owner-approved.**
- **Acceptance:** owner/request lookup recovers persisted observed status independently of active chat and reply text. Store verified status and dedup facts in the existing API database. New Chat cannot cancel, retarget, abandon or resubmit prior work; stale new submissions fail while accepted same-identity requests stay deduplicated. Missing evidence stays tracked/uncertain; reply loss alone does not turn verified completion into uncertainty. No history-browsing API.
- **Dependencies:** T9.1 and T11.1; reuse T10 identity/conflict/uncertainty rules.
- **Tests/review:** RED change-active-during-pending/running/uncertain, same-ID conflict, foreign/stale target and late-completion isolation tests with fake call counts. Verify bounded global/per-session concurrency without losing tracking.
- **Likely files:** `server/src/executions.mjs`, `app.mjs`, execution/boundary tests and one existing helper if needed.
- **Effort:** 1.5–2 hours. T9.1/T10.1 are jointly authorized; regress after each, one owner review after both.

**T9.1/T10.1 progress — 2026-12-21:** implemented sequentially and subsequently owner-approved. T9.1 observed eight lifecycle RED failures, then passed those tests and 57 migrated regressions. A metadata-bound RED was fixed; its final regression before T10.1 passed **61 tests**, zero failures/skips, plus syntax. T10.1 observed **6 RED failures/1 pass**, then seven focused GREEN passes. Retained crash tests exposed occupancy/availability precedence; separate observed RED tests pinned queued physical identity and protected completed creation ownership. Hardened focused regression passed 24 tests. Final regression/refactor including concurrent HTTP duplicates, legacy metadata preservation and all **six actual SIGKILL boundaries: 72 passed, zero failed/cancelled/skipped; syntax checks passed**. One active pointer/owner and durable creation operations now reside in the existing database; exact New Chat replays never create again, stale/fresh old-target requests fail, known old operations remain recoverable and uncertain work never auto-replays. All five approved API routes are present in the synthetic mock. Original session records and iOS files are unchanged. Default fake records are RAM-only; retained-provider tests model an independent native service, and fake-record loss honestly returns unavailable. Actual native expected-session/response/policy verification and iOS opaque-ID persistence/status-notice routing remain their existing tasks. See [plain-English behavior, endpoint inventory, metadata, test evidence and limitations](t9-1-t10-1-review.md). Owner subsequently approved both tasks. T4.1/T4.2 are now jointly authorized; stop after both, before T12.1.

**Existing S1 follow-up review:** local API supports the reduced lifecycle and independent operation safety; no native connection. Earlier S1 acceptance is preserved, not reused as proof of these new behaviors.

### T4.1 — Resume an opaque active ID with an empty display (implemented; owner review pending)

- [ ] **Purpose:** preserve context selection across process lifetime without persisting/reloading messages. **Implementation and local verification complete; checkbox awaits owner acceptance.**
- **Acceptance:** persist only the scoped opaque active ID plus existing necessary safety markers/credentials. Relaunch resumes the same binding with an empty display; background/lock does not intentionally clear a live display. Missing/expired binding requires disclosure and explicit New Chat.
- **Dependencies:** T5.1, T9.1 and D2.1; existing T4/T7 safety components.
- **Tests/review:** RED reconstructed-client/empty-display/no-history-request, background/lock, owner/server scope and expired-binding tests. Inspect synthetic app-created storage/caches. Keep known-operation recovery separate from message reload.
- **Likely files:** `ShellModel.swift`, `ChatState.swift`, `RequestRecoveryStore.swift`, chat/shell tests (use existing storage abstraction where practical).
- **Effort:** 1–1.5 hours. Stop for owner review.

### T4.2 — Confirm New Chat and route outstanding outcomes (implemented; owner review pending)

- [ ] **Purpose:** allow a fresh chat without losing an earlier operation. **Implementation and local verification complete; checkbox awaits owner acceptance.**
- **Acceptance:** pending/running/uncertain work prompts a may-still-complete confirmation; declining changes nothing. Switch only after verified creation. Track old work independently. Use one contextual warning when evidence is inconclusive: “I couldn't confirm your request. If you asked me to make a change, please verify it before trying again.” Persist its scoped non-content acknowledgement so the same warning does not return on subsequent launches. Remove persistent banners, counters, manual status controls, expandable notifications and standalone Completed labels. Reconcile automatically, including ambiguous New Chat; verified older outcomes reconcile silently. Completion must not imply an external change succeeded. No old reply enters a new chat or history screen.
- **Dependencies:** T4.1 and T10.1.
- **Tests/review:** RED confirmation/cancel, late completion, relaunch marker recovery, multiple outstanding IDs, durable warning acknowledgement/legacy decoding/write failure/owner scope, automatic reconciliation, no replay and no cross-chat injection. Include missing text with known status and missing evidence with retained tracking; neither triggers resend. No OS push/background infrastructure.
- **Likely files:** `ShellModel.swift`, `ChatState.swift`, `ChatView.swift`/shell notice presentation, chat/UI tests; split presentation from state if necessary to stay focused.
- **Effort:** 1–1.5 hours. Stop for owner review, including the revised lifecycle UI.

**T4.1/T4.2 progress — 2026-12-21:** implemented sequentially using Red → Green → Refactor. T4.1 observed six RED failures plus a startup-race RED, then **68 signed simulator regressions passed** before T4.2 began. T4.2 observed four RED failures/one pass, then 56 unit GREEN passes. Additional observed RED cases protected verified completion from local cleanup errors and recovered old-operation markers during interrupted New Chat. Final refactor regression: **60 unit + 23 UI = 83 passed, zero failed/skipped**; signed Release simulator build/signature verification passed, with test-only launch keys absent. Eight new-state screenshots and physical-iPhone instructions are in the [owner review](t4-1-t4-2-review.md). Opaque active-ID/creation-intent persistence, empty relaunch display, RAM foreground continuity, explicit unavailable/outstanding confirmation and independent old-operation notices are implemented against the local synthetic transport. No native/live continuation or durable remote recovery is inferred. No backend, project signing, credential/privacy, Markdown/link, theme or Settings changes; original artwork is unchanged. **Stop for the single owner visual/physical review after both. T12.1 remains unstarted.**

### T12.1 — Implement the device-only native adapter boundary

- [ ] **Purpose:** reuse the verified SDK/authentication path behind a narrow injectable adapter.
- **Acceptance:** request exactly operator.write; preserve protocol/role/grant validation and only previously approved documented inherited metadata without independent authority. Protect server-only identity/token with owner-only directories/files (0700/0600), validate any replacement before persistence and prohibit shared/alternate credential fallback. Closed method/parameter construction; unauthenticated/manipulated owner/agent/session/method/policy input produces **zero upstream dispatches** at the actual API/adapter seam. No default live mode in tests/CLI.
- **Dependencies:** D2.1 supported contract, T10.1; preserve Gate 1 closure/limitations.
- **Tests/review:** RED strict grant/transport errors and actual seam call-count tests, including Discord/unrelated targets and malicious output-directed routing. Reuse requester validation/evidence without connecting or rotating credentials. Installed methods must not be inferred solely from the older SDK.
- **Likely files:** a focused `server/src/openclaw_adapter.mjs`, adapter tests and existing API validation/factory wiring (roughly 3–5 files).
- **Effort:** 1.5–2 hours. Stop for owner review.

### T12.2 — Bind native creation and active-session continuation

- [ ] **Purpose:** connect the verified lifecycle abstraction to supported native creation/resumption.
- **Acceptance:** canonical key/ID/Cortana validation and one creation outcome per intent, with no fallback or modification of old sessions. Use supported backend `agent` with server-owned `expectedExistingSessionId` and verified lifecycle revision when available. A missing/replaced target must fail closed at native submission without another create. Preserve first-message initialization; no hidden initialization turns, policy overrides or maintenance calls.
- **Dependencies:** T12.1 and T9.1.
- **Tests/review:** RED creation/resolve, stale/ambiguous/unauthorized target cases and a target changed between lookup and guarded submission. Assert fixed key/physical ID/backend guard, no fallback creation and no delete/reset/archive calls. Reuse Gate 1 create evidence and installed guard source; no new live call here.
- **Likely files:** adapter/lifecycle module, lifecycle tests and existing factory integration (3–5 files).
- **Effort:** 1.5–2 hours. Stop for owner review.

### T12.3 — Project complete visible current-turn output

- [ ] **Purpose:** obtain only the supported response belonging to the exact accepted operation.
- **Acceptance:** complete visible normal connected text from the full `agent` result, including all genuine terminal parts in order; stable original-operation association and explicit output failure/oversize handling. Exclude reasoning, prompts, tool payloads, unrelated runs and synthetic success. A capped terminal snapshot is never a complete response. Recovery may omit an unavailable full body and retain verified status; no history reader or content persistence is required.
- **Dependencies:** T12.2 and D2.1's supported response source.
- **Tests/review:** RED connected text longer than 4,096 characters, multiple visible parts, hidden/mixed/incorrect-run/oversized data, capped snapshots and missing recovery text. Assert complete connected delivery, rejection of snapshots as full bodies and safe status-only recovery. Reuse rendering/source evidence. If a concrete safe-output blocker arises, stop for scoped review; no historical research, store, plugin or patch workaround.
- **Likely files:** adapter/current-response projector, adapter output tests and synthetic fixture (3–5 files).
- **Effort:** 1.5–2 hours. Stop for owner review.

### T13.1 — Connect native message execution to durable identity

- [ ] **Purpose:** execute the accepted current request once while recording only safety metadata.
- **Acceptance:** persist acceptance, server-owned native run/target identity, verified execution status and dedup facts in the existing API database. Distinguish verified turn completion from reply availability and external side-effect success. Normal connected reply completeness is still required; disconnected body recovery is best effort. Ambiguous dispatch stays tracked/uncertain without replay; New Chat does not move the operation.
- **Dependencies:** T12.3 and T10.1.
- **Tests/review:** RED acceptance/identity-before-dispatch, receipt/target mismatch, duplicate/conflicting UUID and state-write failures with exact native-call counts. Verify status survives reply loss/reconstruction of the service from its existing database, with no transcript text and no false effect-success claim. No exactly-once effects or new queue.
- **Likely files:** `server/src/executions.mjs`, adapter, execution/adapter tests and one existing fault helper if needed.
- **Effort:** 1.5–2 hours. Stop for owner review.

### T13.2 — Implement essential interrupted-request reconciliation

- [ ] **Purpose:** meet narrowed Gate 3 without reconstructing old chats.
- **Acceptance:** recover persisted observed status by original request identity; recover the original full response only best effort. Native wait/cache/audit absence is not proof of failure/non-execution. Accepted inconclusive cases retain uncertainty, tracking and dedup protection without automatic resubmission. Verified completion with no reply stays distinct internally and may use a current-chat unavailable-response message; it never claims an external side effect or emits routine older-chat completion notices. Prior-chat recovery stays independent of active chat.
- **Dependencies:** T13.1.
- **Tests/review:** RED lost app/native acknowledgement, delayed original request, native cache expiry/lost evidence, backend crash near dispatch/completion and stale restored metadata. Assert stable native identity lookup without body/resend, durable known status despite body loss, acknowledged contextual warning presentation and accepted inconclusive states. Reuse crash helpers and observed source facts; no forced Gateway restart/compaction or universal terminal/text-recovery guarantee.
- **Likely files:** execution/recovery logic, existing recovery tests/helper and adapter status fake (3–5 files).
- **Effort:** 1.5–2 hours. Stop for owner review.

### T14 — Connect the native client through URLSession

- [ ] **Purpose:** replace injected mock calls with the narrow revised API while preserving the mock for tests.
- **Acceptance:** authenticated trusted-TLS calls, no disk response cache, bounded current-response decoding, original request-marker recovery and active-ID resume. Good Morning uses ordinary execution. Late prior-chat results reconcile silently or produce one unacknowledged contextual uncertainty warning, never message injection; no history/list requests or TLS bypass.
- **Dependencies:** T4.2, T13.2 and D2.1.
- **Tests/review:** RED URLProtocol-injected schema/auth/recovery cases, complete connected text beyond 4,096 characters, completion-without-body versus uncertain status and original-target reconciliation and durable warning acknowledgement. Verify credential/owner scope, no disk content cache and no POST retry after unknown acknowledgement. Build simulator; no live defaults or installation yet.
- **Likely files:** `URLSessionTransport.swift`, `AppTransport.swift`, client composition/state and focused transport tests (3–5 files).
- **Effort:** 1.5–2 hours. Stop for owner review; split model wiring if the task exceeds a focused session.

### T15.1 — Verify local end-to-end lifecycle and safety

- [ ] **Purpose:** demonstrate the revised app/API together before any native effects.
- **Acceptance:** one chat/follow-up with complete connected text, empty-display relaunch, confirmed New Chat during outstanding fake work, internal completion/unavailable versus uncertainty separation and a single contextual warning that stays acknowledged across launches, no false side-effect confirmation and no duplicate execution. Verify status/dedup persisted in the existing database, no transcript content on disk and no removed routes.
- **Dependencies:** T14, T3.1/T5.1 and all local lifecycle/recovery tasks.
- **Tests/review:** focused integrated client/API tests and existing private temporary-state HTTP smoke infrastructure. Use injected networking or a trusted development endpoint, not weakened production TLS. Reuse earlier component tests instead of rerunning every unchanged scenario.
- **Likely files:** focused integration tests/fixtures, existing smoke helper if reusable and acceptance/development evidence (about 2–5 files).
- **Effort:** 1–1.5 hours. Stop for owner review.

**Existing Checkpoint I:** reduced local app/API and actual adapter seam tests are reviewable; essential Gate 3 offline failure handling has evidence. Present the exact minimum native runtime packet next. No live result is implied.

### T15.2 — Verify current-turn native fit under a separate approved packet

- [ ] **Purpose:** obtain only missing native current-turn, continuation/New Chat and essential recovery evidence.
- **Acceptance:** separately approved device-only calls demonstrate complete normal connected visible output, guarded same-session follow-up and fail-closed missing/replaced target behavior, explicit fresh New Chat and execution status readback independent of full reply text. Verify best-effort full reply recovery or contextual unavailable-response feedback with internal status separation; inconclusive cases remain uncertain/no replay. Preserve policy/init and hidden-content exclusion. No history, archival or retention investigation.
- **Dependencies:** Checkpoint I and **separate owner approval of exact methods, synthetic text, effects and stop conditions**. D2.1 is architecturally approved; only a concrete implementation blocker can justify a narrowly approved earlier feasibility subset. Reuse its result; no additional discovery by default.
- **Tests/review:** reuse identity/SDK/credential and Gate 1 permission evidence. Make the minimum representative calls; ordinary first-message initialization/tool effects must be disclosed in the packet, not assumed harmless from a prompt. No shared auth, retries of uncertain creation/execution, privilege escalation, private transcript browsing, forced restarts or compaction. Retain native synthetic sessions for owner-directed disposition.
- **Likely files:** a narrowly prepared requester/test packet and acceptance evidence; reuse temporary tooling before adding a harness (2–4 files).
- **Effort:** 1–2 active hours, excluding owner/network/model waits. Stop on unexpected/ambiguous results and report; do not expand discovery indefinitely.

### T15.3 — Confirm existing capabilities through the new boundary

- [ ] **Purpose:** verify the changed integration preserves Cortana's established capabilities and authorization.
- **Acceptance:** preserve initialization, Good Morning, calendar/personal/Shared Knowledge restrictions, confirmation/readback and no duplicate consequential effect. Existing Discord/alarm routes and schedules stay unchanged; no alarm/briefing job is forced.
- **Dependencies:** T15.2, applicable existing plugin evidence and separate owner-approved effects packet.
- **Tests/review:** reuse accepted calendar/knowledge/plugin results. Add only representative new-boundary interactions needed by SPEC A12; authorize synthetic writes/readback/allowed cleanup explicitly if necessary, rather than rerunning complete suites. Prompts/labels are not authorization tests. Record any capability that cannot be established.
- **Likely files:** focused live-test/acceptance records and at most directly affected adapter tests if evidence requires a fix (1–4 files).
- **Effort:** 0.75–1.25 hours of active work. Stop for owner review; a fix is a separately reviewed task, not bundled into live testing.

### T16.1 — Prepare deployment and rollback

- [ ] **Purpose:** prepare one separate app service on existing Lume infrastructure.
- **Acceptance:** restricted OS account, protected device/app credentials and non-content state, loopback service, trusted private HTTPS and a surgical app route that preserves root/alarm behavior. Package the existing verified SDK/runtime appropriately. No retention/authentication-mode/policy change, new infrastructure or public exposure.
- **Dependencies:** T15.3 and existing operational facts; refresh only stale deployment-specific details.
- **Tests/review:** local service/config/package validation and exact proposed production commands/route diff, secret provisioning/reissuance and rollback. Do not print existing environment/credentials or reset Serve. No service installation/restart now.
- **Likely files:** `server/deploy/cortana-app.service`, `md/deployment.md`, `md/recovery.md` and relevant packaging/check script only if necessary (3–5 files).
- **Effort:** 1–1.5 hours. Stop for owner review.

### T16.2 — Verify recovery of minimum non-content application state

- [ ] **Purpose:** protect active binding and execution/idempotency relationships using existing backup practice.
- **Acceptance:** identify consistent coverage/protection for app metadata and credential recovery/reissuance; demonstrate isolated synthetic restore or explicit safe uncertainty from stale state without replay. No app transcript backup, native-history reconstruction, separate platform or formal RPO/RTO requirement.
- **Dependencies:** T16.1 and relevant existing backup facts. Unknown native transcript coverage and the skipped November VM restore are not substituted for app-state recovery evidence.
- **Tests/review:** separately approve any required operational/backup access or restore action; use existing mechanism and isolated temporary location, never overwrite production. Reuse existing state/recovery tests, verify original-operation associations and note material gaps. Do not back up private content into the repository.
- **Likely files:** non-content recovery fixture/test, `md/recovery.md`, deployment/acceptance evidence (2–5 files).
- **Effort:** 0.75–1.25 active hours, excluding backup-access waits. Stop for owner review.

**Existing Checkpoint P:** owner reviews the concrete deployment/state/credential/routing/rollback packet and applicable safety evidence. Production actions require their own explicit approval; no missing critical boundary/recovery issue is waived by the estimate.

### T17 — Deploy the private service as specifically approved

- [ ] **Purpose:** install the prepared service on the existing VM without altering Cortana or alarm infrastructure.
- **Acceptance:** apply only approved account/credential/state/service/Serve actions; authenticate all app routes, reject removed/generic endpoints, preserve existing private routing and integrations. No native maintenance change or blanket admin service-account authority.
- **Dependencies:** Checkpoint P and explicit owner approval of actual commands/effects.
- **Tests/review:** scoped readiness/authentication/isolation, approved restart/recovery and non-delivering route regression. Use protected provisioning; do not expose/reuse alarm secrets or force scheduled work. Record rollback/limitations.
- **Likely files:** deployment/acceptance records; production paths only as enumerated in the approved packet (small).
- **Effort:** 0.75–1.25 active hours. Stop for owner review.

### T18 — Physical iPhone acceptance and handover

- [ ] **Purpose:** confirm a working private live app on the owner's actual iPhone.
- **Acceptance:** Wi-Fi/cellular complete connected chat/follow-up, lock/background/resume, terminated-process empty display with retained context, unavailable-session disclosure and confirmed New Chat. Distinguish verified completion without original text from uncertain execution; no effect-success inference, lost tracking or replay. Confirm credentials, privacy, Markdown/links, artwork/icon and Good Morning; no history screen or transcript-recovery guarantee.
- **Dependencies:** T17, current device installation/signing and owner approval of any remaining real effects.
- **Tests/review:** one focused walkthrough against SPEC A1–A14 with applicable reused evidence. Reuse known signing/installation and infrastructure evidence unless changed; verify device-only privacy and new-service recovery as necessary under the agreed packet. No full plugin requalification or unapproved restart/job run.
- **Likely files:** `md/acceptance.md`, `md/development.md`, deployment/recovery handover notes (2–4 files).
- **Effort:** 1–2 active hours, excluding owner availability/device installation waits. Stop for final owner acceptance.

## Effort and working-live milestones

Remaining estimates are AI-assisted active development time, including focused RED/GREEN/refactor and affected verification. They now cover the **13 unstarted leaf tasks T12.1–T18**, excluding completed D2.1/T3.1/T5.1/T11.1/T11.2/T9.1/T10.1 and locally completed T4.1/T4.2. T4.1/T4.2 owner review/physical testing remains pending. These ranges sum the existing future task estimates; they are not calendar commitments or authorization to batch work.

| Milestone | Cumulative active effort |
|---|---|
| Local revised client/API and adapter tests through T15.1 | 10–13.5 hours remaining |
| Controlled native integration/capability evidence through T15.3 | 11.75–16.75 hours remaining; not yet a deployed iPhone service |
| Deployment, physical-iPhone acceptance and handover through T18 | **15.25–22.75 active hours remaining** |

Owner review/approval, source/backup access, model/network waits, device availability and approved operational windows are separate. A material unsupported native current-turn/recovery contract or newly discovered production dependency can change this range; stop with evidence and a scoped proposal rather than adding infrastructure or silently weakening safety. Historical transcript limitations do not consume further investigation time.

## Obsolete work safe to remove in the authorized follow-up tasks

| Area | Removal candidate | Keep / caution |
|---|---|---|
| iOS presentation | History tab, `ConversationList.swift`, list/rename/archive/restore/search/reopen controls and archived-state UI | Existing chat/composer, settings, Markdown/link safety, privacy/access guards and icon |
| iOS transport/state | Catalog/history methods, page/cursor models used only for removed features, historical fixture seeding/loading | Minimal active opaque ID, owner/server-scoped request markers, stable current-display identity and independent outstanding operations |
| Backend history | `server/src/history.mjs`, history snapshot paging in `pagination.mjs`, fake transcript provider/backing, historical fixtures/tests | Current-response validation, safe errors, exact request binding, original target association and auth/isolation assertions |
| Backend catalog | List/rename/archive/restore routes/queries and metadata fields no longer needed | Creation idempotency, current mapping and old associations needed by pending/deduplicated requests; remove fields only when safe, not as a destructive cleanup project |
| Discovery/deployment work | Indefinite-retention guarantees, full-history traversal/reconstruction, duplicate transcript design, app-driven native transcript backups, maxDiskBytes change | Supported current-turn output/recovery, non-content state recovery and all Gate 1/security obligations |

No deletion is performed by this plan. Do not remove previous native sessions, credentials, accepted request records or unresolved safety markers. Preserve historical evidence documents and completed task records; retire obsolete tests only after migrating relevant safety coverage. Existing full-history mock resource limits need no production paged-history replacement because the feature is gone; retain appropriate per-request/current-response bounds.

## Remaining material blockers and bounded responses

| Unresolved item | Required resolution / stop behavior |
|---|---|
| Complete normal connected output and safe native decoding | Approved D2.1 direction; T12.3/T15.2 must prove full visible parts, bounds and hidden-content exclusion. A 4,096-character terminal snapshot cannot satisfy connected completeness. Original response recovery after disconnection is best effort; no history/database/store workaround or additional discovery absent a concrete blocker. |
| Native dispatch/status/recovery correctness | T13/T15.2: persist observed status/dedup in the existing API database, reconcile by exact server-owned identity, and verify distinct lost-reply versus uncertain states with no automatic replay or side-effect-success inference. Some cases may remain inconclusive. No universal terminal-resolution/idempotency guarantee or queue is added. |
| Single-active-generation and outstanding-operation race behavior | T9.1/T10.1 backend and T4.1/T4.2 iOS synthetic tests pass. T12/T13/T15 must still prove actual native stale-binding/race behavior without replay or cross-chat reply leakage. No remaining owner product decision; behavior is specified. |
| Actual deployed service-account/SDK/route fit | T16 prepares the smallest existing-host deployment. Stop if new privileges/infrastructure would be needed; no assumed account access or broad Serve rewrite. |
| New non-content state recovery coverage | T16.2 establishes actual coverage and stale-restore safety. Existing Shared Knowledge/VM evidence is not proof; native transcript backup coverage is outside app scope. |

There is no currently established need for additional infrastructure. Broader credential blast radius, native context expiry/compaction, no historical display reload and imperfect recovery under uncertainty are accepted or explicitly represented limitations, not hidden implementation guarantees. Preserve existing Cortana identity, authorized calendar/personal/Shared Knowledge capabilities, confirmation requirements, Discord/alarm integration and schedules throughout.

## Phase 5 — deferred roadmap, no Phase 4 implementation

- Intelligent reminders.
- Location-based reminders.
- Proactive notifications.
- Native app morning briefing delivery (scheduled/proactive app delivery; existing manual Good Morning chat remains Phase 4).
- Image and screenshot attachments.

**Phase 4 remains text-only.** Do not add attachment endpoints, camera/photo/location permissions, notification services, scheduling infrastructure or speculative storage for these items. Other already-excluded roadmap features remain outside V1.

## Owner review and next action

**Implementation complete — 2026-12-22; owner review pending:** the approved recovery UI simplification recorded observed RED for all eight initial cases, a creation-acknowledgement race and obsolete manual-status wording. Final signed regression/refactor: **72 unit + 28 UI = 100 passed**, zero failures/skips. Final signed Release build, strict signature, Debug-key exclusion and whitespace checks pass. [Review, exact commands, persistence changes and six final screenshots](recovery-ui-simplification-review.md). Acknowledgement retains unresolved identities, automatic reconciliation and no-replay protection. No backend, native adapter, production or Git publication work occurred. **Stop for owner review; do not begin T12.1.**

**Latest approved decision — recovery UI simplification (2026-12-21):** implement locally with TDD, preserving automatic reconciliation, durable identities/tracking, duplicate prevention, no automatic uncertain replay, New Chat confirmation, authentication and privacy. Present only the exact contextual uncertainty warning in SPEC, with durable non-content acknowledgement; remove persistent banners, counters, manual status controls, expandable notifications and standalone Completed labels. No history screen, T12.1, production contact, staging, commit or push. Stop for owner review after regression/Release verification and updated screenshots. Earlier compact-notice review evidence below is historical and superseded for presentation only.


**Resumed UI follow-up — 2026-12-21:** interrupted local greeting, continuation-label and compact-notice work is complete, including the saved unfinished restored-active-request case. Observed RED preceded that implementation; final signed regression **64 unit + 26 UI = 90 passed**, zero failures/skips. Signed Release build/signature and Debug-key exclusion checks passed. See [review, screenshots and recovery evidence](ui-refinements-review.md). Visual/physical acceptance remains pending; T12.1 remains unstarted. No new task or runtime approval is inferred.

**T5.1, T11.1/T11.2 and T9.1/T10.1 are owner-approved. T4.1 and T4.2 are implemented and locally verified, awaiting one owner review after both.** Review the [lifecycle/notices report, RED/GREEN evidence, eight screenshots and physical-iPhone instructions](t4-1-t4-2-review.md). Final signed simulator regression: **83 passed (60 unit + 23 UI), zero failures/skips**. Signed Release build and signature verification passed. Native/runtime integration is not passed by synthetic client tests. No OpenClaw/Lume contact, production change, staging, commit or push occurred. **Stop for visual review and physical-iPhone testing; do not begin T12.1.**
