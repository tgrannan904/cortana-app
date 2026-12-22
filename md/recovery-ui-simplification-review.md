# Recovery UI simplification

Status: owner-approved direction; implementation and local verification complete (2026-12-22). Stopped for owner visual/device review; implementation acceptance remains pending. No T12.1, production contact, staging, commit or push.

## Resulting interface

The app keeps the conversational display and automatic recovery while removing persistent unresolved-request banners, counters, manual status buttons (including New Chat status), expandable request-management notices and standalone Completed labels. Pending connected replies use a simple Thinking indicator. Complete replies retain their original safe rendering.

When evidence cannot confirm an operation, one native contextual alert says:

> I couldn't confirm your request. If you asked me to make a change, please verify it before trying again.

OK acknowledges the currently unacknowledged uncertain operations together. No operation list or count is shown. An acknowledged operation does not warn again after polling, foregrounding or relaunch. A separately intended request can produce a new warning. Known older outcomes reconcile silently; old replies never become messages in a new chat. Verified current-chat completion without a complete response remains distinct and may explain that the original response is unavailable. Turn completion does not claim a calendar/knowledge effect succeeded.

## Safety and persistence

- The existing protected `requests.json` adds only an optional `warningAcknowledged` Boolean to each scoped original request marker. Legacy records without it remain readable and unacknowledged. Original UUID, owner scope and conversation association remain intact. The existing protected `active.json` adds the same optional flag to an unresolved creation intent. Neither file stores warning text, transcripts, drafts or responses.
- Acknowledgement writes must succeed before the warning is removed. Failure leaves the original record and warning available. Acknowledgement is not cancellation, completion, failure, resubmission permission or marker cleanup.
- Automatic foreground-only reconciliation remains bounded, authenticated and read-only. It now also checks ambiguous New Chat automatically under its original creation identity. No retry/resend/reset action is exposed. Existing per-session send blocking and New Chat outstanding-work confirmation remain enforced.
- Status lookups may finish while acknowledgement is being saved. Acceptance compares original operation identity/target fields, excluding the presentation flag, so acknowledgement cannot discard a verified result or change its target.
- Credential removal/authentication failure still clears private display/warnings and blocks late private results while retaining safety metadata. Keychain, device file protection, privacy shield, Markdown/link policy, artwork, dependencies and project/signing settings are unchanged.

## TDD and verification

The existing signed iPhone 17 Pro simulator (`7DDBD546-EDA3-409A-844E-CAA646927383`, iOS 26.3.1 / 23D8133, arm64) uses `CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=-`. This is ad-hoc simulator signing, not physical-device acceptance.

| Step | Observed result | Artifact under `/private/tmp` |
| --- | --- | --- |
| Initial RED | 8 failed, 0 passed: acknowledgement durability/current and creation warnings, old completion notices and removed controls | `cortana-simple-recovery-red.xcresult` |
| First GREEN | 72 passed, zero failures/skips: all model tests plus two new UI tests | `cortana-simple-recovery-green.xcresult` |
| Creation race RED | 1 failed, 1 passed: acknowledgement during lookup rejected verified creation; acknowledgement-write failure preserved the warning | `cortana-simple-recovery-race-red.xcresult` |
| First full regression | 100 passed, zero failed/skipped, including the creation-race correction | `cortana-simple-recovery-verified.xcresult` |
| Obsolete instruction RED | 1 failed: cleanup failure still directed the owner to Check status | `cortana-simple-recovery-copy-red.xcresult` |
| Final full regression/refactor | **72 unit + 28 UI = 100 passed**, zero failed/skipped, including the wording correction and all retained lifecycle/privacy/rendering tests | `cortana-simple-recovery-final.xcresult`, matching `.log` |
| Final signed Release | **Build succeeded**; strict signature verification passed; all seven Debug fixture/launch keys absent; AppIcon present | `cortana-simple-recovery-release-final.log`; `cortana-simple-recovery-release/Build/Products/Release-iphonesimulator/Cortana.app` |

Final verification uses the completed app/test source; no app or test source changed afterward. Git whitespace checks passed and the index remains empty. No backend code changed, so the previously accepted backend suites were not rerun or relabeled as native evidence. xcresulttool needed an outside-sandbox retry to write its local report cache during final export; the signed test command itself exited successfully and the result bundle independently records 100 passes.

Reproduce the final signed regression with a fresh result-bundle path:

```sh
xcodebuild -quiet -project ios/Cortana.xcodeproj -scheme Cortana \
  -destination 'platform=iOS Simulator,id=7DDBD546-EDA3-409A-844E-CAA646927383' \
  -derivedDataPath /private/tmp/cortana-recovery-ui-derived \
  -resultBundlePath /private/tmp/cortana-simple-recovery-review-rerun.xcresult \
  CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 90 test
```

The initial focused RED command used `-only-testing:CortanaTests/RecoveryPresentationTests -only-testing:CortanaUITests/RecoveryPresentationUITests`. First GREEN selected all `CortanaTests` plus those two UI tests. The race RED selected the two New Chat acknowledgement boundary tests; the copy RED selected `CurrentResponseTests/testVerifiedCompletionSurvivesRecoveryCleanupFailureWithoutClaimingUncertainty`. Matching `.log` files accompany every result-bundle stem. Release uses the same project/scheme/destination/signing flags with `-configuration Release -derivedDataPath /private/tmp/cortana-simple-recovery-release build` instead of test arguments.

The prior compact-notification tests were migrated to contextual warning acknowledgement and retained New Chat confirmation/no-replay/no-cross-chat assertions. Existing model tests continue checking independent outstanding identities, late results, response availability versus uncertainty, metadata cleanup failure and credential/privacy boundaries. Historical screenshots/reviews remain evidence of their earlier source only.

## Final screenshots

Six unedited PNGs were exported from the final passing bundle to `design/screenshots/recovery-simplified/`. The conversational layout, warning, acknowledged relaunch, New Chat confirmation, dark appearance and large-text states are available for owner review. This does not replace physical-iPhone acceptance.

| State | Screenshot |
| --- | --- |
| Exact contextual warning | [Warning](../design/screenshots/recovery-simplified/contextual-warning.png) |
| Relaunch after acknowledgement; no banner | [Acknowledged relaunch](../design/screenshots/recovery-simplified/acknowledged-relaunch.png) |
| Outstanding work still requires New Chat confirmation | [Confirmation](../design/screenshots/recovery-simplified/outstanding-new-chat-confirmation.png) |
| Successful reply without Completed/status controls | [Clean reply](../design/screenshots/recovery-simplified/clean-successful-reply.png) |
| Dark appearance | [Dark](../design/screenshots/recovery-simplified/after-dark-appearance.png) |
| Large text | [Large text](../design/screenshots/recovery-simplified/after-large-text.png) |

## Owner walkthrough

Run the Cortana scheme on the existing iPhone/team from Xcode. The normal build remains a local synthetic preview with no native Cortana/API connection.

1. Start New Chat and send synthetic text. The full reply should appear without a Completed label, counter or status control. Check Settings, Markdown, dark appearance, large text and app-switcher privacy as before.
2. If a request becomes unconfirmable (for example, process termination loses the preview provider's RAM result), read the single contextual warning and tap OK. Relaunch again: that same warning should stay acknowledged, with no persistent banner. The original request remains protected; the active chat cannot resend over unresolved work.
3. Select New Chat while work remains outstanding. The may-still-complete confirmation must still appear; Cancel preserves the current binding, and confirmation starts a fresh local preview without inserting old replies.

Preview result loss is synthetic, not evidence about native runtime recovery. T12–T15 remain unstarted/unverified where previously recorded. No execution history or new infrastructure was added.
