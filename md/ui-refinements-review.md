# UI refinements and synthetic recovery investigation

Recovery presentation in this historical review is superseded by the owner-approved [recovery UI simplification](recovery-ui-simplification-review.md). Its test results remain evidence for the earlier source.

Status: local implementation and signed simulator verification complete; owner visual/device review pending. The interrupted session was resumed at the owner's request. This is a follow-up to T4.1/T4.2 physical testing. It does not approve or begin T12.1. No production, OpenClaw/Lume access, staging, commit or push.

## Why the uncertain warning appears on opening

The current iPhone app uses `MockAppTransport` inside its own process, including in the normal Release startup. It is not connected to the separate API service or Cortana. The mock keeps executions, results and poll progress in RAM. Process termination discards them. The scoped active ID and original outstanding request markers are intentionally stored on disk and survive.

On relaunch the app seeds the mock with the active opaque ID only. It does not recreate execution records. A status lookup for an earlier request therefore returns no evidence. Recovery correctly treats that as **uncertain**, retains the original UUID/target association and does not resubmit. An old-conversation marker produces a previous-request notice; a marker in the still-active conversation produces a recovered-current-request warning. Installing a new build over existing app data can produce the same combination of fresh mock RAM and retained markers.

A new test reproduces the exact boundary using a fresh mock and retained metadata: uncertainty appears, the original marker survives status checks/dismissal, and the fresh provider has **zero submissions**. Existing process-termination UI tests additionally exercise real app termination/relaunch. This confirms a plausible/expected explanation for the reported phone behavior; it does not identify the exact phone request or prove which event terminated that process. Ordinary foregrounding with a surviving process does not itself reset the mock.

No real calendar/knowledge action runs in this preview. The UI does not special-case missing synthetic evidence as success or failure, clear old markers, persist fake transcripts/results or offer automatic replay. The production rule remains unchanged: missing evidence is uncertain, and verified turn completion is not proof of a specific external effect. The existing API database/native recovery tasks remain outstanding.

## Requested UI behavior

- Outstanding request notices start compact and expand on tap. Unresolved previous requests use “1 previous request unresolved.” (with plural counts). Known outcomes use an update summary instead of implying uncertainty. The complete existing warning and **Check Status** remain available when expanded.
- An unresolved active-chat request restored after process termination also uses the compact notice. Expanding reveals the original warning and Check Status; dismissing leaves sending blocked and New Chat confirmation intact. Errors after a new submission retain their existing presentation.
- Dismissal hides presentation only. Required tracking, original request identities, polling, duplicate prevention and New Chat confirmation remain intact. A changed outcome can notify again. Notifications are in memory only; dismissal may reset on process relaunch.
- The welcome title uses local device time: **Good morning, Travis.** from 05:00 to 11:59; **Good afternoon, Travis.** from 12:00 to 16:59; **Good evening, Travis.** from 17:00 to 04:59. Subtitle: **How can I help?** The local calendar/time zone is used, refreshed each minute while visible. No profile setting, server dependency or scheduling feature. The existing Good Morning request action is unchanged.
- The subtle continuation indicator remains until the first valid new message is dispatched in that display. A display-only latch prevents it from returning if a definitively rejected turn removes its provisional row. Invalid input or failure to save recovery metadata does not count as submission. Relaunch resets only this RAM presentation flag.

## Evidence

Use the existing signed iPhone 17 Pro simulator, iOS 26.3.1 / 23D8133, UDID `7DDBD546-EDA3-409A-844E-CAA646927383`. Xcode/project/signing settings are unchanged. Tests use `CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=-` (ad-hoc simulator signing).

| Step | Observed result | Local artifact in `/private/tmp` |
| --- | --- | --- |
| Initial RED | **4 failed, 1 passed**: greeting/continuation/compact UI fail; fresh-mock recovery reproduction already passes | `cortana-refinements-red.xcresult` |
| Focused GREEN | **5 passed, 0 failed/skipped** | `cortana-refinements-green.xcresult` |
| Notification identity RED | **1 failed**: current request incorrectly included in previous-notification identity | `cortana-refinements-identity-red.xcresult` |

| Original final regression | **89 passed**, zero failed/skipped; earlier saved source, before restored-current notice addition | `cortana-refinements-final.xcresult` |
| Restored-current notice RED | **1 failed**: saved UI test could not find compact restored-active-request presentation | `cortana-recovery-current-red.xcresult` |
| Completed full regression | **64 unit + 26 UI = 90 passed**, zero failed/skipped, including the restored-current RED case and migrated relaunch warning assertion | `cortana-recovery-verified.xcresult`, matching `.log` |
| Final signed Release | **Build succeeded**; `codesign --verify --deep --strict` passed; seven Debug launch/fixture keys absent from executable | `cortana-recovery-release.log`; app under `cortana-refinements-resumed-release/Build/Products/Release-iphonesimulator/` |

The initial sandboxed recovery run failed to access CoreSimulator. A duplicate recovery run was stopped while checking apparent concurrent activity; neither is passing evidence. The focused RED run also emitted an Xcode framework-copy diagnostic, but its result bundle records the expected behavioral assertion failure. The final regression exited successfully and its result bundle independently records all 90 passing tests. No app source changed afterward. Backend checks were not repeated because this follow-up changes no backend code.

Reproduce the full regression using a fresh result-bundle path:

```sh
xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana \
  -destination 'platform=iOS Simulator,id=7DDBD546-EDA3-409A-844E-CAA646927383' \
  -derivedDataPath /private/tmp/cortana-recovery-ui-derived \
  -resultBundlePath /private/tmp/cortana-recovery-review-rerun.xcresult \
  CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 90 test
```

Release uses the same project/scheme/destination/signing flags, `-configuration Release`, `-derivedDataPath /private/tmp/cortana-refinements-resumed-release`, and `build` instead of test arguments. Existing project/team settings are unchanged.

Seven unedited screenshots were exported from the passing bundle into `design/screenshots/ui-refinements/`. The greeting and expanded restored-request screens were visually inspected; physical-device acceptance remains pending.

| State | Screenshot |
| --- | --- |
| Local-time welcome | [Greeting](../design/screenshots/ui-refinements/personalized-greeting.png) |
| Previous chat, compact / expanded | [Compact](../design/screenshots/ui-refinements/notification-compact.png), [expanded](../design/screenshots/ui-refinements/notification-expanded.png) |
| Restored active request, compact / expanded | [Compact](../design/screenshots/ui-refinements/restored-request-compact.png), [expanded](../design/screenshots/ui-refinements/restored-request-expanded.png) |
| Continuation before / after submission | [Before](../design/screenshots/ui-refinements/continuing-before-send.png), [after](../design/screenshots/ui-refinements/continuing-after-send.png) |

## Review on the iPhone

Install/run the updated Cortana scheme from Xcode using the existing device/team. This remains the local preview. Check the personalized greeting, the unchanged artwork/header/composer, and the continuation indicator before/after a new submission. With retained unresolved work, tap the compact notification to read the full warning and Check Status. Dismiss it, then try New Chat: outstanding work must still require confirmation. Force-quit/relaunch: retained mock requests may correctly remain uncertain, and dismissed presentation may return; do not clear app data as a recovery “fix.” Check large text, dark appearance, app-switcher privacy and credential removal as before.

The title text and compact notification are intentional refinements to the approved design. Existing auth, device credential/file protection, privacy shield, Markdown/link policy, non-content storage and production recovery safeguards remain mandatory. Owner visual/device acceptance is pending.
