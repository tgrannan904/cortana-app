# C3 review — T4–T7 complete

Status: accepted by the owner after completing the physical-iPhone walkthrough; stopped before T8. Final signed simulator regression: **53/53 tests pass (46 unit + 7 UI), no skips**. Final signed Release simulator build succeeds.

T3 physical-iPhone installation/testing, signing, agreement resolution and visual approval are owner-confirmed. T4–T7 remain mock-only; no production access or changes are part of this increment. Each task used tests first and a local commit. The owner now explicitly authorizes committing this acceptance record and pushing the completed checkpoint to GitHub.

## T4 — complete

- RED: `cortana-t4-red.xcresult`, 9/9 new chat/recovery cases failed against unfinished signatures. Composer UI test also failed before wiring the view (`cortana-t4-ui-red.xcresult`).
- GREEN: in-memory execution progresses pending → running → completed; known failures and uncertainty are visible. Separate client instances recover from the same simulated server using the original request UUID, including delayed original acceptance after an unknown lookup.
- Safety regression: a new test exposed premature marker removal on identity conflict (`cortana-t4-conflict-red.xcresult`); the fix retains the marker and blocks resend. No conflict is treated as permission for a replacement request.
- Final regression: `cortana-t4-final.xcresult`, 23/23 tests pass, no skips. The test run builds the Debug simulator app and test targets. Replaced static chat view removed; small model/view/transport separation retained.
- Only request UUID, opaque conversation ID and fixed owner/server scope are written to an atomic file with complete file protection. No drafts, replies, content hashes, logs or transcript database are persisted. A storage failure prevents dispatch.
- Mock server state is in-process, not durable production storage. If the app process terminates, the fake server may reset; a retained marker then remains explicitly unresolved rather than triggering a fabricated reply or resubmission. Live durability remains a later gate.

All result bundles are local under `/private/tmp/`; they are not committed. Tests use synthetic data. T4–T7 are complete and C3 is owner-accepted; do not begin T8.

## T5 — complete

- RED: `cortana-t5-red.xcresult` (new pagination/metadata/client tests), then `cortana-t5-ui-red.xcresult` (archive UI before controls).
- GREEN: `cortana-t5-final.xcresult`, 32/32 tests pass, no skips; simulator Debug app/tests build successfully.
- Native Active/Archived filter, rename alert, archive/restore menus, restore-from-chat, and explicit page controls. Archive retains history and allows accepted work to finish; new sends are blocked until restore.
- Opaque mock cursors pin bounded snapshots and reject cross-conversation/filter reuse. The fake cursor cache expires and is bounded; live persistence remains out of scope here.
- Client history fetches recent pages first, merges unique IDs and presents ascending sequence order; this documented mock-contract refinement keeps a new completed reply visible without downloading every older page. Older history remains explicitly pageable.

## T6 — complete

- RED: `cortana-t6-red.xcresult` before the Markdown model/HTTPS policy, then `cortana-t6-ui-red.xcresult` before confirmed-link controls.
- Used the installed Foundation interface and a synthetic local parser probe to verify native table/list/code presentation intents. Native SwiftUI text/grid/scroll views render the result; no WebView, remote media component or URL-content-loading initializer exists.
- The tests caught image-labelled links flattened by Foundation; recognized linked-image destinations are made inert while all image resource attributes are removed. Raw HTML is literal text, never executable content.
- Text receives no actionable URL attributes. Valid HTTPS links have separate explicit controls, a native alert displaying the parsed hostname/full URL, and Open/Cancel actions. Only the confirmed URL reaches the system browser; no auth headers, appended private context, or credentials are provided.
- The UI test exposed a missing visible Cancel button in the system action sheet. Replaced it with an explicit native alert without weakening the test. The test cancels and makes no browser/network request.
- Final: `cortana-t6-final2.xcresult`, 40/40 tests pass, no skips; Debug simulator build verified. Input/URL, formatting, HTML/image, table, list and code cases are synthetic.

## T7 — complete

- RED: `cortana-t7-red.xcresult`, all 11 new credential/privacy cases failed before implementation; `cortana-t7-ui-red.xcresult` demonstrated missing credential and Good Morning controls before wiring.
- Signed unit regression: `cortana-t7-model-green.xcresult`, 46/46 pass. The unsigned simulator host could not access Keychain; normal ad-hoc simulator signing verified real Security framework storage/rotation/removal and the unlocked, device-only, non-syncing attributes. No access policy or storage protection was weakened.
- Manual credential UI uses SecureField and never displays a stored value. Saving is local storage, not proof of server authentication. Removal pauses preview access and clears registered private displays without deleting history or request identities; server revocation remains owner-managed.
- A late-list test demonstrated why responses need display-generation guards after access removal. Authentication failure also clears visible messages and stops further access/polling. Request markers remain scoped to the fixed owner/server, independent of credential rotation.
- A synchronous opaque UIWindow cover responds to native inactive/active notifications, protecting app-switcher snapshots without custom biometrics or locking. Lifecycle behavior is tested against a real local UIWindowScene.
- Startup integration exposed an observation feedback loop in the weak display registry. Marked non-UI bookkeeping `@ObservationIgnored`; bounded native startup/settings test passes. The stalled run was interrupted rather than recorded as passing.
- The credential UI test then exposed keyboard-obstructed tab navigation after editing. Explicit focus dismissal on save/remove fixed it; the unchanged removal/replacement test passes (`cortana-t7-credential-ui-fix.xcresult`).
- Good Morning is explicitly a preview and sends the synthetic conversational text through ordinary chat request tracking; there is no alarm endpoint, live write or briefing-job call. The actual live request still requires later verification.
- UI tests use an explicit Debug-only test configuration with isolated Keychain service and recovery directory. No owner enrollment value is read, reset or used by that test configuration; Release excludes it. Tests generate synthetic values at runtime.
- Static audit: app code has no live URLSession transport, WebView, remote-image loader, transcript cache, UserDefaults credential storage, content logging or production gateway/alarm configuration.

## Final C3 handoff

Final full signed regression `cortana-c3-verified.xcresult`: **53 passed, 0 failed, 0 skipped**. The final signed Release build exits 0. T7 is saved in the local commit for this checkpoint. The owner subsequently reports completing the physical-iPhone walkthrough and explicitly approves C3. This acceptance is owner-provided evidence, separate from agent-run simulator verification; no device test count or new OS/model details were supplied. Do not begin T8 or server/runtime/live-integration work. Prepare D1 commands for manual owner execution and await sanitized results.

### Review artifacts and manual checks

- [Chat / Markdown — light](../design/screenshots/c3-chat-light.png)
- [Conversation management](../design/screenshots/c3-history.png)
- [Archived Conversations](../design/screenshots/c3-archived.png)
- [Credential settings — no stored value displayed](../design/screenshots/c3-settings.png)
- [Dark appearance / larger system text](../design/screenshots/c3-large-text-dark.png)

Manual Release preview checks confirmed rename, archive removal from the active list, archived-history reading, and restore with composer re-enabled. The sample was renamed only in the in-memory mock. Dark/large text preserves native scaling and scrollable content; tables scroll horizontally instead of truncating stored messages. Native privacy-cover presence was observed during app-switcher transitions and normal foreground content restored afterward. Unrelated simulator app cards were not exported as review artifacts. Simulator appearance/text size were restored to light/large, and the Release preview was relaunched on Chat.

The Release build excludes the Debug-only UI-test reset path. Signed simulator testing preserves the actual project team/settings and requires no production access. Source audit found no live transport, content logging, local transcript database or credential persistence outside Keychain. No new dependencies were installed.

### Scope and remaining gates

This is a **mock-only** client checkpoint. New server execution/transcript durability, secure OpenClaw agent/session binding, actual initialization/authorization and backup coverage remain unverified; D1 awaits owner-run inspection results. Saved credentials do not establish a live connection. Good Morning remains explicitly synthetic until the established live conversational request is verified. These limitations are already gated in the approved specification; C3 does not authorize backend/live/production work.
