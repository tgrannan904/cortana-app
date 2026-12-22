# Gate 2 — targeted projection assessment

2026-12-20. Authorized maximum: 15 minutes, starting 20:25:48 UTC. Assessment stopped within the timebox. **Outcome: pattern-triggered transformations are broader than a standalone message-ID hint; a narrow V1 fidelity exception is not recommended on the inspected evidence.** Gate 2 remains open. No acceptance criteria were relaxed.

Evidence consists of owner-assisted static reads of the installed OpenClaw package and accepted bundled references. No Gateway contact, messages, transcript/database reads, configuration changes, cleanup, imports of production runtime modules or new dependencies occurred. No Gate 3/T12 implementation or runtime verification occurred.

## Breadth and ordinary content

The inspected filters do not paraphrase every message. Unmatched ordinary prose is often returned unchanged. However, matching is frequently based on text shape alone, not verified authorship. The collision surface includes ordinary timestamps/log quotations, metadata-looking prose, technical examples and multiline/code content. Frequency in the owner's conversations was not measured and must not be invented.

| Transformation | Installed implementation | Consequence / code handling |
|---|---|---|
| Standalone message-ID hints | `user-envelope-display-c4XHAD7a.mjs`, `stripMessageIdHints` | Removes matching whole lines outside recognized Markdown code. Code-region checks apply to this particular filter. If it removes a line, the result can normalize CRLF to LF. Inline mentions are not its removal target. |
| Channel/timestamp-like prefix | Same file, `stripEnvelope`; `strip-inbound-meta-_xsoQtSF.mjs`, `LEADING_TIMESTAMP_PREFIX_RE` | A recognized initial bracket header can be removed even when it is a legitimate quotation/log prefix. Not a general rule that all bracket text disappears. |
| Protected/current/legacy runtime-context blocks | `internal-runtime-context-D5iQhnLo.mjs:1–180`, `stripDelimitedBlocks`, `stripRuntimeContextPromptPreface`, `stripInternalRuntimeContext` | Can remove multiline regions, trim surrounding text, collapse excess blank lines, or discard the remainder after an unmatched recognized opener. No general Markdown code-region guard is present in the inspected block stripper. Exact delimiters include imported constants; do not invent their literal values. |
| Inbound metadata/active-memory shapes | `strip-inbound-meta-_xsoQtSF.mjs:1–174`, `stripInboundMetadata` and helpers | Matching headers can remove a JSON-fenced block, a block through a blank boundary, or the full suffix after `Context: ⟦openclaw:ctx⟧`. Can remove leading/trailing newlines in the matched path. Active-memory-shaped blocks have their own recognized boundaries. No general outer code-fence guard is shown. |
| Assistant control/media/phase projection | `chat-display-projection.core-DeCpIfcP.mjs:226–320,376–550,794–844`; `chat-display-projection.canvas-BMMjLtjY.mjs:158–210` | Assistant control-only rows may disappear. Some commentary/non-final phased text can be filtered, merged or replaced by fallbacks. Managed `MEDIA:` lines are removed only with matching managed-media facts in the inspected media function. These predicates are not a proof that every genuinely user-visible assistant response survives. |
| Text/byte budgets | Same core/canvas files; accepted history/full-message references | Text fields/blocks can be shortened, with `__openclaw.truncated: true` and a reason. Byte-bounded pages can return references. These are explicit limits, not permissible loss under a fidelity exception. Full-message retrieval can still be unavailable or oversized. |

`stripInternalMetadataForDisplay` invokes both runtime-context and inbound-metadata filtering. `chat-sanitize-3YZ9nXrw.mjs:20–61` applies it to assistant text as well as routing user text through the user-envelope path. Therefore these issues are not limited to user-role message-ID hints. Genuine internal prompts/tool/reasoning content must still be excluded; disabling safety filters wholesale is not a solution.

For example, a user discussing OpenClaw metadata could legitimately include:

```text
Please explain this literal example:
Context: ⟦openclaw:ctx⟧
This paragraph is part of my question, not injected metadata.
```

The inspected inbound filter treats the marker line as a suffix boundary. It does not establish that the following text is runtime-generated. This is source-level collision evidence, not a live observation that an application submission reached the reader in exactly this shape. The same absence of an authorship/code-context distinction prevents an unconditional original-text guarantee.

Code protection is **filter-specific**. The message-ID helper's Markdown guard cannot be generalized to the runtime/inbound filters. Nor does ordinary Markdown/Unicode surviving a simple example prove that literal metadata-looking code examples survive. There is no evidence here of arbitrary deletion of all multiline text; deletion is triggered by recognized patterns, but the amount removed can exceed the marker itself.

## Removal versus truncation versus storage

Projection loss does not establish that canonical stored bytes were deleted. Both `chat.history` and `chat.message.get` expose display projection; requesting a larger `maxChars` does not disable the text transformations.

`truncateChatHistoryText` uses a UTF-16-safe prefix and explicitly reports truncation; the sanitizer propagates this to message metadata. The approved completeness rule remains: resolve every truncated/reference row through its physical source; if the complete visible message cannot be obtained, return explicit unavailability rather than a shortened completed history. No silent truncation, per-conversation byte/message cap, summary replacement or dropped original is accepted. A larger full-message budget is finite and must not be called unlimited retrieval.

The existing exact-user payload binding can detect that projected text differs from accepted text. It cannot recover removed text. Loosening that comparison or hashing normalized text would change the accepted semantics and would not solve preservation. No normalization workaround is proposed.

## Supported native alternatives checked

| Surface | Evidence | Assessment under current constraints |
|---|---|---|
| `chat.history` | Exact installed schema and accepted paging reference; inspected projection | Paginated display history, not an established lossless original-text representation. |
| `chat.message.get` | Exact installed schema and `chat-B-2iX_3I.mjs:32–135`; accepted full-message reference | Larger bounded display reader; same normalization. Does not restore text removed by display projection. |
| `sessions.get` | `sessions-read-DaqLIW6z.mjs:369–452` | Reads recent stored messages with default limit 200 and line allowance `limit * 20 + 20`. Handler uses no cursor/offset continuation and no per-entry full-history traversal. Completeness/hidden-content safety are not established. Repeatedly increasing a tail limit is not the required bounded paginated solution. No RPC was sent. |
| HTTP history | Installed `reference/session-management-compaction/store.md:58`; owner-supplied `gateway/security/network-exposure.md:116` | The no-limit completeness statement does not establish lossless/safe text projection or bounded traversal. HTTP shared-secret bearer semantics grant broad default operator/owner authority and do not honor narrowed shared-secret scope headers. No approved dedicated-device-only, lossless HTTP path was established. Do not introduce shared credentials or alternate authentication. |
| Removed original-text metadata | `sanitizeChatHistoryMessage`, core file:376–400 | Sanitizer deliberately removes `__openclaw.upstreamUserText`. Its presence internally is not a documented, supported, safe external original-text contract. Do not fish for it through raw/internal outputs. |

The targeted installed-documentation search found no documented supported interface satisfying **lossless originals + complete pagination + hidden-content exclusion + approved device-only authority** together. This is a bounded assessment, not a proof that no possible native capability exists anywhere. No direct SQLite, raw-file reader, export-to-app workaround, plugin, patch, duplicate store or infrastructure change is proposed.

## V1 exception decision

**Do not propose a standalone-message-ID-only exception as sufficient.** It would understate observed transformations. A broader exception permitting removal of metadata-looking blocks, suffixes, code examples, formatting and potentially visible assistant phases would materially weaken the ordinary-history requirement. The required hidden-content boundary also remains incompletely established. Source patterns alone cannot justify declaring those losses harmless or rare.

The owner's conditional request to prepare revised fidelity acceptance and minimal synthetic runtime verification applies if the limitation is narrow. That condition is not met on this evidence. Accordingly:

- No revised fidelity criterion is marked approved or recommended.
- No content-producing runtime packet is ready for approval. A finite clean-prose test would not falsify the known broader collision risk or establish a safe exception.
- The previously documented empty Gate 1 read-only baseline remains merely an unexecuted proposal; an empty-history pass would not address this blocker and is not recommended as an extra probe now.
- Complete retrieval, pagination, ordering, stable display identity, duplicate prevention, retention and hidden-content exclusion remain unchanged requirements.

If the owner later chooses an explicitly broader normalized-display product contract, it must be reviewed as a material fidelity decision, not silently represented as original-text preservation. This report does not request or implement that redesign. Existing prohibitions on duplicate stores, direct storage access, patches, plugins and new infrastructure remain in force.

## Existing test evidence and next boundary

Reuse `server/tests/history.test.mjs` cases for exact original text, missing content, whitespace/summary replacement, duplicates, archive reads and cursor isolation, plus `history-capture.test.mjs` visible-only/safe-error evidence. Existing 63/63 mock results are historical local evidence only. No behavioral change occurred, so no new TDD cycle or repetitive test run is claimed. Native marker collisions, phase handling, full-page traversal and restore remain unexecuted.

Global `session.maintenance.maxDiskBytes: false` remains approved architecture but unapplied. Monitoring and verified native backup coverage remain production prerequisites. Gate 2 cannot close on this assessment. Stopped within 15 minutes; no additional discovery, runtime messages, policy change, cleanup, Gate 3/T12 or Git publication is authorized by the report.
