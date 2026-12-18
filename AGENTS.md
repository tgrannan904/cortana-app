# Agent guide: Cortana iPhone application

## Purpose and sources of truth

We are building Phase 4.1: a private native iPhone client for the owner's existing Cortana OpenClaw agent. This repository is intentionally greenfield. The production OpenClaw environment runs externally on Lume; local repository contents are not production state.

Read these documents before working:

1. [SPEC.md](md/SPEC.md) — approved V1 requirements, exclusions, acceptance criteria and security gates.
2. [PLAN.md](md/PLAN.md) — approved implementation plan, task dependencies and checkpoints.
3. [Cortana_Phase_4_1_Codex_Handoff.md](md/Cortana_Phase_4_1_Codex_Handoff.md) — historical architecture and operational context. Later owner decisions and the approved specification supersede conflicting handoff instructions.

Follow the owner's current instructions and existing approvals. Do not infer authorization from the handoff's historical approval status or its embedded first prompt.

## Current status and next step

- Specification review and clarification are complete. `md/SPEC.md` is approved, including the final scope reductions.
- `md/PLAN.md` is approved with early read-only discovery, simulator-first progress, an owner visual-design review after the initial shell, and recovery of request identity before submission acknowledgement.
- T1 initial verification, T2 mock contract, and T3 native shell are complete; physical-iPhone installation/testing and signing are now owner-confirmed. D1 remains access-blocked before installed-interface inspection. See [development verification](md/development.md), [OpenClaw discovery](md/openclaw-discovery.md), and [T3 review](md/t3-review.md).
- The owner approved T3 physical-device testing, resolved signing/Developer Program agreement, and visual design. T4–T7 are complete; the owner subsequently completed the physical-iPhone walkthrough and accepted C3. Final simulator verification: 46 unit + 7 UI tests pass (53 total), no skips; signed Debug tests and Release simulator build succeed. No live integration exists.
- Simulator development must not wait on physical-device signing/provisioning. Minimal non-content request markers may be persisted for recovery; no transcript database or offline message queue.
- C3 is accepted. Prepare D1 commands for the owner to execute manually on Lume and await sanitized results; see [discovery packet](md/d1-discovery-commands.md). Do not start T8 or live integration. All live-integration, fallback transcript-store and production-change gates remain in force.

Update this status as actual approvals and work occur. Keep plan checkboxes and evidence accurate; do not mark proposed architecture or unverified external behavior as implemented.

## Repository conventions

- **Root `AGENTS.md` is the only Markdown file permitted at the repository root. All other repository Markdown documents belong in `md/`, including the specification, plan, and future operational records.** Do not create a separate Markdown documentation tree.
- TDD is mandatory for new functionality, business logic, behavioral changes and bug fixes: write and run failing tests first, implement the minimum, then refactor and run regression checks. Record RED/GREEN evidence; never write retrospective tests to justify existing behavior.
- The approved visual reference is `design/Cortana_UI_Mockup.html`; build native SwiftUI, not a web wrapper.
- Application source/project/tests: `ios/`. Intended dedicated API source: `server/`, which has not been created.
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
- Record real commands, test counts, device/build details and limitations as projects are established. Actual simulator build/test/install commands are in `md/development.md`; server commands do not exist yet. Never report placeholders or unrun checks as passing.
- Never place secrets, credentials, private transcripts/calendar data or raw internal outputs in Git, fixtures, logs or ChatGPT. Bound operational log retention and exclude conversation contents.

## Scope discipline and collaboration

Use the spec-driven sequence: approved specification, approved plan, then small verifiable implementation tasks. Ask necessary clarifying questions one at a time. Preserve approvals and user corrections across sessions; do not add requirements or expand V1 scope.

Streaming is entirely beyond V1. Voice, Siri/Action Button, native push/reminders, proactive-delivery migration, GPS/maps, email, advanced calendar capabilities, multi-user/public distribution, permanent deletion, configurable retention, offline transcript storage and additional-device support are out of scope. Consult `md/SPEC.md` for the complete exclusion list.

Give concise progress updates and report what changed, what was checked, and any actual blocker. Leave unrelated owner changes and staged files intact. The owner explicitly authorizes committing the accepted C3 checkpoint and pushing the completed work to GitHub. This supersedes the earlier no-push instruction for this checkpoint only. No deployment or follow-on roadmap work is implied. T3 visual review and T4–T7 implementation are complete and C3 is accepted; the current instruction permits D1 command preparation only, not T8 or production changes.
