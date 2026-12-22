# T3.1 single-chat shell — owner review

Status: **T3.1 owner-approved following visual review, 2026-12-21.** The owner accepts the current UI and documented temporary limitations. This approval does not claim a newly reported physical-iPhone test result or production acceptance. The implementation record below preserves the original T3.1 stop point; D2.1 was subsequently authorized separately for documentation only. No OpenClaw/Lume access, configuration changes, staging, commits or pushes occurred during T3.1.

## Result and review images

The SwiftUI shell uses the approved [six-state visual reference](../design/Cortana-V1.png): one chat, compact original artwork/header actions, teal user bubbles, assistant cards, large empty-state artwork, Good Morning above the composer, and native Settings presentation. History tabs, conversation selection, titles and archive/restore controls are absent from this shell. Existing Markdown/link, Keychain, privacy-cover and request-identity safeguards remain.

| Screenshot | What it demonstrates |
|---|---|
| [Before](../design/screenshots/t3-1/before-chat.png) | Previous populated shell and tab navigation, captured before source changes |
| [After: empty conversation](../design/screenshots/t3-1/after-empty.png) | Original artwork, neutral greeting and bottom composer |
| [After: active chat](../design/screenshots/t3-1/after-active-chat.png) | User bubbles, Markdown assistant cards and follow-up layout |
| [After: calendar response](../design/screenshots/t3-1/after-calendar-response.png) | Synthetic schedule rendered by the existing safe Markdown component |
| [After: Settings sheet](../design/screenshots/t3-1/after-settings-sheet.png) | Native sheet, credentials access, system appearance and truthful privacy/preview information |
| [After: dark appearance](../design/screenshots/t3-1/after-dark-appearance.png) | Semantic navy/teal palette and readable cards |
| [After: keyboard open](../design/screenshots/t3-1/after-keyboard-open.png) | Actual iOS keyboard; visible editor and send action above it |
| [Additional: largest accessibility text](../design/screenshots/t3-1/after-large-text.png) | Reflowed header, wrapping Good Morning text and scrolling welcome content |

All after images are unedited XCTest simulator screenshots, not mockup crops. Synthetic conversation/calendar text is injected by the UI-test target only. Normal launch starts with an empty local preview and no runtime sample-message seed. Simulator status-bar values were standardized for capture using the native simulator command, not drawn in the app. No fake phone frame, keyboard, status bar or home indicator is implemented.

The artwork asset is byte-identical to `assets/cortana_main.png` (SHA-256 `d913b9d9ebf8f08501dcbb07ae348f1d87bd369fed0e05643fe66547e6c72ce3`). The existing supplied Home Screen icon is preserved.

## Acceptance and boundaries

- Single visible chat with accessible New Chat and Settings header actions; no history selector or obsolete conversation controls.
- Shared native composer and welcome components; semantic text sizes, scrollable content, adaptive header, safe areas and actual keyboard avoidance. Icon glyphs remain within 44-point action targets at accessibility sizes; text continues to scale.
- Existing secure credential replacement/removal remains behind Settings → Credentials → Manage. Stored values are never shown. Removing a local credential pauses access and clears private display while retaining recovery markers; it does not claim server revocation.
- Existing app-switcher privacy cover and safe Markdown/link confirmation remain. No remote images, embedded execution or automatic link loading was introduced.
- The shell does not request historical messages on ordinary entry/foreground resume. Existing known-request recovery still executes independently of that initial display read. Tests prove an unknown pending identity remains retained and blocks a new submission.
- The current mock completion path still uses its existing message transport to display the current synthetic reply. Legacy history model/transport code remains for the separate T5.1 task; it is not a new transcript store or the future native current-response contract.

### Deliberate differences and incomplete later-task behavior

1. The empty greeting is “How can I help?” / “Your personal assistant.” It does not hardcode the owner's name, time of day or a sample conversation.
2. Settings uses actual iOS sheet/Form/navigation styling. Sheet corners, Done-button styling, keyboard/status-bar appearance and line wrapping vary with the OS/device. Appearance reports the existing system setting; no additional appearance preference was invented. Version uses actual bundle metadata or “Development preview”, rather than a fabricated 1.0.
3. Calendar content uses the existing generic Markdown renderer; it does not create the mockup's custom calendar row widget or parse agent prose into events. This preserves text-only rendering and avoids speculative calendar UI/data contracts.
4. This remains an offline mock preview, explicitly labelled “Local preview”. New Chat must be tapped to create its first local preview chat. Native session continuation/relaunch persistence and production response delivery are later tasks, not demonstrated here.
5. **New Chat is temporarily disabled while preview work is outstanding or uncertain.** This prevents the shell change from discarding tracking before T4.2 implements the approved confirmation, independent tracking and lightweight outcome notice. The final V1 requirement to allow New Chat during work is unchanged and is not marked complete.
6. Larger text deliberately reflows the header and may require scrolling. It takes precedence over exact screenshot coordinates.

## TDD and verification evidence

Result bundles/logs live under `/private/tmp/`; these may disappear after system cleanup. This record preserves the outcomes. No production data was used.

| Stage | Evidence and outcome |
|---|---|
| Tooling attempt, not RED | `cortana-t31-red.xcresult`: unsigned-host/framework copy failure before tests; not counted as behavioral evidence |
| UI RED | `cortana-t31-red-signed.xcresult`: 3 executed / 3 failed / 0 skipped against the prior shell — existing tab bar, missing Settings sheet action and unsafe New Chat availability |
| Model RED | `cortana-t31-model-red.xcresult`: 2 executed / 2 failed / 0 skipped — unwanted history reads during empty-display resume, including recovery of an unknown pending marker |
| Focused implementation | `cortana-t31-focused-green.xcresult`: 4 passed / 1 failed; corrected native row accessibility and query semantics |
| First full regression | `cortana-t31-green.xcresult`: 64 passed / 1 failed / 0 skipped; the remaining failure queried a native LabeledContent value as a separate StaticText |
| GREEN | `cortana-t31-green2.xcresult`: 65 passed / 0 failed / 0 skipped after adding explicit accessible Server label/value and asserting those semantics |
| Refactor and visual correction | Shared header identity/actions; removed an unnecessary fixture force unwrap. Largest-text screenshot exposed oversized symbols/truncated Good Morning; kept readable text scaling, wrapped its label and reflowed header actions |
| Post-refactor regression | `cortana-t31-final.xcresult`: 65 passed / 0 failed / 0 skipped, including all six screenshots and largest-text layout |
| Screenshot diagnostic | Apparent missing white text in the image preview was disproved by PNG pixel inspection. Two focused diagnostic runs failed because their new crop check used UIImage point dimensions rather than CGImage pixel dimensions, not because of a product regression. Explicit-color/selection-removal experiments were reverted; original user text selection remains |
| Final regression with corrected pixel assertion | `cortana-t31-verified.xcresult`: **65 passed / 0 failed / 0 skipped** (48 unit + 17 UI), including active/dark/keyboard white-glyph checks; command exited 0 |
| Release | Final ad-hoc-signed Release simulator build exited 0; no fixture/startup test keys in the compiled executable |

The final suite covers model/recovery boundaries, ordering/deduplication, unknown/outstanding identities, safe errors, credential storage/removal and late-response guards, privacy lifecycle, Markdown/unsafe links, revised shell/composer/navigation, six visual states, native keyboard avoidance and largest accessibility text. Screenshot checks also require visible white user-text glyphs in active, dark and keyboard-open states, using actual screenshot pixel coordinates. Historical archive/reopen UI cases were replaced with current-shell behavior; applicable legacy model and security tests remain. No backend behavior changed, so unrelated server/native suites were not rerun.

Build/test environment: iPhone 17 Pro simulator, iOS 26.3.1 (23D8133), arm64. Existing deployment target 26.2, developer team and bundle identifier remain unchanged. Physical installation/testing of this revision has not been performed by the agent.

### Reproduce final checks

Run from the repository root; use a fresh result-bundle path if repeating:

```sh
xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana \
  -destination 'platform=iOS Simulator,id=7DDBD546-EDA3-409A-844E-CAA646927383' \
  -derivedDataPath /private/tmp/cortana-t31-derived \
  -resultBundlePath /private/tmp/cortana-t31-verified.xcresult \
  CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 90 test

xcrun xcresulttool get test-results summary \
  --path /private/tmp/cortana-t31-verified.xcresult

xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana \
  -configuration Release \
  -destination 'platform=iOS Simulator,id=7DDBD546-EDA3-409A-844E-CAA646927383' \
  -derivedDataPath /private/tmp/cortana-t31-release \
  CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- build
```

Ad-hoc signing applies to local simulator artifacts only; it does not change device signing or weaken Keychain protection. Debug UI tests use a separate test Keychain service and request-marker directory. The `--ui-testing` startup branch and fixture environment keys are excluded from Release.

## Physical iPhone walkthrough

1. Open `ios/Cortana.xcodeproj` in Xcode. Choose **Cortana** and your connected iPhone. Keep the existing team/signing and bundle settings; use an iPhone running iOS 26.2 or newer. Run normally with Product → Run. Do not add UI-test arguments/environment variables to the normal Run action. Prior owner-approved signing/setup remains applicable; this revision does not require production enrollment.
2. Confirm the original diamond Home Screen icon, empty greeting, two header actions and absence of History tabs. Tap **New Chat**, type a harmless test message and send. Expect the explicitly synthetic preview reply, not live Cortana. Try **Good Morning** after completion; it follows the same mock execution path.
3. Open/dismiss Settings by Done and by the native sheet gesture. Inspect Credentials → Manage and secure entry without supplying a real Gateway/alarm secret or altering an existing stored credential. No credential is needed for this offline preview.
4. Check light/dark system appearance, larger accessibility text, portrait/landscape and the actual keyboard. Confirm all messages scroll, controls remain reachable and typed content is readable. Switch apps/lock/unlock: display should remain while the process survives, and the app switcher should conceal its contents.
5. Force quit and relaunch: expect an empty local preview. Continuing the native session across relaunch is a later lifecycle task and cannot be verified against this mock. Do not interpret this preview as live execution-safety acceptance.
6. To reproduce **all six** synthetic review states on the phone, select the connected iPhone and run `VisualReferenceUITests` from Xcode's Test navigator. It injects synthetic chat/calendar fixtures into Debug only and uses isolated test credentials/markers. Open its screenshot attachments in the test report. Normal manual messages intentionally do not generate the sample schedule.

Review requested: visual fidelity and physical usability, including the documented deviations. No approval of a screenshot or local test constitutes Gate 3, native-adapter or production acceptance. Stop after this review; D2.1 and later tasks require their own authorization.
