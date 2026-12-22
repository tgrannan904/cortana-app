# T4.1 / T4.2 owner review

Recovery presentation in this historical review is superseded by the owner-approved [recovery UI simplification](recovery-ui-simplification-review.md). Its test results remain evidence for the earlier source.

Status: implemented sequentially and locally verified; awaiting the single owner visual review and physical-iPhone testing. **Not yet owner-approved.** T9.1 and T10.1 were approved by the owner before this work. T12.1 remains unstarted. No OpenClaw/Lume access, production change, staging, commit or push.

## Implemented behavior

- The app saves its scoped opaque active identifier, resumes that binding on launch, and starts with an empty display. A subtle “Continuing your conversation” label explains retained context. Ordinary foreground/background transitions keep the same in-memory chat. There is no timer reset or transcript reload.
- Stored context is checked before allowing sends. Unavailable context disables sending, explains the problem and requires explicit New Chat confirmation. No replacement happens on launch or a failed validation. The existing local synthetic transport implements validation; native enforcement remains future adapter work.
- New Chat has its own UUID, saved before dispatch. Only a matching verified creation result changes the active binding. Lost acknowledgement retains that exact intent and permits status lookup only; neither relaunch nor “Check New Chat status” resubmits it. A local storage failure prevents dispatch.
- New Chat is available during pending/running/uncertain work. Its native confirmation says earlier work is not canceled, may complete and will be reported separately. Cancel keeps the chat and request intact. Switching clears old display content while retaining outstanding request associations.
- Outstanding operations are tracked independently. Foreground status checks cover current and older requests, including after relaunch. Old replies become generic, dismissible in-app notices, never new-chat message rows. Dismissing uncertainty does not remove its tracking. A later verified outcome can show a new notice. No history, execution-list screen, OS push or background worker was added.
- Complete connected replies still render their complete ordered parts. Missing/incomplete response content is never substituted for a full reply. Verified completion without text says “Request finished. The original response is unavailable.” Missing evidence says “Outcome uncertain. This request may still complete. Do not resend it.” Failure has distinct wording. These statements describe the turn, not confirmation of a calendar/knowledge change.
- Credential removal/authentication failure clears active and retired private display/notices, stops access, and preserves required non-content recovery metadata. Late replies cannot repopulate private content. Atomic file writes continue to request complete device file protection.

## Persistence and implementation scope

| Storage | Fields and purpose |
| --- | --- |
| `Cortana/active.json` | Local-preview scope (`local-preview-owner-v1`) and opaque active conversation ID. Only while New Chat is unresolved: creation UUID, previous opaque ID and outstanding-work acknowledgement, for status-only recovery and duplicate prevention. |
| Existing `Cortana/requests.json` | Scope, original message UUID and original opaque conversation ID for each outstanding request. No message body, digest, response, draft, display or notice content. |
| Existing Keychain | Credential storage/protection is unchanged. |
| Existing API database | Prior approved T9/T10 execution/creation status and dedup facts are unchanged; this task does not add a database or alter backend storage. |

The runtime map retains the active chat plus outstanding operations only. Terminal retired states are discarded after notification/marker cleanup. Notice bodies and dismissals live only in RAM. Polling ownership moved from the individual chat view to the shell so leaving the old view does not abandon status checks. Read-only checks are bounded and foreground-only; manual checks remain available. No automatic submission/retry of uncertain requests.

## TDD and verification

Evidence bundles/logs are local `/private/tmp` artifacts; they are not committed fixtures. The signed runs use the existing iPhone 17 Pro simulator (`7DDBD546-EDA3-409A-844E-CAA646927383`), iOS 26.3.1 / 23D8133, arm64, with `CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=-` (ad-hoc simulator signing). Existing Xcode 26.3 / SDK 26.2 and the 26.2 deployment target are unchanged. This is not physical-device provisioning evidence.

| Step | Observed result | Artifact name |
| --- | --- | --- |
| T4.1 RED | 6 failed, 0 passed: persistence/resume/confirmation/intent-before-dispatch assertions | `cortana-t41-red.xcresult` |
| T4.1 first GREEN | 48 passed, 1 failed: simulator did not report device file-protection attributes | `cortana-t41-green.xcresult` |
| T4.1 startup race RED | 1 failed, 1 passed: early New Chat bypassed stored-context check; creation-ACK recovery passed | `cortana-t41-startup-red.xcresult` |
| T4.1 full signed regression before T4.2 | **68 passed (51 unit + 17 UI), 0 failed/skipped** | `cortana-t41-regression.xcresult` |
| T4.2 RED | 4 failed, 1 passed: switching/confirmation/independent recovery/notices absent; credential clearing already safe | `cortana-t42-red.xcresult` |
| T4.2 initial GREEN | **56 unit passed, 0 failed/skipped** | `cortana-t42-green.xcresult` |
| T4.2 failure-boundary RED | 7 passed, 1 failed: durable cleanup failure incorrectly obscured verified completion; late submit and dismissed-uncertainty recovery passed | `cortana-t42-hardening-red.xcresult` |
| Interrupted creation RED | 1 failed: restoring New Chat could prune the older request before restoring its marker | `cortana-t42-creation-red.xcresult` |
| Initial combined regression | 82 passed, 1 failed: all 23 UI tests passed; the interrupted-creation test still failed in that earlier source snapshot | `cortana-t4142-final.xcresult` |
| Final refactor/full signed regression | **60 unit + 23 UI = 83 passed, 0 failed/skipped** | `cortana-t4142-verified.xcresult` |
| Final signed Release simulator build | **Succeeded**; `codesign --verify --deep --strict` passed; AppIcon present; all seven UI-test launch/fixture keys absent from executable | `cortana-t4142-release-verified.log`, `cortana-t4142-release/Build/Products/Release-iphonesimulator/Cortana.app` |

The fixes preserve known completion when local marker cleanup fails (sending stays blocked until cleanup), and restore original markers before applying a recovered creation. No retained safety assertions were deleted. The old temporary “New Chat disabled” UI assertion was migrated to enabled + confirmation + Cancel preserves current work.

Simulator file-protection metadata may be absent: that assertion permits absent attributes only on Simulator; the physical-device branch still requires `.complete`. This does not attest real device encryption/lock behavior.

The initial combined run built before the final marker-restoration correction. It is retained as failure evidence, not a passing result. Final verification uses the corrected/refactored source; no app source changed afterward. Local `.log` names match their result-bundle stems.

Final screenshots were exported to `/private/tmp/cortana-t4142-screenshots` and copied without editing to `design/screenshots/t4-1-t4-2/`. Native AppKit compared the six approved T3.1 states against `design/screenshots/t3-1/after-*.png`, excluding only the actual iOS status bar’s top 180 pixel rows. Five are **pixel-identical**; the empty screen differs only within the New Chat icon (x=892–949, y=262–319). The large-text screenshot also differs only within that icon (x=892–949, y=634–691). These interaction-rendering differences do not change layout/content. All original screenshot/accessibility assertions, including drawn user text, remain enabled. The new label, native confirmation and notices were visually inspected; the continuation caption’s drawn pixels were also checked in the exported PNG.

File-content tests assert the exact non-content JSON keys, owner scope isolation and original request identities. The end-of-run preview-container audit found only Metal shader files in `Library/Caches`, no transcript/HTTP cache; the final UI test had reset its metadata directory. This is a bounded local audit, not a forensic erasure or physical-device protection guarantee. Backend hashes match the task-start snapshot. No new dependency, permission, transport cache, transcript storage or network call was introduced.

Reproduce the full signed regression using a fresh result-bundle path:

```sh
xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana \
  -destination 'platform=iOS Simulator,id=7DDBD546-EDA3-409A-844E-CAA646927383' \
  -derivedDataPath /private/tmp/cortana-t4142-derived \
  -resultBundlePath /private/tmp/cortana-t4142-review-rerun.xcresult \
  CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 90 test
```

Release uses the same project/scheme/destination/signing flags, `-configuration Release`, `-derivedDataPath /private/tmp/cortana-t4142-release`, and `build` instead of test arguments. Existing development team/provisioning settings are unchanged.

## Screenshots for owner review

| State | Passing-run screenshot |
| --- | --- |
| Relaunch, empty display, existing context indication | [Continuing conversation](../design/screenshots/t4-1-t4-2/continuing-empty.png) |
| Unavailable session, sending disabled | [Unavailable session](../design/screenshots/t4-1-t4-2/session-unavailable.png) |
| Native New Chat confirmation during outstanding work | [Confirmation](../design/screenshots/t4-1-t4-2/outstanding-confirmation.png) |
| Previous turn completed, separate notice | [Completed](../design/screenshots/t4-1-t4-2/previous-completed.png) |
| Verified completion, original response unavailable | [Response unavailable](../design/screenshots/t4-1-t4-2/previous-unavailable.png) |
| Known failed turn | [Failed](../design/screenshots/t4-1-t4-2/previous-failed.png) |
| Uncertain older operation, tracking retained | [Uncertain](../design/screenshots/t4-1-t4-2/previous-uncertain.png) |
| Interrupted current request after process relaunch | [Interrupted request](../design/screenshots/t4-1-t4-2/interrupted-uncertain.png) |

## Files changed

Relative to the task-start snapshot (not Git HEAD, which includes earlier approved work): **18 iOS source/test files; 896 lines added, 116 removed, net +780 lines.** No files were deleted.

- `Cortana/ActiveConversationStore.swift` (+31/−0).
- `Cortana/AppTransport.swift` (+25/−6).
- `Cortana/ChatState.swift` (+30/−9).
- `Cortana/ChatTypes.swift` (+20/−0).
- `Cortana/ChatView.swift` (+2/−29).
- `Cortana/CortanaApp.swift` (+14/−6).
- `Cortana/RequestRecoveryStore.swift` (+2/−0).
- `Cortana/ShellModel.swift` (+180/−16).
- `Cortana/ShellView.swift` (+68/−20).
- `CortanaTests/ActiveLifecycleTests.swift` (+143/−0).
- `CortanaTests/ChatStateTests.swift` (+5/−2).
- `CortanaTests/CredentialTests.swift` (+8/−6).
- `CortanaTests/CurrentResponseTests.swift` (+20/−3).
- `CortanaTests/OutstandingOperationTests.swift` (+202/−0).
- `CortanaTests/RequestIdentityTests.swift` (+8/−8).
- `CortanaTests/ShellTests.swift` (+9/−10).
- `CortanaUITests/LifecycleUITests.swift` (+124/−0).
- `CortanaUITests/SingleChatUITests.swift` (+5/−1).

Documentation: this review, `PLAN.md`, `development.md`, the prior T9/T10 approval/status record and root `AGENTS.md`. Eight new PNG screenshots accompany the review. The backend, Xcode project/signing, credential store, privacy/access coordinator, Markdown/link policy, theme, Settings and original artwork are unchanged from the task-start snapshot. Original/bundled artwork retains SHA-256 `d913b9d9ebf8f08501dcbb07ae348f1d87bd369fed0e05643fe66547e6c72ce3`. Git index remains empty; nothing was committed or pushed.

## Physical iPhone testing

1. Open `ios/Cortana.xcodeproj`, select the existing Cortana scheme and your connected iPhone, keep the existing development team, and Run from Xcode. Use the normal app startup, without UI-testing launch arguments. This build remains a **local synthetic preview**; no real calendar or other production action is performed.
2. Tap New Chat, send synthetic text and wait for the reply. Switch to another app, return, then lock/unlock: the same displayed messages should remain while the app process survives. Check that the app switcher obscures private content.
3. Force-quit Cortana, relaunch: the display should be empty with “Continuing your conversation.” Send a synthetic follow-up. Model/storage tests verify the same opaque binding; the preview cannot establish native Cortana context continuity.
4. Send a message and promptly tap New Chat. Cancel once: the old display/request should remain. Repeat and confirm: a fresh empty chat appears, and the previous turn reports through a separate notice without inserting its reply into this chat. Try overlapping requests in consecutive chats.
5. Open Settings, use credential Save/Remove with a disposable local test value, and remove it during work. Private display/notices should clear and access pause; saving a replacement permits status recovery without resubmission. No real server token is needed for this local preview.
6. Check large text, dark mode, composer/keyboard, Markdown and HTTPS destination confirmation. Compare the screenshot states linked below against the phone. The original diamond artwork and approved core layout should remain.
7. Unavailable-session, uncertain/failure and unavailable-response injection is test-target/Debug UI-test only. Run `LifecycleUITests` with a physical-device test destination if desired rather than adding these switches to normal app usage. Real device file-protection/lock behavior and provisioning remain physical checks.

## Limits and review boundary

- The normal app still uses the local synthetic provider. It seeds its in-memory known-ID fixture from the saved opaque ID; that demonstrates client lifecycle, not native session existence. Synthetic execution status disappears with the app process and is honestly shown as uncertain on recovery. No native session is created, resumed, modified or deleted here.
- The local scope is fixed to the preview. T14 live wiring must bind storage to the configured server/fixed owner; no server selector or multi-owner feature was introduced.
- Actual HTTP/native adapter wiring, supported backend expected-session enforcement, complete native response delivery, durable server recovery and production acceptance remain existing T12–T15 tasks. Existing server guarantees are not inferred from iOS fake success. Gate 1 remains closed with accepted limitations; historical Gate 2/B remains retired, not passed.
- If a New Chat outcome cannot be resolved, creating another chat is blocked while its original identity remains tracked. This is intentional duplicate safety, not an invitation to retry.
- Notices are foreground, in-memory UI. They do not constitute durable notification content or an execution archive. Some interrupted executions may remain inconclusive; no automatic replay is offered.
- New presentation consists of the continuation/unavailable labels, native confirmation, compact status notices and status-check controls. The approved header, artwork, message cards, composer, Settings, Markdown and privacy protections are preserved.

Stop for owner visual review and physical-iPhone testing before the next task.
