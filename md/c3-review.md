# C3 build evidence

T3 physical-iPhone installation/testing, signing, agreement resolution and visual approval are owner-confirmed. T4–T7 remain mock-only; no production access or changes are part of this increment. Each task uses tests first and a local commit; no GitHub push.

## T4 — complete

- RED: `cortana-t4-red.xcresult`, 9/9 new chat/recovery cases failed against unfinished signatures. Composer UI test also failed before wiring the view (`cortana-t4-ui-red.xcresult`).
- GREEN: in-memory execution progresses pending → running → completed; known failures and uncertainty are visible. Separate client instances recover from the same simulated server using the original request UUID, including delayed original acceptance after an unknown lookup.
- Safety regression: a new test exposed premature marker removal on identity conflict (`cortana-t4-conflict-red.xcresult`); the fix retains the marker and blocks resend. No conflict is treated as permission for a replacement request.
- Final regression: `cortana-t4-final.xcresult`, 23/23 tests pass, no skips. The test run builds the Debug simulator app and test targets. Replaced static chat view removed; small model/view/transport separation retained.
- Only request UUID, opaque conversation ID and fixed owner/server scope are written to an atomic file with complete file protection. No drafts, replies, content hashes, logs or transcript database are persisted. A storage failure prevents dispatch.
- Mock server state is in-process, not durable production storage. If the app process terminates, the fake server may reset; a retained marker then remains explicitly unresolved rather than triggering a fabricated reply or resubmission. Live durability remains a later gate.

All result bundles are local under `/private/tmp/`; they are not committed. Tests use synthetic data. Remaining tasks: T5 pagination/archive/rename, T6 safe Markdown/links, T7 Keychain/privacy/Good Morning preview. Stop at C3 after verification.
