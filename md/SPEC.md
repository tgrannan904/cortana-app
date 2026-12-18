# Spec: Cortana Native iPhone Application — V1 (Phase 4.1)

Status: Approved by the owner, including the final scope adjustments recorded below. Implementation planning is authorized; implementation requires separate approval of the plan.

Source: [Phase 4.1 handoff](Cortana_Phase_4_1_Codex_Handoff.md), supplemented by the owner's specification-review decisions. Those decisions supersede conflicting handoff wording. Final approval defers all streaming beyond V1, uses native accessibility without a formal VoiceOver acceptance gate, keeps testing proportionate and focused on integration changes, and permits independent mock-based development before OpenClaw discovery. Approval does not authorize production changes.

## Objective and current state

Build a private native iPhone client for the owner's existing Cortana OpenClaw agent. The client provides two-way text chat and recoverable, server-authoritative conversations while preserving Cortana's existing knowledge, calendar capabilities, authorization rules, and isolation boundaries.

This is a greenfield repository. At review time it contains the handoff, with no application source, build configuration, tests, or implemented API. Lume, OpenClaw, Shared Knowledge, calendar integration, Discord, Tailscale, and the alarm trigger are external systems described by the handoff, not locally verified implementations.

Success means the owner can install the app on the actual iPhone, use isolated Cortana conversations, recover complete visible history after disconnection or restart, and continue using existing production services without regression or broader agent authority.

## Approved architecture and scope

- Native Swift/SwiftUI iPhone app, using URLSession for networking.
- Private Tailscale HTTPS connectivity to a dedicated authenticated server API on Lume, which uses a verified local OpenClaw interactive interface.
- One fixed, server-controlled owner identity. Authentication credentials and device identity do not own conversations.
- Separate iPhone conversations from Discord; shared Cortana agent and existing persistent personal knowledge, without importing or exposing Discord history.
- Existing Cortana interactive capabilities and authorization rules, including permitted calendar and personal-knowledge writes. No added agent permissions or blanket additional app confirmation for every write.
- Lume is authoritative for history and conversation metadata. No persistent offline transcript cache or iCloud dependency.
- New server API and iOS source reside in this repository in separate directories, with independent build, test, and deployment processes. The server API remains operationally separate from the existing alarm service.
- Direct Xcode installation using the owner's existing paid developer team is sufficient. No App Store or TestFlight dependency.
- Existing proactive delivery remains on Discord. The existing alarm integration remains unchanged.
- Streaming responses are entirely deferred beyond V1. Use completed asynchronous responses with durable execution tracking.

The proposed adapter is a security boundary, not a generic gateway proxy. Tailscale connectivity alone does not authorize application requests. A successful gateway handshake alone does not prove safe agent/session binding.

## Required discovery gates and external dependencies

### Gate A: read-only OpenClaw verification

Before implementing the live OpenClaw integration, inspect the installed version's bundled documentation, help, configuration, and supported interfaces. This activity must make no production modifications. Do not run agent turns, create sessions, write synthetic records, restart services, alter configuration, or expose a new endpoint as part of read-only discovery.

Mock-based application development may proceed independently of this discovery after implementation-plan approval. Discovery is not a prerequisite for native UI, mock transport, synthetic fixtures, or local execution-state tests. All mandatory security and transcript-durability gates still apply before the corresponding live integration work.

Verify and record, without copying secrets or private content into this repository, logs, or ChatGPT:

1. Actual installed version and supported interactive transport; authentication and service identity requirements.
2. Server-enforced Cortana-only agent binding, app-specific session ownership, and separation from Discord and other agents.
3. Interactive tool-policy intersection and provenance; preservation of initialization, sandbox, user authorization, and tool restrictions. No reliance on prompts as access controls.
4. Complete, durable retrieval of original user messages and visible assistant responses, including after context compaction and service restart. Determine pagination, ordering, retention, and transcript recovery behavior.
5. Execution identifiers, status lookup, disconnect behavior, timeouts, error formats, concurrency, and retry semantics. Determine where an outcome can become uncertain.
6. How to retrieve completed visible responses while excluding tool/internal events, hidden reasoning, and system prompts. Streaming discovery is not a V1 requirement.
7. Least practical service authority and whether the interface can be used without direct edits to internal OpenClaw databases or inappropriate host privileges.

Any property not demonstrable through read-only inspection remains unverified. Later controlled tests need a separately agreed test plan and owner authorization where production activity is involved. Do not treat documentation claims as end-to-end security acceptance.

If secure session binding, policy preservation, or safe execution recovery cannot be established, stop and present the limitation and a safer alternative for approval. Do not substitute admin passthrough, Discord credentials, arbitrary command execution, or widened tool permissions.

### Gate B: transcript durability decision

First determine whether the supported OpenClaw history interface guarantees complete and durable visible transcripts. Context summaries or compacted histories do not satisfy this requirement.

If that guarantee cannot be established, present a design for a protected server-side transcript store on Lume for explicit owner approval before implementing it. The design must cover capture completeness, crash recovery, ordering, access control, archive behavior, backups, restoration, and prevention of duplicate visible messages. It must retain only original user messages and visible assistant responses, excluding hidden reasoning, internal system prompts, raw tool responses, and credentials. It remains separate from persistent Shared Knowledge and the alarm trigger database.

No speculative redundant transcript store is approved by this specification. If neither supported retrieval nor an approved store can meet the requirement, V1 acceptance is blocked.

### Other verification dependencies

- Verify the actual iPhone, installed iOS, local Xcode and SDK, developer team, bundle identifier, provisioning profile, and installation renewal requirements before choosing deployment settings. No older iOS compatibility, legacy fallbacks, iPad layouts, or other-device support is required.
- Verify installed Tailscale Serve syntax, existing configuration, path-prefix forwarding/stripping, route availability, and an available loopback port. `/app/v1` is a proposed prefix, not a verified deployment route. Preserve the existing root proxy and `/good-morning` behavior; never reset Serve configuration as a shortcut.
- Verify the handoff's external host, bindings, paths, versions, account permissions, tailnet device grant, agent policies, initialization procedure, and exact conversational Good Morning request before relying on them. Device addresses and registrations may change.
- Consult the prior technical handoff referenced by the source if necessary to establish previously accepted calendar/knowledge behavior; its contents are not present here. Do not invent missing standing instructions.
- Verify existing Lume/OpenClaw backup coverage, storage locations, access controls, recovery procedure, and inclusion of new state. Identify material gaps and propose changes only when necessary.
- Verify supported payload/context limits before finalizing API bounds. Backend language/framework and exact OpenClaw transport remain decisions for approved planning informed by discovery.

## Functional requirements

### Installation, enrollment, and credentials

- Install and run on the owner's actual iPhone; support simulator-based development where practical.
- Manual owner enrollment, credential issuance, rotation, and revocation. No public registration, multi-user management, self-service recovery, or multi-device enrollment workflow.
- Use a new high-entropy, revocable app credential, provisioned out of band. Never reuse or transfer the existing alarm credential or expose gateway credentials to iOS.
- Store the application credential in device-only Keychain storage accessible while unlocked. Never put credentials in source, build settings, URLs, preferences, logs, fixtures, or the app binary.
- Rotation, revocation, reinstallation, and device replacement preserve the fixed owner's conversations and personal knowledge. A replacement device requires manual enrollment and any necessary owner-managed tailnet changes; the app does not manage Tailscale policy.
- After revocation, subsequent authenticated operations using that credential are rejected, including operations on an existing connection. Revocation must not delete history or knowledge. It does not promise rollback of an already authorized turn or its effects.
- Settings expose connection/enrollment state and credential replacement/removal without displaying stored credentials. Removing a local credential does not claim to revoke it on the server.

### Conversations and history

- Create, list, open, rename, archive, browse archived conversations, and restore conversations. Use bounded pagination for active/archived lists and messages, with stable ordering and no skipped or duplicate records during traversal under documented consistency rules.
- Each new conversation maps to a fresh server-controlled Cortana session, distinct from Discord and other app conversations. Existing first-message initialization retrieves operating preferences and relevant context; successful initialization is normally silent and failures are disclosed. Existing failure policy must be verified and preserved.
- Titles are bounded, validated plain text; duplicate titles are allowed because opaque IDs identify conversations. Default titles must not require extra agent calls or expose message contents outside the conversation.
- Archive/restore changes app metadata only. It must not mutate or delete underlying OpenClaw sessions or Shared Knowledge, or alter retention behavior. Archived conversations remain readable; restore before sending another message. An already accepted turn may finish after archiving and remains associated with that conversation.
- Retain complete original user messages and visible assistant responses, including formatting, independently of OpenClaw context compaction. History remains available after app/API/gateway restart, credential replacement, and device replacement, subject to infrastructure availability and backup recovery.
- No automatic expiration of active or archived history. No permanent deletion or configurable retention engine in V1.
- History is distinct from persistent personal knowledge. Chat retention does not itself publish or write content to Shared Knowledge; existing authorized agent tools govern those writes.
- Do not expose internal prompts, hidden reasoning, raw tool-event payloads, or other agents'/Discord transcripts through history APIs. Synthetic acceptance data must not contain credentials; the system must never introduce authentication secrets into transcripts. Do not claim it can reliably detect every secret a user manually types.

### Sending messages and execution recovery

- Support text-only user messages and visible assistant replies. Reject blank, malformed, or oversized submissions with clear errors before dispatch.
- Use stable request identities and durable server-side execution tracking. Repeating the same request identity with the same payload must not start another turn; reuse with a different payload must be rejected. Identity scope and deduplication retention must prevent a replay from silently becoming a fresh write-capable turn.
- Persist acceptance before claiming acceptance. Distinguish accepted/pending, running, completed, known failed, and uncertain outcomes; distinguish transport receipt from completion and from confirmation of tool effects.
- Continue an accepted turn when the app backgrounds, closes, or loses connectivity. On reopening/reconnection, recover server execution status and the final visible response without resubmitting the turn. Recovery must not depend on a persistent local transcript.
- After a server/gateway crash or an ambiguous dispatch boundary, reconcile through supported execution/history mechanisms when possible. Otherwise retain an explicit uncertain state and require owner review; never automatically re-execute an uncertain turn. Exactly-once downstream tool effects are not promised.
- Serialize execution per conversation or reject overlapping submissions explicitly; do not run conflicting turns in the same conversation. Different conversations must not share turn state or replies.
- No persistent offline send queue, automatic submission of unsent text after relaunch, or guaranteed iOS background networking. Unsent drafts may be lost when in-memory state is discarded.
- Closing or archiving a conversation is not a cancellation command. A V1 cancellation feature is not required. Timeouts and UI navigation must not imply an accepted operation was canceled.
- V1 returns completed asynchronous responses only, recovered through durable execution status. Do not render hidden reasoning or internal events as assistant messages. Do not implement streaming transports or partial-response UI.

### Native interface and Good Morning

- Provide chat/composer, active conversation list, archived conversation view with restore, new conversation, rename/archive controls, settings, and connection/error status.
- Show loading, empty, unavailable, authentication failure, pending, failed, uncertain, and recovered states without fabricated messages or success claims. Offline, missing Tailscale, and unreachable Lume must not silently submit work.
- Support light/dark appearance, standard native accessibility features, accessible control labels, and system text scaling. Formal VoiceOver acceptance testing is not a V1 gate.
- Provide a clearly labeled Good Morning quick action in the selected active iPhone conversation. It sends the verified established on-demand conversational request through the ordinary message/execution path and existing interactive authorization rules.
- Explain any write-capable effect in quick-action labeling/help. Good Morning must not call the alarm endpoint, trigger the once-per-Central-day Discord briefing job, or change schedules. Its repeated use is governed by ordinary chat request identities, not the alarm service's daily deduplication.
- Preserve native device security and optional system app locking. Obscure conversation content before app-switcher snapshots. No custom Face ID/passcode lock.

### Markdown and external links

- Render standard text formatting, headings, tables, lists, inline code, and fenced code blocks. Treat all assistant-generated content as untrusted data.
- Disable remote images, embedded HTML, executable content, and automatic external resource loading. Unsupported content must not execute or cause network requests.
- Open only validated HTTPS links after explicit confirmation displaying the destination hostname. Reject unsupported schemes, malformed destinations, and URLs containing embedded authentication credentials. Display the actual parsed destination rather than trusting link label text.
- Use the system browser. Never attach app credentials, authentication headers, referrer conversation content, or other private context. Do not automatically enrich an external URL with conversation information. Explicitly opening a link necessarily sends that URL to its destination; confirmation must make the destination visible.

## API and security requirements

The handoff's illustrative operations remain the contract scope: authenticated minimal readiness; conversation create/list/rename/archive/restore; message history; submit a message; and recover execution status. Exact routes, schemas, and transport are deferred to approved design. Do not implement irreversible deletion under an ambiguous DELETE contract.

- All app routes, including readiness, require authentication. Responses expose only information needed by this client.
- Accept opaque conversation/execution IDs, validated text, supported metadata, bounded pagination, and request identity. The server maps IDs to the fixed owner and Cortana session.
- Never accept client-selected owner/agent/session identity, gateway methods, models/providers, tool policies, delivery targets, message roles/system instructions, executable tool calls, shell arguments, or generic passthrough payloads.
- Check ownership and app namespace on every conversation, message, and execution access, including archived records. Unknown/manipulated IDs must fail without revealing other namespaces.
- Validate JSON schemas and content type; enforce body/title/message/page limits, rate limits, timeouts, and bounded execution concurrency. Document exact numeric bounds before implementation of the relevant contract and test boundaries. Configure client and server consistently; do not silently truncate accepted messages.
- Bind the new service to loopback behind private Tailscale HTTPS. Use normal trusted TLS validation. No public Funnel, port forwarding, new tailnet SSH exposure, disabled certificate verification, or widened tailnet grants.
- Prefer a constrained service identity. If the OpenClaw service account is necessary, document broader host authority and constrain writable paths, process invocation, and systemd permissions. Demonstrate absence of shell interpolation. Do not relax gateway binding, agent sandbox, or tool policy.
- Protect credentials and persistent state from unrelated users/processes as practical. Keep SQLite/state, backups, and logs outside web-served paths. Use supported OpenClaw APIs/CLI; no direct internal database edits.
- Use bounded operational log retention, correlation IDs, and safe error categories. Exclude credentials, conversation contents, raw prompts, private calendar data, raw tool outputs, and stack traces from client errors and operational logs. Audit debug/crash reporting and HTTP logging for leaks.
- Prevent accidental writes from read-only prompts and untrusted content through the existing enforced tool/authorization rules and negative tests. App labels or prompts alone are insufficient authorization controls.

## Device privacy, persistence, and recovery

- No persistent app-managed transcript cache, disk-backed HTTP response cache containing messages, transcript debug files, analytics/session recording, or iCloud transcript synchronization. In-memory display state is allowed.
- Audit app-created logs, temporary files, URL caching, and app-switcher snapshots for conversation leakage. Do not promise forensic elimination of OS-managed memory or system artifacts outside app control.
- On authentication failure or local credential removal, prevent further access and clear in-memory private display state. Server history remains intact.
- Include app metadata, durable execution tracking, complete visible history, and necessary recovery relationships in existing Lume/OpenClaw backup coverage. Archive state and owner identity must survive restoration.
- Reuse existing backup infrastructure; do not build a separate backup system or impose formal RPO/RTO targets. Document actual coverage, protection, material gaps, and manual owner-assisted restoration. Do not claim backups exist or are recoverable until verified.
- Protect any credential material required for recovery through the existing appropriate secret-handling process, or document reissuance after restore. Ordinary repository/test artifacts must contain no secrets or private transcripts.
- Demonstrate restoration with approved synthetic data in an isolated location. Do not overwrite production state to test recovery.

## Preservation constraints

Preserve the handoff's current production behavior, subject to read-only verification:

- Existing gateway loopback binding; Cortana-only authority; no delegation to other agents; existing global denials, elevated-tool disablement, sandbox and network policy.
- Existing calendar boundaries: separately read four authorized calendars; managed Cortana appointment writes only under current constraints; personal/family read-only; restricted HITRUST work-block writes without deletion. Preserve pagination, America/Chicago boundaries including DST, readback, authorization, and conflict handling.
- Existing personal-cortana knowledge area, restricted sensitivity/type, draft-only permissions and no cross-area access or publication.
- Existing alarm trigger service, dedicated credential and daily-state database; root routing and `/good-morning` semantics; uncertain-outcome handling and America/Chicago daily deduplication. Do not use its database for app state.
- Existing disabled 7 a.m. job remains disabled; Sunday/Wednesday evening jobs and Discord sessions/delivery remain unchanged. Do not delete, edit, or force-run these jobs to exercise the new app.
- Phase 3 real morning acceptance remains an external outstanding item, not proof of Phase 4.1 completion and not a prerequisite for developing against mocks.

## Project conventions and commands

Intended structure: `ios/` for native source and tests; `server/` for the dedicated app API and tests; `md/` for all repository Markdown documents except root `AGENTS.md`, including contract/discovery/operational records, the source handoff, this approved specification (`md/SPEC.md`), and the implementation plan (`md/PLAN.md`). These responsibilities do not prescribe implementation order or a task plan.

No executable app build/test commands exist yet. The approved plan must establish full copyable commands with actual project/scheme/runtime names for simulator build, iOS tests, server checks/tests, and local server development. Verify signing and device installation commands locally. Do not invent working commands or substitute successful mock tests for live acceptance.

Use Swift naming/native concurrency conventions for the client; explicit typed transport models and dependency-injected networking for deterministic tests. Establish backend formatting/type conventions after runtime selection. Keep API input validation and execution-state transitions explicit; avoid unnecessary dependencies or shared framework packages. No implementation-style code sample is included because implementation code is outside this review's authorization.

## Measurable acceptance and testing

Use synthetic fixtures for automation. Record actual commands, pass/fail counts, device/OS/build versions, and limitations. No arbitrary coverage percentage or latency SLA is required; security and lifecycle behavior must be demonstrated, not inferred from a happy-path chat.

Keep acceptance proportionate to this single-user personal application. Reuse previously accepted infrastructure and plugin evidence when it still applies, documenting its source and relevance. Focus new regression tests on behavior affected by the new integration and material changed assumptions. Do not rerun complete infrastructure/plugin suites, repeat disruptive production tests, or introduce a formal accessibility audit merely to satisfy this document. Reused evidence cannot establish a new app/session boundary or other integration behavior it did not cover.

| ID | Required evidence |
|---|---|
| A1 | Record Gate A findings and supported interface constraints before live integration implementation; stop for unresolved isolation/policy/recovery failures. Obtain transcript-store design approval if Gate B requires it. |
| A2 | Build and install on the verified owner iPhone; launch, enroll manually, and complete text chat over both home Wi-Fi and cellular with Tailscale active. Record actual provisioning/renewal constraints. |
| A3 | With synthetic data, create at least two distinct app conversations, interleave turns, rename one, paginate lists/history across at least two pages, archive it, read it in Archived Conversations, and restore it. No messages cross conversations. Archive/restore produces no OpenClaw session/knowledge mutation. |
| A4 | Recover exact original user and visible assistant messages after app/API/gateway restart and verified context compaction. Include Markdown and multi-page history. Do not trigger production compaction merely to test this without approval. |
| A5 | Disconnect/terminate the app during an accepted turn, reopen, and recover final status/response. Duplicate submission of the same identity starts at most one turn; conflicting reuse is rejected. Test a crash around dispatch: an unresolvable outcome is visible as uncertain and is never automatically re-executed. |
| A6 | Overlapping submissions to one conversation are serialized or explicitly rejected. Accepted work completing after archive remains recoverable. Failure to persist acceptance/completion never produces a false success or an automatic duplicate write. |
| A7 | Rotate and revoke synthetic app credentials: rejected credentials cannot perform new operations; a replacement credential for the same owner retrieves prior histories. Reinstall/re-enroll and device-replacement procedure preserve owner history; revocation does not delete data. Inspect Keychain accessibility and absence of credentials in source/build/logs. |
| A8 | Automated negative tests reject unauthenticated/malformed/oversized requests, manipulated owner/agent/session/execution IDs, unsupported roles/methods/tool policies, and cross-agent/Discord access. Test each configured size/rate/concurrency boundary and safe error behavior. |
| A9 | Missing Tailscale, offline network, unavailable Lume, TLS failure, unauthorized credentials, timeout, and uncertain execution yield distinct actionable states where distinguishable. No fabricated response, offline auto-send, or credential-bearing error output. |
| A10 | Render a fixture covering tables, lists, emphasis, inline/fenced code, unsafe HTML, images, malformed links, and unsupported schemes. Unsafe content loads no external resource. HTTPS confirmation shows the parsed hostname; system-browser opening sends no app authentication or appended private context. |
| A11 | Check light/dark appearance, native accessibility labels and system text scaling on core flows; app-switcher snapshots obscure conversations. Inspect app-managed persistent storage and HTTP/logging configuration for transcript leakage. No custom lock or formal VoiceOver test gate is present. |
| A12 | Reuse applicable accepted plugin evidence. Under an owner-approved test plan, verify initialization and representative authorized calendar/knowledge interactions through the new app boundary with synthetic records, readback/cleanup where writes occur, and no duplicate effects. Focus new negative tests on app/session isolation and preservation of existing authorization; do not repeat complete plugin acceptance suites. |
| A13 | Document existing backup coverage and material gaps; restore synthetic app data/history/identity/execution/archive relationships using the existing mechanism in isolation. Demonstrate complete visible history after restoration. |
| A14 | After separately approved deployment, verify new routing, isolation and service recovery, and preservation of affected existing behavior. Reuse applicable private-network, alarm, gateway and plugin evidence; check changed routes/configuration and representative affected paths. Reuse existing reboot evidence where applicable and exercise new-service reboot behavior only under an agreed plan. Do not rerun unrelated suites, force briefing delivery, or change records/schedules for regression checks. |

Client/API unit and integration tests should focus on state transitions, validation, Markdown safety, credential/error handling, pagination, idempotency, concurrency, and crash/recovery boundaries introduced by this app. Mock transport tests support independent local development but cannot prove live OpenClaw scoping or policy preservation. Use a proportionate combination of new integration/manual evidence and applicable previously accepted evidence for live policy, backup recovery, routing, and device acceptance.

## Boundaries and approval gates

**Always:** preserve approved decisions and existing production restrictions; complete read-only discovery before live OpenClaw integration, while allowing independent mock-based development; use synthetic tests and supported interfaces; protect secrets/content; report uncertainty; run proportionate relevant checks and record results; keep small reviewable changes once implementation is approved.

**Ask first:** implementation before explicit plan approval; fallback transcript-store design/implementation; production deployment, service restart, routing/security-policy changes, live calendar/knowledge writes, or other production tests needing an agreed test plan. Approval of this specification is not blanket production authorization. Any proposed expansion of agent authority or product scope requires specification review rather than an implementation shortcut.

**Never:** copy secrets/private data into Git, fixtures, logs, or ChatGPT; expose generic OpenClaw/admin/tool access; weaken TLS, gateway binding, sandbox or tailnet isolation; reuse the alarm token/store; mutate production during the read-only gate; silently retry an uncertain execution; claim permanent deletion or guaranteed exactly-once effects; overwrite unrelated apps, signing identities, or production backup state.

## Explicitly out of scope

- Rebuilding Cortana, OpenClaw, Shared Knowledge, calendar integration, Tailscale, or the alarm service; migrating/refactoring that service.
- Phase 4.2–4.8: two-way voice, custom voices/personality, Siri/Action Button, task management, GPS/maps/traffic, email/travel, and advanced calendar capabilities.
- Phase 5 reminders, native push, proactive-delivery migration, and new automation scheduling. Existing Discord delivery remains.
- Permanent conversation deletion, configurable retention, automatic transcript expiration, publication or cross-area knowledge access.
- Persistent offline transcripts, offline send queue, iCloud synchronization, attachments/uploads, rich embedded media, executable content, or message editing/regeneration features.
- Public distribution/registration, multi-user management, self-service recovery, multi-device enrollment management, custom biometrics/app locking, older-iOS support, iPad-specific layouts, and additional device targets.
- All streaming responses, additional convenience quick actions beyond Good Morning, turn cancellation, a separate backup platform, formal RPO/RTO, formal VoiceOver acceptance testing, shared framework packages, or separate source repositories.

## Open questions and approval state

Product clarification questions raised during this review are resolved. The external verification items above remain explicit gates, not assumed facts or permission to alter production. Technical contract bounds, runtime selection, exact commands, deployment details, and any required fallback transcript-store design must be reviewed in their authorized phase.

The owner has approved this specification and `md/PLAN.md`. Final plan adjustments authorize early read-only OpenClaw discovery alongside local verification, simulator progress independent of phone signing/provisioning, and an owner visual-design review after the initial native shell. Minimal non-content local request metadata may be persisted to recover original request identity after closure/disconnection before acknowledgement; no message contents or local transcript database. These adjustments do not change the remaining scope or mandatory live-integration, transcript-store and production-change gates.
