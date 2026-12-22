# Gate 2 — native history verification proposal

Status: **Stage 1 read-only assessment authorized and performed on 2026-12-20; stopped at a retention issue; Gate 2 remains open**. See [initial findings](gate-2-findings.md). The targeted owner-assisted follow-up confirmed inherited defaults, global policy scope and supported budget disablement. Complete archived-history retrieval and native backup coverage remain open; no runtime history verification occurred. Gate 1 was formally closed by the owner on 2026-12-20 under the revised Option B criteria. This proposal does not authorize Gateway calls, synthetic content, production reads/changes, compaction, restarts, restores, Gate 3 or T12. No new infrastructure or dependencies are proposed.

## Objectives and existing evidence

Determine whether supported native OpenClaw history can meet the approved V1 requirements: complete original user messages and visible assistant responses retained on Lume without automatic expiration, retrievable through context compaction/restarts, safely paginated, separated from Shared Knowledge and covered by existing backup/recovery infrastructure. Archiving must not change retention or mutate native sessions. Prefer native capabilities; do not build duplicate transcript storage speculatively.

Reuse accepted D1 evidence: OpenClaw 2026.10.8 has native per-agent SQLite session/transcript storage, paginated history and compaction support, no automatic reset configured and default retention policies active. None proves indefinite complete retrieval. Reuse Gate 1's device-only write credential, protocol, fixed Cortana binding and safe-error evidence; do not repeat enrollment or authority discovery.

The already-supplied client reference describes `chat.history` stable entry anchors, sequence metadata and `hasMore`/`nextOffset` pagination. One native entry can project into multiple display rows; numeric offsets are not durable bookmarks through reset/compaction. The session reference describes `sessions.get` as **recent** stored messages and `chat.history` as display-normalized. These descriptions are candidates to inspect, not proof of complete original-history retrieval. No new installed discovery or live history read was performed while writing this proposal.

## Proposed verification stages

| Stage | Proposed work | Boundary / stop condition |
|---|---|---|
| 1. Read-only native-history fit check, maximum 30 minutes | Reuse supplied references; obtain only missing installed excerpts and an explicit secret-free allowlist of effective transcript/session retention, cleanup/pruning and compaction policies. Establish whether originals survive and whether active/archived data has an expiration path. Identify supported full-history retrieval versus recent-window/projection limits. | No private history, full configuration, live database export or policy change. Stop at a material completeness/retention blocker and present the smallest supported native remedy or demonstrated need for a protected transcript-store design. Do not continue open-ended source discovery. |
| 2. Exact retrieval contract | Specify supported methods/parameters, visible-content projection, stable entry/message identities, ordering, page bounds, continuation/end semantics and size/truncation/error signals. Check preservation of Markdown, Unicode, newlines and whitespace. Present the exact read-only command/RPC packet before execution. | Only installed-version facts; no guessed endpoint or schema inferred solely from the older SDK. Hidden reasoning, system prompts, raw tool output and credentials must not reach app DTOs or logs. Do not investigate dispatch/dedup/recovery semantics; those remain Gate 3. |
| 3. Minimum separately approved synthetic verification | Reuse suitable accepted synthetic evidence first. If live content is needed, propose the minimum synthetic conversation/turns needed to traverse at least two pages using the smallest supported page size. Compare known original user text and visible assistant content against every page, stable identities and ordering; exercise one bounded size case justified by actual limits. | Requires separate approval of the actual requests, effects and evidence handling. No private/Discord histories. The retained Gate 1 session stays untouched. No messages, tools, native archive, compaction, restart or deletion is authorized by this proposal. A prompt alone is not an execution sandbox; no tool-policy override is proposed. |
| 4. Compaction/restart and backup coverage | Use applicable accepted infrastructure evidence and installed persistence contracts. Where a new behavioral check is necessary, propose its smallest safe synthetic procedure separately. Document existing backup coverage/consistency and material gaps for native history plus future app mappings; reuse the existing recovery mechanism. | Never force production compaction/restart or restore over production under discovery approval. No required replica environment, new backup system, formal RPO/RTO or private backup export. If representative evidence cannot be obtained safely within approved scope, leave that criterion open rather than infer a pass. |
| 5. Owner decision | Produce an evidence matrix identifying native pass, unresolved property or failed guarantee, with precise sources and test limits. Recommend native history if supported. If it cannot meet the specification, establish necessity and submit the already-required protected transcript-store design for explicit approval. | No native retention/configuration edits, transcript database, deployment or T12 implementation. A proposed fallback design is not a completed history implementation or final V1 acceptance. |

Stages 1–2 are the proposed initial work package. Each Gateway interaction, content-producing test and disruptive operation still requires its concrete separately approved packet. Any required additional scope, configuration change, duplicate store or infrastructure need is a stop for owner decision, not permission to expand the work.

## Acceptance criteria

1. **Retention:** document effective native policies and all relevant expiration/pruning/compaction paths. Originals and visible responses must have a supported indefinite-retention basis; finite tests or old readable messages do not prove infinity. No automatic transcript expiration or native archive-dependent retention may be silently accepted.
2. **Completeness and fidelity:** supported retrieval must preserve complete original user text and visible assistant responses, including exact Markdown/code/Unicode/whitespace within the approved application bounds. Compaction summaries, normalized replacements, omitted earlier history or silent truncation do not satisfy this criterion.
3. **Pagination and scale:** traverse the complete synthetic visible history across at least two pages without omissions, duplicate visible messages or broken ordering. Preserve display siblings sharing native entry metadata. Define stable continuation behavior and fail-closed handling of invalid/stale cursors. Document provider size caps. The mock 1 MiB snapshot ceiling is not an acceptable permanent full-conversation limit; eventual production pagination must not require a full-history in-memory snapshot or expire history to make space. This gate evaluates the contract; it does not implement the adapter.
4. **Projection and isolation:** identify only user-visible content and bind every future history fetch to server-owned Cortana/app mappings. No generic history passthrough, private production fixtures or exposure of hidden/internal/tool/credential material. Gate 1's accepted native credential blast radius remains; actual API/adapter isolation tests stay mandatory in T12.
5. **Persistence and recovery:** identify the supported basis/evidence for retrieval after compaction/restart. Record the existing backup coverage and consistent recovery procedure, material gaps and how native history and future app owner/session/archive relationships remain recoverable together. Full new-app restoration acceptance remains a later approved integration task; do not claim it from a document alone.
6. **Explicit decision:** close Gate 2 only through an owner-reviewed native evidence/decision record or the separately approved fallback decision required by SPEC. Record remaining implementation/runtime acceptance honestly. Do not mark unexecuted restart, compaction or restore checks passed. Preserve every original transcript-store approval and production gate.

## Estimated active effort

| Work | Estimate |
|---|---|
| Initial native-fit check | Up to 30 minutes; stop early for a demonstrated blocker |
| Exact contract/pagination/projection review | 30–45 minutes |
| Minimum synthetic checks, if separately approved and safe | 30–60 minutes |
| Backup-coverage summary and owner decision report | 15–30 minutes |

Approximately **2–3 hours of active work** if native capabilities fit, plus owner-assisted evidence/approval time. Compaction/restart/restore windows or missing evidence can leave the gate blocked; the estimate does not authorize extending into infrastructure work. A clear native retention/completeness blocker should be surfaced in the initial 30-minute stage, not investigated indefinitely.

## Subsequent offline preparation

The owner approved proposed global budget disablement, but not application, subject to disk monitoring and verified native backup coverage before deployment. Authorized offline history-contract preparation then found a lossy user-text transform and stopped. See [installed request contract, limits, mock-pagination proposal, baseline-only runtime packet and backup requirements](gate-2-history-contract.md). No native full-original-history acceptance or executable content-producing verification packet is claimed.

## Current decision point

Stage 1 was separately authorized and stopped at the documented default disk-budget retention issue. Review [findings, native remedy candidate, remaining procedure and revised effort](gate-2-findings.md). Do not execute later stages or configuration changes on this authorization. Gate 3, T12, further native session work and cleanup remain unauthorized.


Subsequent bounded projection review: [15-minute assessment](gate-2-projection-assessment.md) completed; a narrow V1 exception is not recommended because the inspected filters can affect multiline literal content, formatting/code context and assistant phases. No compliant lossless alternative or full content-producing runtime packet established. Gate 2 remains open and all substantive history requirements remain unchanged.
