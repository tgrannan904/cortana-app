# OpenClaw read-only discovery

Task: D1. Status: **initial read-only evidence retained; Gate 1 formally CLOSED by owner approval on 2026-12-20 under revised Option B criteria; full Gate A/B acceptance remains incomplete**. The owner reports OpenClaw 2026.10.8 on Lume and successful physical-iPhone walkthrough/C3 approval. [D2 review draft](integration-design.md) records the proposed integration direction and remaining gates. No live adapter implementation or production changes are authorized by this record.

## Current gate status — 2026-12-20

[Gate 1 closure](gate-1-closure-review.md) is owner-approved: dedicated device-only backend authentication, effective write permission checks, pairing/approval denials, empty native Cortana creation and canonical binding verified. Step 6 remains ambiguous, step 7 unexecuted; both retired native closure conditions. Step 8 remains unexecuted with an owner-accepted auxiliary gap. Diagnostic limitations remain and the synthetic session is retained. Actual T12 API/adapter zero-dispatch/isolation/credential/policy acceptance remains mandatory. Gate 2 remains open following its separately authorized initial read-only assessment; [findings](gate-2-findings.md) identify the documented default disk-budget retention issue, with inherited defaults and global budget-disable support subsequently confirmed by owner-assisted CLI/source results; full archived retrieval and native backup coverage remain unverified, with no runtime history pass. Gate 3 remains unstarted. No Gateway contact or cleanup is authorized by this update. The following initial D1 findings describe their original evidence state, not superseding later controlled results.

## Owner-provided initial discovery findings

Evidence source: the owner's sanitized discovery summary in this conversation, following the [manual discovery packet](d1-discovery-commands.md). This is current owner-provided evidence, not a new agent-run inspection. Exact installed document paths/sections, RPC signatures, effective credential privileges and raw inspection outputs were not supplied. No public documentation for a different release is substituted for installed evidence.

| Finding reported for 2026.10.8 | Established direction | What it does not establish |
|---|---|---|
| Supported external integration through Gateway RPC | Use supported RPC as the candidate interface | Exact transport/framing, methods, schemas, authentication exchange and errors remain to be recorded; no guessed endpoints |
| Native per-agent SQLite session/transcript storage | Prefer native history, accessed through the supported interface | Storage schema is not an API; do not directly query, modify or depend on internal tables. Per-agent storage does not prove per-conversation API ownership |
| Paginated history and compaction support | Native history is a viable candidate to assess | Exact original visible messages surviving compaction, complete traversal, stable ordering and absence of duplicates/omissions are not yet established |
| No automatic session reset configured | No reset was reported in the current setup | Does not disable pruning, expiration, maintenance cleanup or compaction loss |
| Default retention policies active; indefinite retention not guaranteed | History gate remains unmet | Neither indefinite retention nor actual expiration duration can be inferred without effective policy evidence |
| Gateway uses token authentication; identity-based roles not configured | Keep app authentication separate and enforce owner/session scope at the API | No proof of dedicated, revocable, least-privilege Gateway credentials or Gateway-enforced Cortana/session restriction; lack of configured identity roles does not prove scoped tokens are impossible |
| Durable request recovery documented, requiring controlled runtime verification | Design recovery around supported durable identity/status semantics | No proof of crash/disconnect behavior, deduplication scope/lifetime, completion persistence or safe resolution of ambiguous dispatch |

The owner directs: retain existing Gateway configuration; use a separate Cortana API service and application credentials; enforce Cortana-only access and conversation ownership at that service; verify least-privilege Gateway credentials; keep all Gateway credentials server-side; preserve Discord/alarm integration; never automatically repeat uncertain execution. These directions do not waive the approved security or history requirements.

## Earlier agent-run kickoff observations

During the approved read-only kickoff:

- SSH to the configured `openclaw` host as `lume` succeeded outside the local sandbox, with batch authentication and strict existing host-key checking. No host-key policy was relaxed.
- The remote host returned Linux kernel `6.8.0-155-generic`, architecture `aarch64`; the SSH user has UID 1000.
- `getent passwd openclaw` confirmed the service account's UID 996, GID 986 and home `/home/openclaw`.
- A documentation-directory existence check as the SSH user did not establish access to the handoff's installed documentation path. A failed existence test is not proof that the directory is absent: inaccessible parents also cause it to fail.
- Attempting the planned read-only package/document-filename inventory via `sudo -n -H -u openclaw /usr/bin/python3 -` returned `sudo: a password is required`; the inventory script did not execute.
- A subsequent read-only `sudo -n -l` query also returned `sudo: a password is required`. The permitted command list was not obtained.

Initial SSH access failed inside the local sandbox; the approved outside-sandbox retry succeeded. The later sudo failures came from the remote host, not the local sandbox. No sudo password was requested or supplied; no policy, group, file permission or account was changed.

## Gate A evidence status

| Property | Status |
|---|---|
| Installed OpenClaw version and supported transport | Owner reports 2026.10.8 and supported Gateway RPC; exact installed interface references/signatures pending |
| Cortana-only binding and app-session isolation | Gate 1 native credential authority and empty Cortana binding closed under revised criteria; actual T12 API/adapter zero-dispatch and Discord/unrelated-session isolation remain mandatory and unverified |
| Tool-policy provenance and initialization behavior | Still unverified for this integration; existing accepted evidence must be identified and its relevance recorded |
| Complete durable visible history through compaction | Native SQLite/history/compaction reported; exact completeness and indefinite retention unproven. Gate B unmet |
| Dispatch/status/request recovery semantics | Documented capability reported; exact contract and controlled runtime verification pending |
| Completed visible output versus internal/tool output | Still unverified; safe field/event projection must be documented and tested |
| Least practical API service identity and permissions | Gateway token mode reported, no identity-based roles configured; practical credential scope and service privileges unverified |
| Current Serve routing and private deployment configuration | No new evidence supplied; preserve unchanged |
| Existing backup coverage and applicable prior evidence | No new coverage/restore evidence supplied; native databases alone do not establish recoverability |

The earlier agent-run kickoff made no agent turns, sessions, synthetic writes, service actions, state/database access, credential reads or configuration changes. No secrets or private transcripts were collected by the agent. The subsequent owner summary describes read-only discovery; its exact command transcript was not supplied. This documentation task performs no remote inspection or production operations.

## Safe continuation

C3 and S1 are owner-approved; D2 direction and mock-only T11 were subsequently approved. [T11 results](t11-review.md) do not close Gate A or Gate B. Full D1 acceptance remains open where the table above is unverified. Stop before T12/live adapter work. No new production commands or configuration changes are authorized.

Resolve remaining documentary gaps with sanitized installed references and narrowly scoped read-only evidence. Any controlled runtime tests require a separate concrete test plan and appropriate owner authorization; documentation claims cannot substitute for their results. Do not request a password, enable broad sudo, change production access policy or use the earlier access failure to bypass service-account boundaries.


## Gate 2 offline history preparation — 2026-12-20

Proposed global disk-budget disablement is owner-approved but unapplied; monitoring/native backups are production prerequisites. Installed request schemas confirm exact history/full-message fields; display preparation applies user-envelope/hint removal that can remove legitimately authored text. [Contract and blocker report](gate-2-history-contract.md) distinguishes this implementation result from unexecuted runtime evidence. Pagination sibling identity/snapshot equivalence, full visible assistant projection and native backup coverage remain unresolved. No duplicate store, fallback reader, Gateway calls, messages, configuration changes, Gate 3 or T12 were introduced.


The subsequent authorized [15-minute projection assessment](gate-2-projection-assessment.md) found the transforms broader than a standalone message-ID exception and did not establish a compliant lossless native alternative in the bounded check. No narrower fidelity acceptance or content-producing runtime verification is recommended. This is static implementation/documentation evidence, not observed private conversation loss or a native runtime test.
