# Local development verification

Latest recovery UI simplification: [review, RED/GREEN evidence, commands and six screenshots](recovery-ui-simplification-review.md). Final signed simulator regression **72 unit + 28 UI = 100 passed**, zero failures/skips (`/private/tmp/cortana-simple-recovery-final.xcresult`, matching `.log`). Signed Release build (`/private/tmp/cortana-simple-recovery-release-final.log`) and `codesign --verify --deep --strict /private/tmp/cortana-simple-recovery-release/Build/Products/Release-iphonesimulator/Cortana.app` passed; seven Debug keys absent and app icon present. Scoped optional Boolean warning acknowledgement uses existing protected request/creation metadata; no content persistence or marker abandonment. SPEC/PLAN reflect the approved simplification. Local synthetic preview only; owner visual/device review pending. No T12.1, production contact, staging, commit or push.

Prior resumed UI follow-up: [review, screenshots and exact reproduction command](ui-refinements-review.md). Saved greeting/continuation/previous-notice work was recovered; the unfinished restored-active-request compact notice recorded an observed RED failure before implementation. Final signed simulator verification: **64 unit + 26 UI = 90 passed**, zero failures/skips (`/private/tmp/cortana-recovery-verified.xcresult`, matching `.log`). Signed Release build (`/private/tmp/cortana-recovery-release.log`) and strict signature verification pass; seven Debug launch/fixture keys are absent from the executable. Local synthetic preview only; visual/device review remains pending. No T12.1, production contact or Git publication.

Latest lifecycle verification: [T4.1/T4.2 review, screenshots and physical-iPhone instructions](t4-1-t4-2-review.md) — 83 signed simulator tests pass, Release build/signature pass; local synthetic preview only, owner review pending.

Prior T3.1 verification and physical-device instructions: [single-chat shell review](t3-1-review.md). The owner-approved PNG supersedes the earlier shell reference. That review records RED → GREEN → Refactor evidence, current simulator/Release results and all six UI states. Prior task sections below remain historical evidence; they do not reintroduce removed history scope or authorize native/production access.

Task: T1/T3. Initial environment verification complete; the owner subsequently confirmed successful physical-iPhone installation/testing, working signing, and resolution of the Apple Developer Program agreement issue. Observed during the approved implementation kickoff on December 17, 2026.

## Verified local environment

| Item | Observation |
|---|---|
| Repository | Greenfield; no existing iOS project, server source or application test/build configuration in this checkout |
| Host | Apple Silicon Mac Studio; macOS 15.7.4, build 24G517 |
| Selected developer directory | `/Applications/Xcode.app/Contents/Developer` |
| Xcode | 26.3, build 17C529 |
| Swift | Apple Swift 6.2.4; arm64 host target |
| Device SDK | iOS 26.2 |
| Simulator SDK | iOS Simulator 26.2 |
| Available iPhone simulator | iPhone 17 Pro, currently shut down; UDID `7DDBD546-EDA3-409A-844E-CAA646927383` |
| Installed simulator runtime | iOS 26.3.1, build 23D8133, available; runtime identifier `com.apple.CoreSimulator.SimRuntime.iOS-26-3` |
| Physical device inventory | No physical iPhone returned by `xcdevice` or CoreDevice |
| Code-signing identities | `security find-identity -v -p codesigning` returned zero valid identities, including when run outside the sandbox |
| Provisioning profiles | Neither of the two conventional per-user provisioning-profile directories was present |
| Project generator | No `xcodegen` executable found on PATH; no generator installed as part of this check |

Simulator SDK and installed runtime versions differ; both are recorded as observed rather than silently treated as the same version. T3 must prove that the actual project builds and launches on this destination. Inventory availability alone is not a successful app build or launch.

No simulator boot, app installation, signing changes, dependency installation, or production modification occurred during T1.

## Verification commands actually used

```sh
xcode-select -p
xcodebuild -version
xcodebuild -showsdks
sw_vers
swift --version
xcrun simctl list devices available --json
xcrun simctl list runtimes --json
xcrun xcdevice list --timeout 5
xcrun devicectl list devices --timeout 10 --json-output /private/tmp/cortana-devices.json
security find-identity -v -p codesigning
command -v xcodegen
```

Also checked for profile-file presence, without opening profile contents, under:

- `~/Library/MobileDevice/Provisioning Profiles`
- `~/Library/Developer/Xcode/UserData/Provisioning Profiles`

Sandboxed CoreSimulator queries failed with XPC/log access errors; approved execution outside the sandbox returned the runtime/device inventory successfully. Those initial errors are not evidence that the installed simulator is broken. CoreDevice reported zero physical devices. The final inventories and identity check above reflect the outside-sandbox results.

During T1 no application tests ran, because no app/test target existed then. Later T3/C3 verification is recorded below.

## Owner-confirmed physical-device verification

The owner reports successful installation and testing on the physical iPhone, working signing, and resolution of the Apple Developer Program agreement issue. The owner also approved the native shell and visual design and authorized T4–T7 through checkpoint C3. After that work, the owner reports completing the physical-iPhone walkthrough and explicitly approves C3. This records acceptance of the mock client, not a live OpenClaw test.

Evidence provenance: owner confirmation, not a new agent-run physical-device test. Preserve the existing project signing settings. Exact phone OS/model, profile expiry/renewal details and precise device test counts were not supplied; do not invent them or repeat setup that already succeeded. Earlier inventory observations below describe the earlier simulator-only checkpoint, not a current signing failure.

## T2/T3 build increment

The initial native project now exists at `ios/Cortana.xcodeproj`, with shared scheme `Cortana`, app source in `ios/Cortana`, XCTest unit tests in `ios/CortanaTests`, and native UI tests in `ios/CortanaUITests`. No third-party runtime/test dependency or project generator was installed. The app injects only `MockAppTransport`; `server/` has not been created.

The project deployment target is **26.2**. The existing bundle ID **`local.cortana.preview`** and owner-configured signing team are preserved; physical installation/signing are now owner-verified. Tests/builds use `CODE_SIGNING_ALLOWED=NO` and were verified on the installed iOS 26.3.1 simulator.

### Exact verification commands

Full restored-source regression command (12 tests, no skips):

```sh
xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana -destination 'platform=iOS Simulator,id=7DDBD546-EDA3-409A-844E-CAA646927383' -derivedDataPath /private/tmp/cortana-derived -resultBundlePath /private/tmp/cortana-t3-restored-green.xcresult CODE_SIGNING_ALLOWED=NO test
```

For repeat runs choose a new result-bundle path, or omit `-resultBundlePath` to let Xcode manage the result location. Xcode refuses to overwrite an existing result bundle. To focus tests, add `-only-testing:CortanaTests` or `-only-testing:CortanaUITests` before `test`.

Unsigned Release simulator build:

```sh
xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana -configuration Release -destination 'platform=iOS Simulator,id=7DDBD546-EDA3-409A-844E-CAA646927383' -derivedDataPath /private/tmp/cortana-derived CODE_SIGNING_ALLOWED=NO build
```

Install and launch that local build after the named simulator is booted:

```sh
xcrun simctl bootstatus 7DDBD546-EDA3-409A-844E-CAA646927383 -b
xcrun simctl install 7DDBD546-EDA3-409A-844E-CAA646927383 /private/tmp/cortana-derived/Build/Products/Release-iphonesimulator/Cortana.app
xcrun simctl launch 7DDBD546-EDA3-409A-844E-CAA646927383 local.cortana.preview
```

If shut down, first use `xcrun simctl boot 7DDBD546-EDA3-409A-844E-CAA646927383`. Simulator service/build commands require the environment's approved outside-sandbox access; do not interpret sandbox XPC errors as simulator defects or relax production policy.

Inspect the local test summary:

```sh
xcrun xcresulttool get test-results summary --path /private/tmp/cortana-t3-restored-green.xcresult
```

The result reader also needs outside-sandbox access here because it maintains a result-report cache. Results/screenshots and the RED/GREEN record are summarized in [T3 visual review](t3-review.md). No server run/test command exists yet.

## Current build phase

The owner approved the native shell/visual design and successful physical-device testing. T4–T7 are complete with mandatory tests first and incremental local commits. Final signed simulator suite: 53/53 pass, no skips; Release build succeeds. C3 is now owner-accepted following the physical-iPhone walkthrough, separately from the earlier T3 installation evidence. No production changes occurred. The owner subsequently supplied initial read-only D1 findings for OpenClaw 2026.10.8 and requested a D2 review draft. See [D1](openclaw-discovery.md) and [D2](integration-design.md). No new runtime verification is claimed; T8 remains unstarted.

## C3 signed simulator verification

Keychain tests require a normally signed simulator host. Use ad-hoc simulator signing with the existing project team settings; do not disable Keychain protection or alter the device's signing identities. These flags affect local simulator build artifacts only.

Full final regression command (choose a fresh result-bundle path for repeat runs):

```sh
xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana -destination 'platform=iOS Simulator,id=7DDBD546-EDA3-409A-844E-CAA646927383' -derivedDataPath /private/tmp/cortana-signed-derived -resultBundlePath /private/tmp/cortana-c3-verified.xcresult CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- -test-timeouts-enabled YES -maximum-test-execution-time-allowance 90 test
```

Final Release preview build:

```sh
xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana -configuration Release -destination 'platform=iOS Simulator,id=7DDBD546-EDA3-409A-844E-CAA646927383' -derivedDataPath /private/tmp/cortana-c3-release CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- build
```

The earlier unsigned T3 commands remain historical evidence for the shell; use these signed commands for the current full suite. The actual developer team and profile configuration are preserved. No provisioning-update, agreement/account-management or production command is part of these checks.

UI automation passes `--ui-testing` to the Debug build only, selecting an isolated test Keychain service and request-metadata directory. It never resets owner-managed enrollment. Release does not compile that test startup branch. Product startup still injects only the in-memory mock transport; no saved credential is sent to a network service.

See [C3 review](c3-review.md) for RED/GREEN records, final results, review artifacts and remaining live-integration gates.

Final C3 results: `/private/tmp/cortana-c3-verified.xcresult` reports 53 passed / 0 failed / 0 skipped. The final Release command above exits 0. Native appearance/text scaling, rename/archive/restore and privacy lifecycle were reviewed against synthetic Release data. Original simulator appearance/text size were restored. See [C3 review](c3-review.md) for the subsequent owner-reported physical walkthrough and C3 acceptance. Initial owner-run [D1 findings](openclaw-discovery.md) are now recorded; [D2](integration-design.md) awaits owner review with security/history gates unresolved. Do not begin T8.

## T8 — local mock API

Owner approved D2 with all three live gates open, then explicitly authorized T8–T10 only, stopping at S1 before T11. No staging, commits or pushes are authorized. Existing owner edits to `ios/Cortana/CredentialStore.swift` are outside this work.

Backend: `server/`, dependency-free Node ES modules; local Node v25.8.1 and built-in SQLite probe verified. `node:sqlite` is a release-candidate API on the tested runtime; production runtime suitability is not established. References: [versioned SQLite API](https://nodejs.org/download/release/v25.8.1/docs/api/sqlite.html), [versioned HTTP API](https://nodejs.org/download/release/v25.8.1/docs/api/http.html), [test runner](https://nodejs.org/docs/latest-v25.x/api/test.html). No Python server or unsupported Python runtime is introduced.

Run from `server/`:

```sh
npm test
npm run check
node src/admin.mjs /private/tmp/cortana-mock-state enroll < /path/to/private-synthetic-token-file
npm start -- /private/tmp/cortana-mock-state 8765
node src/admin.mjs /private/tmp/cortana-mock-state revoke < /path/to/private-synthetic-token-file
```

The two token-file commands are manual usage templates, not commands run against owner credentials. Supply a locally prepared 32-random-byte base64url synthetic credential via a private file/stdin, never an argument, environment variable, source file or chat message. The command prints no credential. The parent state directory must be private (0700, current owner); credential files are 0600. The fixed local owner is `cortana-owner`, unrelated to any bearer/device identity. Enrollment/revocation are local-only administration, with no HTTP registration endpoint. Rotate by enrolling a replacement and revoking the old credential; active requests recheck current records, including requests on reused HTTP connections. Run one server process and one manual administrator at a time; no multi-process cluster is introduced.

The local listener binds only `127.0.0.1`, with no TLS, Tailscale configuration or production deployment. It is explicitly a development exception for synthetic credentials/data, not a relaxation of private trusted HTTPS for deployment. Header/request/socket limits and fixed safe JSON errors are enforced. Operational request/content logs are disabled; only constant startup/admin/failure messages are printed, with no request targets, bearer values or conversation contents. Rate buckets are bounded in memory: one fixed-owner bucket (burst 10, refill 1/s), one invalid-auth bucket (burst 20, refill 1/s), no growing per-address map.

T8 RED/GREEN: initial 9/9 auth/state tests failed before functionality; subsequent transport/admin/error-code RED run had 4 failures (8 prior tests passed). Final GREEN: 12/12 tests, no skips; `npm run check` passed. Real loopback HTTP verifies readiness, revocation between requests, duplicate authorization rejection and oversized-body handling. The raw-header fixture needed an explicit Host header to reach the authorization check under HTTP/1.1. Offline lockfile generation installed no dependencies; no global tools were changed.

## T9 — durable mock conversation metadata

Nine new tests were run RED before the metadata store/routes existed; full GREEN regression is 21/21, no skips. `npm run check` passes. SQLite stores only app metadata and server-generated synthetic session bindings at this task, not transcripts or OpenClaw internal state. Transactions use parameterized SQL, `BEGIN IMMEDIATE`, FULL synchronous persistence, DELETE journaling and foreign keys. The database is created 0600 under the private state directory. A real SQLite abort trigger verifies rollback and safe 503 behavior rather than mocking a transaction call.

Lists use immutable, short-lived app snapshots, newest updated time first and opaque ID for ties. Cursor tokens contain no internal IDs and bind owner/filter/resource; malformed/cross-scope cursors fail 400, evicted/expired/restarted snapshots require fresh read-only traversal (410). Snapshots last five minutes, cache at most 128 continuation tokens, and reject snapshots larger than 1 MiB or lists beyond 10,000 entries instead of truncating/deleting records. These are local resource bounds, not conversation retention rules. SQLite is bounded to 262,144 pages (approximately 1 GiB at the default 4096-byte page size); capacity/persistence failures fail safely without expiring history. Production storage/bounds compatibility remains reviewable before deployment.

Repeated creation identity returns the original conversation across reopen; titles/archive state survive reopen; archive/restore do not mutate the synthetic session key. Unknown/foreign IDs return the same non-disclosing result. No gateway/alarm credentials, native databases or Shared Knowledge were accessed. The existing iOS test results are unchanged historical evidence; no iOS code is modified by this server slice.

## T10 / S1 — durable mock execution metadata

T10a: 12/12 new execution cases failed before implementation; final GREEN at that slice was 33/33. T10b: all 3 real process-crash cases failed before fault-boundary hooks; GREEN was 36/36. Review correction: the new ASCII/length-bound test failed before the validation fix; the symlink verification already passed and is not claimed as new RED evidence. Final full `npm test`: **38 passed / 0 failed / 0 skipped**. Final `npm run check`: passes. No test is skipped/disabled, and no retrospective success is presented as a failing-before-implementation result.

Crash fixtures under `server/tests/helpers/` create only synthetic temporary state and kill their own child process at three committed boundaries. They confirm original request identity recovery and no automatic redispatch before a fake effect or after one already happened. Real SQLite abort triggers cover acceptance and completion persistence failures. The HTTP/auth suite also verifies manual CLI credential changes and loopback handling. All server tests run independently of Xcode/iOS.

A separate real-process smoke ran `node src/main.mjs <private-temporary-state> 0`, exercised authenticated health/create/submit/status, stopped and restarted that CLI and recovered the same completed execution. An initial sandboxed launch did not establish startup; the approved outside-sandbox retry succeeded and cleaned up its temporary state. No persistent credential or production service was used. Runtime output disclosed no credential or content. This is separate from the automated test count.

The fake completes with an opaque synthetic assistant-message reference. At S1 there is no history endpoint/provider or transcript capture/store; exact original user text is dispatched only from memory, and only its keyed binding plus execution metadata persist. This is not full-contract durable visible history or atomic original-user-message capture. T11 is not started, and its acceptance plus native-history guarantees remain outstanding. See [S1 review](s1-review.md) for the preserved requirements and blockers.

The API requires a single local server process; on startup unfinished executions become uncertain, with no resumed dispatch. Credentials are reread per request; manual admin does not instantiate the worker. Uncertain records block overlap until safely reconciled/owner-reviewed; there is no HTTP force-retry/reset endpoint. The observation deadline never cancels or replays work. The protected binding key is part of app metadata for any later approved backup coverage, not a device identity or transcript.

No files were staged, committed or pushed. T8–T10 stop at S1 for owner approval before T11. Three live-integration gates remain open, and all production changes remain separately gated.

## T11 — mock visible history; stopped before T12

S1 was explicitly owner-approved, followed by mock-only T11 authorization. The stop is before the next live adapter task (T12), not an invitation to continue to T14. No staging, commit or push is authorized.

Run from `server/`:

```sh
node --test tests/history.test.mjs
node --test tests/history-capture.test.mjs
npm test
npm run check
```

TDD evidence: 9 history cases RED before projection/endpoint implementation → 47/47 full regression; 10 capture cases RED → 57/57; 3 integrity/role/provider-error cases RED → 60/60; 2 provider-publication-error cases RED → 62/62; 1 metadata-budget case RED → final **63 passed / 0 failed / 0 skipped**. Positive controls were strengthened before the first implementation to prevent unrelated error responses from passing negative-only tests. Existing fake-agent completion fixtures were updated to return explicit visible text, preserving their behavioral assertions; missing text has a separate negative case. The shared payload-binding helper was extracted to prevent identity/integrity encoding drift. Final syntax and Git whitespace checks pass.

The local HTTP smoke used `node src/main.mjs <private-temporary-state> 0` outside the sandbox with explicit permission, synthetic data and generated credentials. It verified complete original text through two pages, archived access, restart with durable execution metadata, missing in-memory history returning 503, and no recreation/replay on duplicate submission. Temporary state was removed, no credentials/content were printed, and no production operations occurred. This smoke is separate from the automated count. iOS tests were not rerun because no iOS source was modified; the owner's pre-existing `CredentialStore.swift` edit is preserved.

`FakeHistoryProvider` is memory-only. Tests retain/clone its synthetic backing to model provider restart and context compaction. Isolated restore copies a closed synthetic app-metadata SQLite file and separately supplies cloned retained provider backing; it verifies owner/credential/archive/execution/message relationships, not existing Lume backup coverage. A fresh CLI process has no retained history source and must fail closed. User/reply content is never written to app SQLite, and there is no transcript table, second database, source disk writer or native OpenClaw adapter. This does not establish crash-atomic durable native capture or indefinite retention.

Reads expose only documented visible Message fields, validate server session/request ownership and completed-assistant association, and compare original user content with its accepted keyed binding. Summaries, hidden reasoning, raw tool/system events, unfinished output and nested internal fields are excluded. Provider read/prepare/publication failures produce fixed safe errors; uncertain execution is never automatically repeated. Archive/restore touches only metadata. Local fake backing is bounded to 4 MiB; history records/metadata to 10,000 per load; existing snapshot budget remains 1 MiB. Capacity failure never truncates messages or expires records. Native paginated retrieval and eventual response/storage limits still need verified compatibility.

See [T11 review](t11-review.md) for security findings, mock durability limits, test evidence and the three unchanged live gates. No specification amendment, production transcript store, Gateway assumption, production configuration change, Discord/alarm action or further implementation is authorized by this result.

## Local iOS build repair — Foundation import

The owner reported compiler errors in `CredentialStore.swift`. Its first line contained `clearimport Foundation`; the owner explicitly requested fixing this previously preserved edit. RED: the existing signed simulator unit-test build reproduced the compiler errors and exited 65 before tests could run. The minimal correction restores `import Foundation`; no credential behavior or signing configuration changed. No source-text assertion test was added for a typo already rejected by the compiler.

GREEN: the existing signed unit suite passes **46/46, 0 failures, 0 skips**, on the iPhone 17 Pro / iOS 26.3.1 simulator. Result: `/private/tmp/cortana-signed-derived/Logs/Test/Test-Cortana-2026.12.19_00-59-23--0600.xcresult`. The documented signed Release simulator build also exits 0. UI/backend tests were not rerun for this import-only correction. Nothing was staged, committed or pushed; production and all integration gates remain unchanged.

## 2026-12-20 — Gate 1 Option B preparation

The owner approved exactly `operator.write` as the broader dedicated device-credential candidate and accepted its inherited read/broader operator blast radius. [SPEC](SPEC.md#approved-option-b-security-amendment--2026-12-20) records the API's primary fixed-owner/Cortana/session boundary, restricted production OS service account, server-only credential protection, explicit RPC allowlist and server-controlled parameters. Existing agent policies, initialization, integrations, history and recovery gates remain unchanged.

Disposable requester only: `/private/tmp/cortana-gate1-client.EvwJMk`; existing SDK and identity reused, no dependencies added. Twelve new tests were RED before their corresponding implementation (11 scope cases plus one missing-identity safeguard); `node --test requester.test.mjs` then passed 62/62, no skips, retaining all previous 50 cases. `node --check requester.mjs` and `node --check upgrade-operator-write.mjs` pass. The new factories request exactly write, reject redundant/broader explicit grants, preserve old credentials on rejected grants and provide no normal-operation bootstrap fallback. The prepared upgrade launcher was not executed. No credentials, production configuration, iOS/server application source or Git index were changed by this task. Existing 63/63 mock-server evidence was reused, not rerun or relabeled as native verification.

See the [proposed native upgrade procedure and approval effects](gate-1-verification.md#exact-native-upgrade-procedure--proposed-separate-approval-required). The prior approved native binding attempt stopped at step 1 with `FORBIDDEN`, creating zero sessions. No write-grant live test has run. Scope upgrade, subsequent verification, Gate 1 closure and T12 implementation are not authorized by offline preparation. Stop rather than escalate if write fails to resolve access. Nothing was staged, committed or pushed.

## 2026-12-20 — separately approved native write-scope upgrade

The owner confirmed the dedicated-only inventory and approved the single prepared CLI upgrade. Existing tunnel verified; one masked-prompt provisioning handshake returned protocol 4/operator/exactly `operator.write`. The dedicated token passed strict validation and was persisted; credential/identity/result metadata confirmed regular owner-owned single-link 0600 files. Shared setup credential not persisted/logged. No application RPCs, retries, sessions or Gateway configuration changes. Native inventory, upgraded backend authority/session behavior remain unverified. See [Gate 1 outcome](gate-1-verification.md#native-write-scope-upgrade-outcome--2026-12-20). No T12, Gates 2–3 or Git publication actions occurred.

## 2026-12-20 — upgraded device-only backend handshake

The owner verified the dedicated-only native inventory; one non-revoked operator token lists read/session-write/write, all within the approved effective write authority. Under explicit approval, strict requester validation was adjusted to accept only documented write implications (read, session-read, session-write, talk) while still requiring write, rejecting duplicates/independent scopes, and requesting only write. Five cases were RED, then 67/67 offline tests GREEN, no skips; syntax passes.

One separately approved backend handshake succeeded with the existing identity/credential/SDK/tunnel: protocol 4/operator, requested and negotiated exactly write, validated device token persisted. Credential/result metadata verified regular, owner-owned, single-link 0600. No shared credential, fallback, application RPCs, sessions, retries, escalation, production configuration changes or Git operations. Revised permission probes and session-access verification remain pending approval; T12 and Gates 2–3 remain unstarted.

## 2026-12-20 — write permission probes stopped

Nine new tests were RED before the shared permission runner change; full disposable suite passed 76/76, no skips, and syntax passed. One owner-approved device-only backend connection negotiated protocol 4/operator/exactly write. First synthetic-run `artifacts.list` returned an error, so the requester stopped with `probe_ambiguous_error`; the pairing and execution-approval list probes did not run. Original error classification was not retained by that positive-probe error path, so its cause is unknown. No response body was displayed/persisted, and no retry, fallback, escalation, session creation or configuration change occurred. Credential/result metadata verified 0600, owner-owned regular single-link files. Gate 1 remains open for owner review. No T12, Gates 2–3, staging, commits or pushes.

## 2026-12-20 — offline diagnostic correction and artifact probe finding

Completed the approved 15-minute offline-only pass within the timebox. `redactGatewayError` preserves closed Gateway/detail codes and artifact types, canonical redacted messages, classifications and known parameter/scope names without raw error text, response bodies, resource identifiers, credentials or stack traces. Permission, binding and connection failure paths now retain diagnostics; an explicit write-binding wrapper reuses the same fixed one-session fixture. Thirty-three new tests were RED; final `node --test requester.test.mjs`: 109/109 GREEN, no skips. `node --check requester.mjs` passes. No dependencies or application implementation changed.

Owner-supplied installed artifact-list code confirms a run-only query must resolve to a session; otherwise it returns INVALID_REQUEST/artifact_scope_not_found. The prior expected-success criterion for a fresh nonexistent run was flawed. The original discarded live error remains unknown. A replacement read-only procedure is prepared in the existing temporary workspace: successful `{ok:false}` from exact-key synthetic Cortana `sessions.resolve`, then explicit pairing/approval scope denials. No live correction/retry or credential change ran; all future verification needs owner approval. See [Gate 1 diagnostic correction](gate-1-verification.md#timeboxed-offline-diagnostic-correction--2026-12-20). T12 and Gates 2–3 remain unstarted; no staging, commits or pushes.

## 2026-12-20 — corrected permission probes passed

Eleven corrected-runner cases demonstrated RED, then full disposable suite passed 120/120 with no skips; syntax passed. One separately approved device-only backend connection negotiated protocol 4/operator/exactly write. Synthetic Cortana exact-key resolution succeeded with absence; pairing and execution-approval lists returned exact FORBIDDEN/MISSING_SCOPE denials. Redacted evidence only, credential/result verified 0600 owner-owned regular single-link files. No sessions, messages, retries, fallback, escalation, cleanup, configuration changes or Git publication. Synthetic creation/canonical binding awaits approval; Gate 1 remains open. No T12 or Gates 2–3 work.

## 2026-12-20 — synthetic session created; binding sequence stopped at step 6

A malformed-candidates test was RED before tightening absence checks; full requester suite passed 121/121, no skips, and syntax passed. One owner-approved backend connection used only the dedicated credential and exactly write. Steps 1–2 confirmed absence, step 3 created one empty synthetic Cortana session, steps 4–5 confirmed its canonical key and returned-ID resolution to Cortana. Step 6 returned INVALID_REQUEST without recognized field-rejection detail/message; recorded unknown/ambiguous and stopped. Steps 7–8 were not executed. Session retained at `agent:cortana:cortana-gate1:b6496556-c22f-443f-aea6-91aa21fa1c6d` for owner-directed cleanup. No messages, execution, tools, initialization, overrides, existing-session modifications, retries, escalation, cleanup or configuration changes. Credential/attempt/result metadata verified 0600 owner-owned regular single-link files. Gate 1 remains open; all-eight-pass closure condition was not met. No T12, Gates 2–3 or Git publication actions.

## 2026-12-20 — offline Gate 1 closure recommendation

Completed the requested ten-minute offline review without code changes, new tests, Gateway contact, state/credential changes, another session or cleanup. Existing 121/121 requester evidence and existing mock API boundary tests were reused, not rerun or relabeled. The closed diagnostic allowlist and field-specific message matcher cannot recover the discarded step 6 cause; shared wire version does not prove SDK/installed describe schemas identical. Native unknown-field rejection would not prove the accepted API isolation boundary.

[Owner review](gate-1-closure-review.md) proposes revised Gate 1 closure for demonstrated native credential/permission/creation/binding objectives, mandatory T12 actual-adapter assertions with zero upstream calls for rejected API input, and explicit acceptance of step 8's separate unexecuted postcondition gap. Step 6 remains ambiguous, steps 7–8 not run, Gate 1 open pending approval. No SPEC requirement was silently changed and no T12/Gates 2–3 or Git publication began.

## 2026-12-20 — Gate 1 formally closed by owner

The owner accepted the revised Option B criteria and formally closed Gate 1. Verified: dedicated device-only backend authentication, effective write permission probes, explicit pairing/execution-approval denials, one empty native Cortana creation and canonical key/returned-ID/agent binding. Native step 6 remains ambiguous/not passed, step 7 unexecuted; both retired native closure conditions. Step 8 remains unexecuted with its auxiliary coverage gap explicitly accepted. The raw step 6 cause remains unavailable. The synthetic session is retained pending owner-directed cleanup. See [formal closure decision](gate-1-closure-review.md).

SPEC and PLAN now require actual T12 API/adapter-boundary tests proving zero upstream dispatches for manipulated owner/agent/session/method/policy fields, server-owned Cortana mappings, Discord/unrelated-session isolation, protected credentials/restricted OS account, explicit RPC allowlisting and preservation of initialization, existing authorization/tool policies and integrations. Existing mocks and 121/121 disposable requester evidence are reused, not relabeled as actual adapter acceptance. No application code or tests changed for documentation-only closure; no new runtime pass is claimed.

The [Gate 2 review proposal](gate-2-review.md) covers native indefinite retention/completeness, visible projection, pagination/size constraints, compaction/restart evidence and existing backup coverage. It proposes an initial 30-minute read-only native-fit check and approximately 2–3 hours total active work if native history fits. It is not approval to execute discovery, reads, turns, restarts, compaction or restore. Gate 2, Gate 3 and T12 remain unstarted. No Gateway, credential/state, cleanup or Git publication actions occurred while recording closure.


## 2026-12-20 — Gate 2 initial read-only fit check

Completed the authorized initial assessment within the 30-minute cap and stopped at a material documented default-policy retention issue. Installed owner-supplied references distinguish ordinary archival from disk-budget deletion; append-only SQLite and compaction preserving older entries are documented, not runtime-tested. Default enforce/10 GB cleanup can eventually permanently delete count-cap archives. Effective allowlisted settings remain pending; existing backup coverage, exact original-text projection, complete pagination and runtime persistence remain unverified. See [findings, candidate native remedy, remaining verification and revised effort](gate-2-findings.md). No retention requirement was relaxed and Gate 2 stays open.

Documentation-only changes; no new tests or functional changes. No Gateway contact, private history/database/credential access, session changes, turns, configuration changes, restarts, cleanup, new dependencies/infrastructure, Gate 3/T12 or Git publication. The retained Gate 1 synthetic session remains untouched.


## 2026-12-20 — targeted retention verification

Completed owner-assisted read-only review within the separately approved 20-minute cap (started 19:36 UTC). CLI reports maintenance/cron retention unset; installed defaults resolved, schema accepts false, and inspected disk-budget guards return before scheduling/enforcement when disabled. Canonical resolver plus strict agent schema expose global policy, no supported Cortana/session override identified. Ordinary age/count cleanup archives; disposable automation deletion remains separate. Archived-history selection is supported as a candidate, but full original retrieval and native backup coverage remain unverified. Owner VM backup in November was not restore-tested; December 2 Shared Knowledge evidence is not native history coverage. Filesystem available 22.6 GiB; Cortana database files about 16.3 MiB, other agents about 50.7 MiB, metadata measurement errors zero. See [detailed evidence/recommendation](gate-2-findings.md).

Recommend only a separately approved global maxDiskBytes=false candidate, retaining other maintenance, with explicit all-agent storage-growth risk and backup/retrieval prerequisites. No change applied. No Gateway contact, transcript reads, credential access, session/config/service changes, cleanup, dependencies, Gate 3/T12 or Git publication. Documentation only; git diff --check passes and no new functional test pass is claimed.


## 2026-12-20 — retention architecture approved; offline history contract stop

Recorded owner approval of proposed global maxDiskBytes=false only, with monitoring and verified native backup prerequisites. Reused installed docs, owner-assisted exact history/full-message schema excerpts and existing mock history/capture tests. Inspected display path strips standalone message-ID-looking user lines outside code without establishing authorship; full-message retrieval uses that projection too. Stopped at this Gate 2 fidelity blocker. [Contract report](gate-2-history-contract.md) records pagination/identity limitations, exact read-only empty-fixture baseline proposal (not a ready/tested launcher), a bounded native-page replacement proposal for all mock whole-history caps, and minimum native backup evidence. No content-producing runtime packet or native-history pass is claimed.

Documentation only; existing 63/63 mock tests were reused by inspection, not rerun or relabeled. No behavioral changes/new tests, Gateway connection, credential access, messages/session changes, configuration/restart/cleanup, dependencies/infrastructure/store, Gate 3/T12 or Git publication.


## 2026-12-20 — bounded native projection assessment

Completed the separately approved 15-minute offline assessment, starting 20:25:48 UTC and stopping within the cap. Owner-assisted installed core/canvas/runtime/inbound filters show broader pattern-triggered deletion and formatting/phase transformations than message-ID hints alone. Truncation is explicitly flagged and remains incompatible with a complete-message claim until fully resolved. Inspected sessions.get is recent-tail-only without cursor continuation in its handler; documented HTTP history does not establish compliant device-only lossless/visible-only retrieval. [Assessment](gate-2-projection-assessment.md) recommends no narrow fidelity exception or content-producing runtime procedure. No claim that every ordinary prose message is rewritten, and no claim of an exhaustive search of all native capabilities.

No application/test behavior changed; existing mock tests/evidence reused without rerun or native-pass relabeling. No Gateway contact, messages, direct storage/credential access, runtime imports, configuration/restart/cleanup, patch/plugin/store/dependency/infrastructure, Gate 3/T12 or Git publication. git diff --check passes. All history completeness, pagination/order/identity/duplicate/retention/hidden-content requirements remain unchanged.


## 2026-12-20 — supplied Home Screen app icon

Used the owner-supplied `assets/cortana_main.png` for the Home Screen icon. Kept the original image and prepared an opaque 1024×1024 PNG in `ios/Cortana/Assets.xcassets/AppIcon.appiconset`; Debug and Release now select `AppIcon`. No chat behavior or PLAN changes.

Verified dimensions/no alpha, project plist syntax, compiled primary-icon metadata and an unsigned Debug simulator build:

```sh
xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath /private/tmp/cortana-icon-derived CODE_SIGNING_ALLOWED=NO build
```

Build passed. No new unit tests were needed for the asset-only change. No device installation, Gateway/Lume contact, production changes, staging, commit or push occurred. The iPhone needs a new Xcode build/install to show the icon.
