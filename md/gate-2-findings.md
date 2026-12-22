# Gate 2 — initial native-fit findings, 2026-12-20

Status: **open; default retention issue confirmed by targeted owner-assisted CLI/source evidence**. The initial assessment was capped at 30 minutes; the separately approved retention follow-up was capped at 20 minutes and stopped within that limit. No Gateway requests, private history/database reads, messages, session changes, credential access, configuration changes, service operations or cleanup occurred. Gate 3 and T12 remain unstarted. This is not Gate 2 closure or a runtime history pass.

## Evidence and conclusion

Sources are owner-supplied installed OpenClaw references and the subsequent targeted CLI, implementation and filesystem results below. The initial documentation-only matrix is retained as the assessment history; the follow-up findings supersede its pending-setting and pending-source statements. Static implementation is not runtime verification. No full configuration or secrets were requested.

| Property | Installed documentation evidence | Assessment / remaining proof |
|---|---|---|
| Ordinary age/count maintenance | `docs/concepts/session.md:363–408`; `reference/session-management-compaction/maintenance.md:16–26,67–69`: ordinary durable sessions archive in place; age cutoff defaults to 30 days, count cap to 5000 unarchived rows. Disposable automation has different rules. | Do **not** interpret 30 days as ordinary transcript deletion. Count-cap archives have weaker protection than age/manual archives. Confirm actual Cortana session classification and effective settings. |
| Indefinite retention | `maintenance.md:20–22,45–51`: default enforce mode and 10 GB per-agent budget; cleanup can remove reset/delete archives, reclaim historical windows into archives, and permanently delete oldest `active-session-cap` archives. Archive age retention defaults to no cutoff, but disk cleanup is separate. | Defaults provide an automatic loss path and cannot substantiate the required unconditional retention. Effective policy confirmation remains pending. This is the early-stop issue; do not weaken SPEC or introduce a duplicate store. |
| Compaction and persistence | `store.md:9–12,68–70`: append-only tree-structured transcript events in per-agent SQLite. `compaction.md:22,96,106`: persisted compaction markers change replay context; older entries remain stored and the built-in SQLite compactor retains session identity. | Promising documented basis for preservation of originals; model context reduction is distinct from deleting history. No implementation trace, compaction test or restart test passed in this assessment. Retention can independently reclaim stored history. |
| Complete retrieval | Prior `gateway/protocol/rpc-session-control.md`: `sessions.get` is recent history; `chat.history` is display-normalized and byte-bounded, with explicit truncation placeholders. `chat.message.get` provides a larger bounded display projection. `store.md:56–58` describes bounded readers and complete HTTP history without a limit. | Storage survival does not prove complete original-text retrieval. Normalization, per-field/frame bounds, oversized groups, raw-versus-visible user text and supported access contracts require targeted review. Do not adopt HTTP or raw database access as an assumed workaround. |
| Pagination | Prior `gateway/clients.md:269–290` and session RPC reference: native entry IDs/sequences, multiple display siblings per entry, offset and anchored cursors, reset signals. | Preserve siblings; entry ID alone is not a unique display-row key. Empty filtered pages may still have continuation. Offsets are not durable across history changes. Traversal, ordering and no omissions/duplicates remain unverified. |
| Visible-content exclusion | Prior session RPC reference documents normalization and omission of some internal/control content. | Not proof of exhaustive exclusion of reasoning, prompts, tool events or internal assistant text. Role-only filtering is insufficient evidence. Actual adapter projection and isolation remain mandatory acceptance. |
| Cold storage | `maintenance.md:23–24,130–176`: disabled by default, separate from warn mode; archives preserve original events, restore asynchronously, and fail explicitly if missing/corrupt. Authoritative cold files are not disposable caches. | Do not enable it as an assumed retention fix. Confirm effective setting if relevant; missing archives can make history unavailable. |
| Backups | `maintenance.md:81,182–190`: automatic legacy rotation backups no longer occur; supported native backups can embed verified cold payloads; direct database replication also needs cold files. | A supported backup capability is **not** proof of existing Lume coverage. Existing job inclusion, SQLite-consistent capture, retention, latest successful backup and applicable restore evidence remain unknown. No new backup platform is proposed. |

Installed references live beneath `/home/openclaw/.openclaw/tools/node-v24.22.1/lib/node_modules/openclaw/docs/`. These excerpts describe the installed release; no unrelated current web documentation was substituted for them.

## Smallest candidate native remedy — review only

The documented candidate is `session.maintenance.maxDiskBytes: false`, retaining existing age/count maintenance rather than disabling all maintenance. It removes the described disk-budget reclamation trigger, but is **not yet a verified complete retention solution**: confirm effective `resetArchiveRetention`, cold-storage policy, session classification and other applicable deletion paths first. It does not prevent explicit owner deletion, corruption or disk exhaustion, and does not itself establish complete API retrieval or backup recovery.

The documented control is a session-maintenance setting with per-agent budgets. A supported Cortana-only override has not been established; do not invent one. A global change could alter storage reclamation for other agents even if their authentication, tools, Discord routing, schedules and alarm behavior are untouched. Unbounded history requires disk monitoring/capacity management using existing operations. `mode: warn` would disable more cleanup and is a broader alternative, not the minimal candidate. Pinning or native archiving is not silently substituted for the app's metadata-only archive requirement.

No production patch or command is approved or prepared for execution here. First resolve the retention decision with the owner. No duplicate transcript store is justified solely by this policy issue.

## Remaining procedure and approval boundaries

1. Complete the already-requested secret-free effective-setting check for maintenance mode, age/dashboard limits, entry cap, recent protection and disk budget. If needed to evaluate the candidate, obtain only `session.maintenance.resetArchiveRetention` and `session.maintenance.coldStorage` as additional allowlisted values. Missing/unset keys need installed-default resolution; they are not proof of a disabled policy. No configuration writes or Gateway contact.
2. If the owner chooses to pursue the native remedy, verify the installed policy/schema and scope of impact before presenting an exact minimal configuration diff, operational disk-growth obligations and rollback for separate approval. Restoring a finite cleanup budget can make accumulated history eligible for later cleanup; rollback must include a retention-impact review and existing supported backup first. Do not describe rollback as harmless.
3. Once retention has a viable approved basis, finish the installed retrieval contract before preparing executable probes. Verify field names and schemas for `chat.history`, anchored continuation and `chat.message.get`; specify page bounds, ordering, end/reset signals, sibling identity and truncation recovery. No launcher is claimed ready on documentation alone.
4. Proposed runtime verification, separately approved: one device-only backend connection requesting exactly `operator.write`; a new owner-approved synthetic fixture with known Markdown, code, Unicode and whitespace; smallest supported page size sufficient for at least two pages; retrieve all pages, follow continuation even on empty projected pages, compare expected visible rows in order, preserve siblings and fetch every indicated truncated source using its returned physical session/message identity. Fail on missing content, ambiguous errors, unrecoverable bounds, reset or unexpected data. Never print private content or credentials. The retained empty Gate 1 session remains untouched. Creating content requires its own exact request/effects packet; a harmless-sounding prompt does not prevent agent tool execution.
5. Reuse representative compaction/restart evidence where available; otherwise prepare a separate controlled synthetic procedure. No restart, compaction, reset or restore is authorized now. Verify existing backup inclusion and consistency without exporting content; any restore must be separately approved and isolated from production. Finite tests demonstrate behavior, not infinite retention.

No exact runtime launcher is ready for approval while the retention issue and installed retrieval schemas remain unresolved. Do not substitute guessed packets for the required concrete verification procedure. Accepted Option B authority, API ownership/mapping/RPC boundaries, restricted production service account and unchanged Cortana policies/integrations remain mandatory throughout.

## Targeted retention follow-up — authorized 2026-12-20

The owner subsequently authorized up to 20 minutes of read-only retention verification, starting 19:36 UTC. Owner-assisted results arrived for `session.maintenance`, `cron.sessionRetention`, installed source/schema, filesystem capacity and aggregate native storage. Discovery stopped before 19:56 UTC. No transcript/database contents were read. The initial `rg` command was unavailable on Lume; subsequent searches used existing `grep` without installing anything.

Configured CLI values plus installed defaults can establish the resolved on-disk policy. They do not independently prove that the running Gateway uses that exact profile/configuration or has applied its latest changes; no Gateway contact is authorized to fill that gap.

Re-reading the already-supplied installed `gateway/protocol/rpc-session-control.md:38,44,64–65` adds these distinctions:

- `sessions.resolve` reference discovery includes visible active and archived sessions. This is discovery support, not full transcript fidelity evidence.
- Normal history requests restore cold payloads, whereas previews may report `cold` without restoring them. Cold storage and native session archiving are different mechanisms.
- Anchored history supports retained physical windows with current access checks. After deletion removes the logical session entry, retained transcript reads require `operator.admin`. That is outside approved Option B authority; no escalation is proposed. A viable retention policy must preserve readable logical sessions rather than rely on admin-only recovery of deleted entries.
- Full original-text retrieval of archived conversations remains unverified; listing/discovery and retained bytes are not sufficient proof. App-level archive/restore must remain metadata-only.

### Resolved settings and implementation evidence

Both CLI paths were valid but unset, with explicit messages that runtime defaults apply. Combining that evidence with `session-accessor.sqlite-entry-worker-publication-C3ZgEEGb.mjs:357–420` yields the following policy for the inspected configuration:

| Setting | Inherited value | Evidence |
|---|---|---|
| mode | `enforce` | Installed resolver |
| pruneAfter | 30 days | Installed resolver |
| archiveDashboardAfter | 7 days | Installed resolver |
| maxEntries | 5000 unarchived rows | Installed resolver and cap implementation |
| preserveRecent | disabled / null | Installed resolver |
| resetArchiveRetention | no age cutoff / null | Installed resolver |
| maxDiskBytes | 10,737,418,240 bytes (10 GiB) per agent | Installed resolver |
| highWaterBytes | 8,589,934,592 bytes (8 GiB) | Installed resolver: 80% default |
| model-run probe retention | 24 hours, pressure-gated | Installed resolver and model-run prune code |
| coldStorage | disabled; inactivity threshold 30 days if enabled | Installed documentation; enclosing maintenance setting unset |
| cron.sessionRetention | 24 hours | CLI path unset plus installed documentation; not a new cron-runtime observation |

`zod-schema-2kniG8D0.mjs:701–737` explicitly accepts literal `false` for `maxDiskBytes`. The resolver returns null for both budget and high-water target. `session-history-eviction-DyBpsqqh.mjs:1096,1210,1296` guards inspection, automatic scheduling and serialized enforcement when these values are null. **Disabling this setting skips the inspected disk-budget deletion paths**, rather than merely increasing their threshold. Other maintenance remains enabled.

`store-maintenance-runtime-BuYEHZIs.mjs:5–24` reads the global runtime `session.maintenance` without an agent/session selector. The strict `AgentEntryBaseSchema` (`zod-schema.core-BAwh66MV.mjs:160–208`) and strict `AgentEntrySchema` extension (`zod-schema.agent-runtime-B8-yzGte.mjs:595–607`) expose no maintenance override. No supported agent-specific or application-session-specific retention configuration was identified. A budget measured separately per agent is not a separately configurable policy. Internal maintenance arguments are not a supported per-session configuration mechanism.

### Remaining automatic paths

Installed `pruneStaleEntries`, `capEntryCount` and protection predicates (`session-accessor.sqlite-entry-worker-publication-C3ZgEEGb.mjs:451–665`) archive ordinary durable entries and preserve already archived entries. They delete disposable runtime entries instead. `store-maintenance-activity-D02sRhMA.mjs:4–25` classifies model-run probes, subagents, ACP, cron, hook/node/ACP-bridge and heartbeat patterns as synthetic/disposable. Merely calling the Gate 1 fixture synthetic does not put its ordinary `cortana-gate1` key into those explicit patterns; helper classification and future server-owned key construction must remain ordinary conversation semantics.

With the budget disabled and inherited reset-archive age cutoff absent, no automatic ordinary durable-session deletion was found in the inspected age/count/budget paths. This is not an exhaustive guarantee against every plugin/runtime lifecycle or future implementation change. Incognito expiry, disposable automation retention, explicit deletion/reset/agent removal, and manual legacy-artifact cleanup are separate; do not use these as Cortana conversation lifecycle operations. Existing cron/automation cleanup should remain unchanged. No global maintenance disablement is proposed.

### Archived history

Installed `chat-B-2iX_3I.mjs:32–135` routes full-message reads through `prepareChatHistorySessionRead` and uses a physical session ID when supplied. It returns explicit `not_found`, `not_visible` or `oversized` outcomes. The shared preparation (`chat-history-handler-DIU-c3T6.mjs:312–435`) selects the canonical session, checks sharing, binds requested transcript IDs to the key and rechecks access. There is no blanket archived-entry rejection in the inspected section; sharing presentation remains a dependency.

Together with the installed archived-session discovery and retained-anchor documentation, this supports native archived-history access as a candidate. **Fully retrievable original archived conversations are not yet proven**: display normalization, size bounds, pagination completeness, sharing projection and runtime behavior remain open. Storage survival alone cannot close Gate 2. No history RPC was sent and no archived private content was inspected.

### Existing backup evidence

Owner reports: VM backup completed in November 2026, with restore testing explicitly skipped; Shared Knowledge backup verification completed December 2, 2026. Native agent SQLite/session/archive/cold-storage coverage is unknown. SQLite consistency method, latest successful native-session backup and applicable native-history restore evidence are unknown. **Shared Knowledge coverage does not establish native conversation coverage.** No new backup or restore was run. Verify inclusion and consistent capture through the existing mechanism before claiming recoverability; no duplicate store or new backup platform is proposed.

### Capacity and native consumption

Owner-run `df -B1` reports the root filesystem containing the default state path:

- Capacity: 49,885,884,416 bytes (about 46.5 GiB); used: 23,427,686,400 bytes; available: 24,282,906,624 bytes (about 22.6 GiB); reported use 50%.
- Cortana main/WAL/SHM logical file sizes combined: 17,068,712 bytes (about 16.3 MiB); session artifacts allocated: 4,096 bytes.
- Other agents combined SQLite logical sizes: 53,117,184 bytes (about 50.7 MiB); session artifacts allocated: 102,400 bytes.
- Measurement errors: zero. Default documented paths were measured; custom storage coverage is not established. Database sizes can include non-history state. Logical and allocated measurements are distinct and not an exact transcript-only total. No growth-rate estimate or disk-exhaustion date can be inferred from this single sample.

### Recommendation and stop

Recommend the **single global candidate change** `session.maintenance.maxDiskBytes: false`, leaving enforce mode and age/count/cron/cold-storage settings unchanged, subject to separate owner approval. An additional reset-retention setting is not necessary to reproduce the current no-age-cutoff default. Do not implement it during discovery or claim that it alone closes history acceptance.

This removes automatic disk-budget reclamation for all agents, including budget-driven reset/delete archive and historical-generation cleanup; ordinary archival and disposable automation cleanup continue. Existing agent initialization, authentication, tool authorization, Discord/alarm routes and schedules need no proposed changes, but storage-maintenance behavior is intentionally different across agents. Continued growth can exhaust the shared root filesystem and disrupt all integrations. Use existing operational capacity checks and backup practices; no new daemon, infrastructure or dependencies. Native history is currently small, but indefinite retention requires ongoing capacity review and eventual owner-directed storage decisions. Do not silently enable deletion to recover space.

Before a production change is considered ready: establish native backup inclusion/consistency, finish archived/full-original retrieval acceptance, and present the minimal configuration diff plus impact/rollback for approval. Re-enabling a finite budget may trigger cleanup of accumulated eligible history, so rollback requires a retention-impact review and verified existing backup; it is not harmless. Remaining implementation paths not inspected and runtime configuration/profile assumptions stay explicit limitations. No further discovery is authorized by this report. Gate 2 remains open.

## Revised effort

- Targeted retention settings/schema/guard/capacity review: completed within the separately approved 20-minute cap; native backup coverage remains unknown.
- Exact native retrieval/projection contract: 30–45 minutes, only after the retention stop is resolved.
- Separately approved synthetic traversal/fidelity checks: 30–60 minutes, conditional on a safe, concrete fixture procedure.
- Existing backup coverage and decision record: 15–30 minutes; any newly required compaction/restart/restore window is separately scoped.

Approximately 1–2.25 additional active hours for the listed retrieval, synthetic and backup-summary work if native policy and retrieval fit. Approval/evidence waiting and disruptive test windows are separate. No Gate 2 acceptance box is checked by this report.


## Subsequent architecture approval and history-preparation stop

The owner approved global maxDiskBytes=false as proposed architecture only, accepting global growth risk subject to disk monitoring and verified native backups before production deployment. It remains unapplied. Subsequent authorized offline history preparation identified a lossy original-user display transform; see [exact inspected contract, unresolved properties, mock-size plan, baseline-only RPC proposal and backup requirements](gate-2-history-contract.md). Gate 2 remains open.
