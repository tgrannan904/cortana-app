# Agent guide: Cortana iPhone application

## Purpose and sources of truth

We are building Phase 4.1: a private native iPhone client for the owner's existing Cortana OpenClaw agent. This repository is intentionally greenfield. The production OpenClaw environment runs externally on Lume; local repository contents are not production state.

Read these documents before working:

1. [SPEC.md](md/SPEC.md) — approved V1 requirements, exclusions, acceptance criteria and security gates.
2. [PLAN.md](md/PLAN.md) — approved implementation plan, task dependencies and checkpoints.
3. [Cortana_Phase_4_1_Codex_Handoff.md](md/Cortana_Phase_4_1_Codex_Handoff.md) — historical architecture and operational context. Later owner decisions and the approved specification supersede conflicting handoff instructions.

Follow the owner's current instructions and existing approvals. Do not infer authorization from the handoff's historical approval status or its embedded first prompt.

## Current status and next step

- **Recovery UI simplification (owner-approved direction; locally completed 2026-12-22):** removed persistent unresolved banners, counters, manual status controls, expandable notifications and standalone Completed labels. One contextual warning uses the owner's exact text; durable scoped non-content acknowledgement suppresses repeats without deleting unresolved records or enabling resend. Automatic reconciliation (including ambiguous New Chat), original identities/dedup, New Chat confirmation, authentication and privacy remain. Observed RED/GREEN and final signed regression: **72 unit + 28 UI = 100 passed**, zero failures/skips; signed Release, strict signature and Debug-key exclusion checks pass. See [review and six final screenshots](md/recovery-ui-simplification-review.md). Stop for owner visual/device review. T12.1 remains unstarted; local synthetic preview only. No production contact, staging, commit or push. Earlier compact-notice presentation records below are historical and superseded.

- **Resumed UI follow-up (2026-12-21):** owner requested continuation after an interrupted session. Local-time greeting, continuation-label hiding after submission and compact/dismissible request notices are locally complete, including unresolved active requests restored on relaunch. Final signed simulator regression: **64 unit + 26 UI = 90 passed**, zero failures/skips; signed Release/signature and Debug-key exclusion checks pass. See [UI follow-up review/screenshots](md/ui-refinements-review.md). Visual/physical acceptance remains pending; do not infer T4.1/T4.2 owner approval or start T12.1. Local synthetic preview only; no production contact, staging, commit or push.

- **Latest approved direction (2026-12-21):** T3.1 and **D2.1 architecture are owner-approved**, including best-effort original assistant response recovery after disconnection and accepted inconclusive executions. [SPEC](md/SPEC.md) and [PLAN](md/PLAN.md) are aligned: complete connected visible replies, verified status/dedup metadata in the existing API database, tracked uncertainty/no automatic resubmission, distinct verified-completion/unavailable versus uncertain messages, no external-effect-success claim from turn completion, and supported backend `agent` expected-session guards remain mandatory. Gate 1 stays closed with accepted limitations and actual adapter-boundary obligations; history Gate 2/B is removed from scope, not passed; runtime Gate 3/T12–T15 evidence remains outstanding. No further discovery unless a concrete implementation blocker arises. **T9.1 and T10.1 are now owner-approved**, alongside T5.1/T11.1/T11.2. T4.1 and T4.2 are implemented sequentially with observed RED/GREEN evidence: T4.1 full signed regression 68 passed; final combined regression 60 unit + 23 UI = 83 passed, zero failures/skips; signed Release and signature checks passed. See [review/screenshots/iPhone instructions](md/t4-1-t4-2-review.md). Both await the single owner visual and physical-device review; stop before T12.1. The normal app remains a local synthetic preview, not native/runtime acceptance. Persist only the scoped opaque active ID and minimum recovery metadata; retain RAM messages on normal foreground transitions; require explicit replacement/outstanding-work confirmation and track old operations independently with status notices. Preserve T3.1 design, credentials, privacy and rendering. Use synthetic/local tests only; complete signed simulator and Release verification. Do not begin T12.1, contact OpenClaw/Lume, stage, commit or push. No new infrastructure, transcript storage, historical retrieval or native retention change. Historical conflicting instructions below are superseded by these approvals and the approved SPEC.

- Specification review and clarification are complete. `md/SPEC.md` is approved, including the final scope reductions.
- `md/PLAN.md` is approved with early read-only discovery, simulator-first progress, an owner visual-design review after the initial shell, and recovery of request identity before submission acknowledgement.
- T1 initial verification, T2 mock contract, and T3 native shell are complete; physical-iPhone installation/testing and signing are now owner-confirmed. The owner has provided initial read-only D1 findings for OpenClaw 2026.10.8; full Gate A acceptance remains incomplete. See [development verification](md/development.md), [OpenClaw discovery](md/openclaw-discovery.md), and [T3 review](md/t3-review.md).
- The owner approved T3 physical-device testing, resolved signing/Developer Program agreement, and visual design. T4–T7 are complete; the owner subsequently completed the physical-iPhone walkthrough and accepted C3. Final simulator verification: 46 unit + 7 UI tests pass (53 total), no skips; signed Debug tests and Release simulator build succeed. No live integration exists.
- S1 is owner-approved. T11 mock history is complete: 63/63 server tests pass, no skips; syntax checks and a local HTTP smoke pass. See [T11 review](md/t11-review.md). Stop before T12/live adapter work. History uses only an in-memory synthetic provider; its retained-source restart/restore tests do not prove native durability. No separate production transcript store exists, and no files are staged/committed/pushed by the agent.
- Simulator development must not wait on physical-device signing/provisioning. Minimal non-content request markers may be persisted for recovery; no transcript database or offline message queue.
- C3/S1 and T11 acceptance remain recorded. D2 is owner-approved; Gate 1 is now closed, while native-history Gate 2 remains open after its initial read-only assessment; recovery Gate 3 remains unstarted. The selected dedicated device credential requests exactly `operator.write`; documented implied scopes are accepted only without independent authority. The API is the primary fixed-owner/Cortana/app-session boundary. Accepted native blast radius does not waive server-only protected keys/credentials, the restricted production OS account, explicit RPC allowlisting or server-built parameters. Existing agent policies, integrations and all transcript-store/production approvals remain in force.

- Latest owner direction (2026-12-20): **Gate 1 is formally CLOSED** under revised Option B criteria. Device-only backend authentication, effective write permission probes, pairing/approval denials, one empty native Cortana creation and canonical key/returned-ID/agent binding verified. Step 6 remains ambiguous/not passed; step 7 unexecuted; both are retired native closure conditions. Step 8 is unexecuted with an explicitly owner-accepted auxiliary gap. The diagnostic limitation remains. Retain the synthetic session for owner-directed cleanup. See [formal decision](md/gate-1-closure-review.md) and [evidence](md/gate-1-verification.md).

- Latest subsequent direction: proposed global `session.maintenance.maxDiskBytes: false` is owner-approved but **not applied**; disk monitoring and verified native backups are production prerequisites. Offline Gate 2 contract preparation found a lossy original-user display transform and stopped under the Gate 2 material-blocker rule. See [contract and stop report](md/gate-2-history-contract.md) and the subsequently authorized [15-minute projection assessment](md/gate-2-projection-assessment.md). The limitation is broader than a narrow message-ID exception; no revised fidelity criterion or content-producing runtime packet is recommended. No Gateway/runtime messages, policy changes, Gate 3 or T12 are authorized.

Update this status as actual approvals and work occur. Keep plan checkboxes and evidence accurate; do not mark proposed architecture or unverified external behavior as implemented.

## Repository conventions

- **Root `AGENTS.md` is the only Markdown file permitted at the repository root. All other repository Markdown documents belong in `md/`, including the specification, plan, and future operational records.** Do not create a separate Markdown documentation tree.
- TDD is mandatory for new functionality, business logic, behavioral changes and bug fixes: write and run failing tests first, implement the minimum, then refactor and run regression checks. Record RED/GREEN evidence; never write retrospective tests to justify existing behavior.
- The approved T3.1 visual reference is `design/Cortana-V1.png`, superseding `design/Cortana_UI_Mockup.html`; build native SwiftUI, not a web wrapper. Use `assets/cortana_main.png` as the original artwork.
- Application source/project/tests: `ios/`. Dedicated mock API source/tests: `server/` (Node ES modules, built-in HTTP/test runner/SQLite, no third-party dependencies).
- Keep client/server build, test and deployment processes independent. Use this one repository; do not introduce shared framework packages or extra infrastructure without a concrete need.
- Keep the ordered task checklist in `md/PLAN.md`; do not duplicate it in another plan or task tracker.
- Use relative links appropriate to each document location; links from this root guide point into `md/`.
- This root guide applies repository-wide; follow any applicable more specific instructions when working in subdirectories.

## Approved V1 direction

- Swift/SwiftUI native iPhone client with URLSession. Verify the owner's actual iPhone, installed iOS and Xcode SDK before choosing the deployment target; verify actual developer team/signing values rather than guessing them.
- Private Tailscale HTTPS to a dedicated authenticated app API on Lume, then a verified supported local OpenClaw interface. The new API stays operationally separate from the alarm trigger.
- One fixed, server-controlled owner identity, independent of device or credentials. Manual enrollment, credential rotation and revocation; device-only Keychain storage accessible while unlocked. Preserve history across credential/device replacement and reinstallation.
- App-specific conversations, separate from Discord sessions. Reuse Cortana and its existing calendar/personal-knowledge capabilities and authorization rules; add no authority.
- Complete original user messages and visible assistant replies retained on Lume without automatic expiration. No persistent offline transcript cache. History is separate from Shared Knowledge.
- Archive only, with Archived Conversations and restore. Archive changes app metadata, not underlying OpenClaw sessions, history retention or personal knowledge. Permanent deletion is deferred.
- Completed asynchronous responses with durable request identity/execution status. Recover accepted turns after app disconnect/relaunch. Never automatically repeat an uncertain execution; do not promise exactly-once downstream effects.
- Safe Markdown text, tables, lists and code. No remote media, executable/embedded HTML or automatic external resource loading. Confirm HTTPS links with the parsed destination hostname before opening the system browser; never forward app credentials or private context.
- Good Morning uses the verified conversational request in the selected active app conversation, through ordinary chat execution. It must not call the alarm endpoint or schedule/deliver a Discord briefing.
- Native accessibility features, labels and text scaling; light/dark appearance and obscured app-switcher content. No custom lock or formal VoiceOver acceptance gate.

## Mandatory safety and approval gates

### Independent mock development

After plan approval, mock-based native application work may proceed independently of OpenClaw discovery. Do not block mock UI/transport/fixture work on external access. Mock success does not establish live authority, isolation or durability guarantees.

### Before live OpenClaw integration implementation

Complete the specification's read-only Gate A against the installed version's supported interfaces and actual authority/session semantics. Do not assume an endpoint or behavior from memory or an unrelated release.

Read-only production discovery must not run agent turns, create sessions, write records, restart services, change configuration, or expose endpoints. Do not export secrets/private transcripts into documentation or ChatGPT. Unproven critical properties remain blockers to live integration.

Verify complete durable supported history retrieval first. If it cannot guarantee complete visible history through compaction, stop for owner approval of a protected transcript-store design before implementing that store. Exclude hidden reasoning, system prompts, raw tool responses and credentials; keep it separate from Shared Knowledge and the alarm database.

If secure Cortana/session binding, policy preservation or safe recovery cannot be established, present the limitation and safer alternative. Do not widen permissions or substitute admin passthrough.

### Before production effects

Obtain the existing required owner authorization and an agreed test/action plan for production deployment, service restart, routing/security-policy changes, real calendar/knowledge writes and controlled production tests. Specification or plan approval is not blanket production authorization.

Prepare concrete, reviewable actions, test data, expected effects, cleanup and rollback before requesting approval. Do not ask repeatedly for actions already authorized in the session.

### Preserve existing systems

- Keep gateway loopback bindings, tailnet restrictions, trusted TLS validation, agent sandbox/tool policies and Cortana-only authority intact.
- Do not expose generic OpenClaw/admin/tool endpoints, client-selected agents/sessions/roles/tool policies, shell/runtime access, or cross-agent/Discord history.
- Never reuse the alarm bearer credential or state database. Do not migrate/refactor the alarm service or reset Tailscale Serve configuration.
- Preserve existing root/alarm routing, disabled 7 a.m. job, evening schedules and Discord delivery. Do not force-run jobs to test the app.
- Preserve existing calendar/Shared Knowledge boundaries, authorization, readback and conflict handling. Read the specification for exact constraints.

## Testing and evidence

- Keep checks proportionate to a single-user personal application and the behavior changed by this integration.
- Use synthetic fixtures and focused tests for request identity, uncertain recovery, session ownership, credential handling, pagination, safe rendering and relevant failure boundaries.
- Reuse applicable accepted infrastructure/plugin evidence and record its source/relevance. Do not rerun unrelated suites or add disruptive production tests merely to fill a checklist.
- Prove new app/session security boundaries with relevant new evidence; prior plugin acceptance cannot prove a boundary it never exercised.
- Reuse existing Lume/OpenClaw backup infrastructure. Include new persistent state/history, identify material gaps, and verify appropriate recovery; no separate backup platform or formal RPO/RTO targets.
- Record real commands, test counts, device/build details and limitations as projects are established. Actual simulator and local mock-server build/test/run commands are in `md/development.md`; no verified live Gateway commands or deployment exist. Never report placeholders or unrun checks as passing.
- Never place secrets, credentials, private transcripts/calendar data or raw internal outputs in Git, fixtures, logs or ChatGPT. Bound operational log retention and exclude conversation contents.

## Scope discipline and collaboration

Use the spec-driven sequence: approved specification, approved plan, then small verifiable implementation tasks. Ask necessary clarifying questions one at a time. Preserve approvals and user corrections across sessions; do not add requirements or expand V1 scope.

Streaming is entirely beyond V1. Voice, Siri/Action Button, native push/reminders, proactive-delivery migration, GPS/maps, email, advanced calendar capabilities, multi-user/public distribution, permanent deletion, configurable retention, offline transcript storage and additional-device support are out of scope. Consult `md/SPEC.md` for the complete exclusion list.

Give concise progress updates and report actual evidence and limitations. Preserve unrelated owner changes and staged files. The owner authorized a maximum 30-minute Gate 2 read-only native-fit check. Its [initial findings](md/gate-2-findings.md) stop at the documented default disk-budget retention issue; the targeted owner-assisted follow-up confirmed inherited defaults and supported global budget disablement; complete archived-history retrieval and native backup coverage remain unverified. Offline Gate 2 history-contract preparation was subsequently authorized; its lossless-user-text blocker is recorded in the contract report. No Gate 2 runtime work, Gate 3/T12, Gateway contact, credential/configuration change, session creation/modification or cleanup is authorized. Actual T12 API/adapter tests must prove zero upstream dispatches for manipulated owner/agent/session/method/policy fields, enforce Discord/unrelated-session isolation and server-owned mappings, and preserve credential containment/RPC allowlists/Cortana policies/integrations. Gate 1 closure is not implementation or deployment approval. No staging, commit or push; the owner handles publication.
