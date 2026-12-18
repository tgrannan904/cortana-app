# T3 native shell: visual review and verification

Status: T3 implementation, physical installation/testing and visual design were approved by the owner. This document preserves T3 evidence; see [C3 review](c3-review.md) for the current completed client checkpoint.

## What to review

Reference: [approved HTML mockup](../design/Cortana_UI_Mockup.html).

The native SwiftUI shell carries over the teal/navy palette, Cortana orb/header, sample schedule card, composer silhouette, conversation list and Chat/History/Settings navigation. It uses the system tab bar, safe areas, typography and text scaling rather than recreating the HTML phone frame/status bar. The header truthfully says there is no server connection.

Screenshots of synthetic local data:

- [Chat — light](../design/screenshots/t3-chat-light.png)
- [Chat — dark](../design/screenshots/t3-chat-dark.png)
- [History — light](../design/screenshots/t3-history-light.png)
- [Settings — light](../design/screenshots/t3-settings-light.png)

Functional scope: list two sample conversations, open either, create a distinct empty conversation, and reopen existing conversations. Transport is injected; the only implementation is a small actor holding synthetic in-memory data. New titles require no agent or message content. Errors are fixed safe UI strings.

Sending, Good Morning execution, archive/rename, enrollment, durable request tracking, real history retrieval and live networking are deliberately not implemented in T3. Preview controls disclose this; send/Good Morning are disabled. Static sample calendar presentation is visual reference content, not a calendar integration or agent-response parser. Settings neither stores a credential nor claims connectivity. No persistent local transcript/database, dependency package or server was introduced.

## Tests written before functionality

`ShellTests.swift` and `ShellUITests.swift` were created before implementing the corresponding behaviors. The initial app/model/transport were deliberately unfinished signatures/no-ops so tests could compile and assert missing behavior. No tests were written retrospectively to justify implemented functionality.

| Step | Evidence |
|---|---|
| Model RED | `cortana-t3-red-outside.xcresult`: 10 executed, 8 failing test cases, 12 assertion/errors including 2 thrown failures; listing, selection, creation and safe error handling failed |
| Model GREEN | `cortana-t3-model-green.xcresult`: 10 passed, 0 failed/skipped after minimal in-memory model/transport implementation |
| UI RED | `cortana-t3-ui-red.xcresult`: both UI tests failed against the unfinished app, including missing preview status and Settings tab |
| Shell GREEN | `cortana-t3-shell-green.xcresult`: 12 passed, 0 failed/skipped after native shell implementation |
| Visual correction | Corrected foreground contrast for the primary list button and header action; no behavioral expansion |
| Post-correction regression | `cortana-t3-final.xcresult`: full suite completed successfully |
| Review mutation | `cortana-t3-mutation.xcresult`: both existing selection tests failed after temporary ID-equality inversion; correct source restored from saved copy |
| Final restored-source regression/build | `cortana-t3-restored-green.xcresult`: 12 passed, 0 failed/skipped; final unsigned Release simulator build exited 0 |

Result bundles are local under `/private/tmp/`, not repository artifacts; they may be removed by system cleanup. Keep this concise record with the source. No production data appears in fixtures or screenshots.

The 10 unit tests exercise injected listing/selection, empty state, creation preserving earlier conversations, reopening, unknown-ID safety, safe load/create errors, distinct opaque new IDs/default titles, nonpersistent independent mock instances, and decoding the T2 fixture. The two UI tests exercise preview navigation/create/reopen/disabled controls and truthful settings without credential entry.

Review kept the small view/model/transport separation; no extra framework or state layer was needed. Basic app behavior is covered without claiming live authorization/isolation, full Markdown safety, backup recovery, full accessibility acceptance or later-task functionality.

## Local limits and next decision

Simulator verification uses iPhone 17 Pro / iOS 26.3.1, Xcode 26.3, iOS SDK 26.2, unsigned simulator builds. `local.cortana.preview` is an explicit local preview bundle ID, not the owner's final signed production ID. Physical iPhone/signing remain unverified and do not block this review.

D1 remains access-blocked; Gate A and any Gate B fallback-store approval still gate live integration. No production access or changes occurred during T2/T3.

At the T3 handoff the owner handled staging/commits. The later T4–T7 authorization permits incremental local commits; no GitHub push is authorized. The owner subsequently approved the visual design and physical installation, then authorized T4–T7. The current stop point is C3; no review approval implies live/production authorization.
