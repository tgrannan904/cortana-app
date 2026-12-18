# C3 build evidence

T3 physical-iPhone installation/testing, signing, agreement resolution and visual approval are owner-confirmed. T4–T7 remain mock-only; no production access or changes are part of this increment. Each task uses tests first and a local commit; no GitHub push.

## T4 — complete

- RED: `cortana-t4-red.xcresult`, 9/9 new chat/recovery cases failed against unfinished signatures. Composer UI test also failed before wiring the view (`cortana-t4-ui-red.xcresult`).
- GREEN: in-memory execution progresses pending → running → completed; known failures and uncertainty are visible. Separate client instances recover from the same simulated server using the original request UUID, including delayed original acceptance after an unknown lookup.
- Safety regression: a new test exposed premature marker removal on identity conflict (`cortana-t4-conflict-red.xcresult`); the fix retains the marker and blocks resend. No conflict is treated as permission for a replacement request.
- Final regression: `cortana-t4-final.xcresult`, 23/23 tests pass, no skips. The test run builds the Debug simulator app and test targets. Replaced static chat view removed; small model/view/transport separation retained.
- Only request UUID, opaque conversation ID and fixed owner/server scope are written to an atomic file with complete file protection. No drafts, replies, content hashes, logs or transcript database are persisted. A storage failure prevents dispatch.
- Mock server state is in-process, not durable production storage. If the app process terminates, the fake server may reset; a retained marker then remains explicitly unresolved rather than triggering a fabricated reply or resubmission. Live durability remains a later gate.

All result bundles are local under `/private/tmp/`; they are not committed. Tests use synthetic data. Remaining task: T7 Keychain/privacy/Good Morning preview. Stop at C3 after verification.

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
