# T5.1 — iOS history removal review

Status: T5.1a and T5.1b implemented sequentially under the owner’s joint authorization of 2026-12-21. Final signed regression and Release build passed. Owner approved T5.1a and T5.1b; T5.1 is closed; T11.1 was not started during T5.1. No OpenClaw/Lume contact, production changes, staging, commits or pushes.

## Result and scope

The approved T3.1 single-chat interface remains. Removed the unused conversation list view, shell catalog arrays and actions, naming/rename/archive/restore/reopen flows, list/message transport readers, pagination/page models, snapshot cursors/caches, historical seed transcripts and the obsolete static API-history fixture. `Conversation` now carries only the opaque current binding. Removed historical message sequence numbers; display order is the current in-memory array order.

Current-operation results now travel through the existing submit/lookup seam. The small `AssistantResponse` enum distinguishes complete ordered visible parts, unavailable text and incomplete evidence. It cannot carry an incomplete snapshot’s body into the display. Request/session identity is checked before display or marker settlement. Original user text is held in display RAM after marker persistence, and complete assistant parts use stable request/part identifiers. Repeated or overlapping observations cannot duplicate rows or undo a settled result. Missing evidence retains tracking and never causes resubmission.

Debug visual fixtures are injected directly into display RAM, scoped to their target and initial access generation. They do not live in the mock transport or reappear after credential replacement. Normal startup is empty; fixture entry keys are absent from the Release executable. The fake retains its existing RAM-only payload-equality binding for duplicate/conflict checks; this is not a new persistent transcript store.

## Safety coverage migration and retired tests

| Removed test area | Retained assertions / reason |
| --- | --- |
| Catalog loading, selection, reopen, list failure | `ShellTests` now checks empty startup, explicit fresh creation, current-binding preservation on safe failure and access blocking. Previous targets remain usable; New Chat does not delete them. |
| Late list result following credential removal | Migrated to a suspended explicit-create result in `CredentialTests` before deleting shell catalog code. |
| Conversation/message cursor scoping | Pagination is retired. `RequestIdentityTests` verifies wrong-target lookup, conflicting request/payload/target reuse, missing-target rejection and completion on the original target after another target is created. These three tests passed on the old transport before history-only tests were deleted. |
| Archive/restore/title mutation | Retired product behavior. Overlapping-dispatch protection remains in `ChatStateTests`; target validity and old-operation binding remain in `RequestIdentityTests`. |
| Chronological historical pagination/latest reply/dedup | Replaced by complete multipart current-response, stable row identity, repeated/overlapping status and original-text tests in `CurrentResponseTests` and `ChatStateTests`. |
| Historical content loaded for credential tests | Authorization-on-submit and authorization-on-resume now start with ordinary current requests and verify display clearing, access blocking and retained pending identity. Late current-response delivery is also checked after access removal. |
| Static historical contract fixture decode / default fake seeds | Deleted obsolete history-only fixture and default samples. Explicit Debug-only visual fixtures remain in the UI-test target. |

Existing marker-write-before-dispatch, lost acknowledgement, unknown lookup, delayed acceptance, uncertain outcome, conflict, invalid/overlapping input, owner-scope separation, non-content file persistence, Keychain, privacy, safe Markdown/link, Good Morning and UI tests remain applicable. No tests were disabled or skipped to obtain a passing result.

## TDD and actual verification

Signed simulator: iPhone 17 Pro, iOS 26.3.1 (23D8133), arm64; Xcode SDK 26.2; existing deployment target/team unchanged. Commands use the existing `Cortana` scheme and project, `CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=-` for local ad-hoc simulator signing only. No physical-device or live-backend result is claimed.

| Step | Actual result | Evidence in `/private/tmp` |
| --- | --- | --- |
| T5.1a retained assertion migration, before deletion | 43 unit tests passed; 0 failed/skipped | `cortana-t51a-migrated.xcresult` |
| T5.1a removal/refactor regression | 41 unit + 17 UI = 58 passed; 0 failed/skipped | `cortana-t51a-regression.xcresult` |
| T5.1b RED, typed result vocabulary only; old history reader still in use | 3 failed, 1 passed: long multipart response/history dependency, completion/unavailable semantics and uncertainty copy failed; late-reply privacy guard passed | `cortana-t51b-red.xcresult` |
| T5.1b retained request/target assertions on old transport, before retiring history tests | 3 passed; 0 failed/skipped | `cortana-t51b-migrated.xcresult` |
| T5.1b GREEN | 42 unit tests passed; 0 failed/skipped | `cortana-t51b-green.xcresult` |
| Overlapping recovery RED | 1 failed: late missing evidence incorrectly undid completed turn availability | `cortana-t51b-overlap-red.xcresult` |
| Final refactor/full regression | 43 unit + 17 UI = 60 passed; 0 failed/skipped | `cortana-t51b-final.xcresult` |
| Release simulator build | Succeeded, existing AppIcon present; `codesign --verify --deep --strict` passed; UI fixture/test launch keys absent | `cortana-t51-release.log`, `cortana-t51-release/Build/Products/Release-iphonesimulator/Cortana.app` |

T5.1a was pure deletion/refactoring: its approved plan explicitly reuses accepted T3.1 RED/GREEN evidence and requires migrated regression coverage, rather than manufacturing a failure for unreachable removed code. New response behavior and the overlapping-recovery fix have observed failing behavioral tests before implementation. After transport-history deletion, zero history reads are enforced by the absence of a history method in the transport protocol, not by keeping a replacement history spy/API. Original >4,096-character text and multiple reply parts are compared in full in the response test.

The first sandboxed migration test attempt could not reach CoreSimulator (exit 70), so it was rerun with local simulator access and passed. This was an environment failure, not RED evidence. Build logs and result bundles use the corresponding names above. Quiet Xcode logs may contain Apple signing/stripping notes; no production identity/configuration was changed.

Screenshots exported to `/private/tmp/cortana-t51-final-screenshots` and visually inspected for all six states plus large text. Native AppKit pixel comparison against `design/screenshots/t3-1/after-*.png`, excluding only the top 180 pixel rows containing the real iOS status bar, found **zero differing body pixels in all six approved states**. The large-text case differs only within the New Chat icon (pixel bounds x=892–949, y=634–691), consistent with its interaction rendering; the remaining body matches, and layout/action reachability tests pass. No image files were edited. The first concurrent attachment export hit an xcresulttool database error; sequential export succeeded. These tool-environment issues are not test failures or additional verification gates.

Reproduce the signed full regression with the existing simulator ID and a fresh result path:

```sh
xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana \
  -destination 'platform=iOS Simulator,id=7DDBD546-EDA3-409A-844E-CAA646927383' \
  -derivedDataPath /private/tmp/cortana-t51-derived \
  -resultBundlePath /private/tmp/cortana-t51-review-rerun.xcresult \
  CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 90 test
```

Release used the same project/scheme/destination/signing flags, `-configuration Release`, `-derivedDataPath /private/tmp/cortana-t51-release` and `build` in place of the test arguments.

## Files and size

Relative to a source snapshot taken at the start of this task (not Git HEAD, which includes earlier approved work): **340 lines added, 698 removed; net 358 fewer lines** across 17 iOS source/test/fixture files. App source alone is **268 lines smaller**. Documentation accounting is separate.

Changed app files: `AppTransport.swift`, `ChatState.swift`, `ChatTypes.swift`, `ChatView.swift`, `CortanaApp.swift`, `ShellModel.swift`, `ShellView.swift`. Deleted app file: `ConversationList.swift`.

Changed tests: `ChatStateTests.swift`, `CredentialTests.swift`, `ShellTests.swift`, `ShellUITests.swift`, `VisualReferenceUITests.swift`. Added: `CurrentResponseTests.swift`, `RequestIdentityTests.swift`. Deleted: `ConversationTests.swift`, `Fixtures/app-api.json`.

Documentation: this review, [PLAN progress](PLAN.md#t51--remove-obsolete-ios-history-behavior) and the root agent-guide current status. No new dependencies or project/build-setting changes. Credential/recovery storage, privacy/access coordinator, Markdown renderer/parser, link policy, theme and Settings sources are byte-for-byte unchanged from the task-start snapshot. Original and bundled artwork retain the accepted SHA-256 `d913b9d9ebf8f08501dcbb07ae348f1d87bd369fed0e05643fe66547e6c72ce3`.

## Visible behavior and limitations

- Layout, spacing, colors, artwork, native keyboard, accessibility and Settings design are preserved. The six approved UI states and large-text case remain in the regression suite.
- Original submitted text now appears immediately in RAM, including when acknowledgement is lost. A positively rejected pre-acceptance request removes that provisional row. Relaunch/recreated display never reconstructs the old user body; only an outstanding operation’s available complete response may be shown.
- Verified completion without complete text says **“Request finished. The original response is unavailable.”** Uncertain evidence says **“Outcome uncertain. This request may still complete. Do not resend it.”** Neither confirms a calendar write or other external side effect.
- This remains a local synthetic preview. Active-ID persistence/native session continuation (T4.1), New Chat during outstanding work and independent old-operation notices (T4.2), backend history cleanup (T11.1), native adapter/runtime safety and deployment remain later tasks. Pending/running/uncertain work still disables New Chat under the accepted T3.1 temporary limitation.
- Native complete-response delivery, expected-session guard behavior, durable API status and native recovery remain outstanding runtime obligations in the approved tasks. No Gate 1 reopening or native-history research occurred. No material architectural/security blocker or design deviation was identified.

The owner subsequently approved both slices and closed T5.1. This acceptance does not pass native/runtime verification.
