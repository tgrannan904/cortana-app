# Cortana — Phase 4.1 Native iPhone Application
## Technical handoff for Codex

**Checkpoint:** December 17, 2026 (America/Chicago)  
**Owner:** Travis Grannan  
**Project:** Building Multi-Agent  
**Status:** Requirements approved; implementation not started. Phase 3 is deployed and controlled tests passed; real morning-alarm acceptance remains outstanding.

## 1. Working agreement

Build a private, native iOS client for the existing Cortana OpenClaw agent. Do not rebuild Cortana, the calendar plugin, Tailscale, or the alarm integration. Prioritize small, verifiable increments over elaborate infrastructure.

Travis has Xcode on his Mac, an active Apple Developer Program membership, and prior App Store experience. He wants Codex to implement and test the iOS project in his local development environment. The production Lume VM is separate. Do not assume the Mac workspace or Codex environment is the live VM. Travis executes or explicitly authorizes production changes. Do not make a production deployment, restart shared services, change a security policy, or perform real calendar/knowledge writes without an agreed test plan and owner approval.

Start with a minimal native build that installs on the owner's iPhone. No App Store submission, public distribution, or TestFlight dependency is required for V1. Use the existing paid developer team and automatic signing if appropriate; select the actual team and bundle identifier locally, not guessed values. No need to change unrelated apps or signing identities. Development installations have signing/provisioning renewal requirements; verify the actual profile lifecycle.

Use Git, small commits, read-only discovery before changes, synthetic data in automated tests, backups and rollback instructions for deployment. Never copy secrets, private transcripts, real calendar data, OAuth credentials or gateway tokens into source, Git, logs, test fixtures or ChatGPT. Provide concise test counts and the next action at each checkpoint.

## 2. Approved product decisions

| Decision | Approved outcome |
|---|---|
| Application | Native Swift/SwiftUI iPhone app |
| Conversation continuity | Separate iPhone conversations from Discord; shared Cortana agent and persistent personal knowledge |
| Authority | Full **existing** Cortana interactive capabilities; no additional agent permissions |
| Notification delivery | Keep existing proactive delivery through Discord throughout Phase 4 |
| Conversation organization | Multiple conversations; start new, browse history, rename and remove conversations from the app |
| Conversation storage | Lume is authoritative; no persistent offline conversation cache or iCloud dependency in V1 |

V1 requirements: two-way text chat, multiple conversations, server-side conversation history, Markdown formatting, connection/error status, secure Keychain-backed credentials, Good Morning quick action, light/dark appearance. Streaming is desirable **if** the verified OpenClaw interface supports secure streaming; a normal completed response is acceptable initially. The user expects native interaction, not a replacement for the agent itself.

A new conversation starts with a fresh iPhone-specific session and uses the established Cortana initialization procedure. Do not conflate shared durable knowledge with shared conversation messages. Preserve existing Discord sessions and history; do not import or expose them in the app. No persistent transcript data on the device in V1. In-memory display state is fine. If Lume, internet or Tailscale is unavailable, show a clear unavailable state; do not silently fabricate data or submissions.

Conversation deletion policy needs care: app-level removal/archive is acceptable for V1 unless safe, scoped deletion of underlying session data can be verified. Make actual semantics clear to the user; do not promise permanent erasure. Do not delete other sessions or shared knowledge.

Initial UI: simple chat view with composer, conversation list/new conversation, rename/remove, settings, connection status. Good Morning can initially be a clearly labeled quick action that sends the established on-demand conversational request inside the selected iPhone conversation. Distinguish this from the existing read-only Discord briefing trigger (which remains once per Central day). Do not wire a button to a side effect without clearly communicating it. Illustrative quick actions such as My Schedule and This Week can be added once the chat flow is proven.

## 3. Scope and roadmap

Phase 1 Automated Briefings: complete. Phase 2 Personal Calendar Management: complete (618 automated tests plus live and Discord acceptance). Phase 3 iPhone Alarm Integration: deployed, awaiting real morning use. Preserve original Phase 4 ordering:

- 4.1 Dedicated iPhone application (this handoff)
- 4.2 Two-way voice conversation
- 4.3 Customized voice and personality
- 4.4 Siri and iPhone Action Button integration
- 4.5 Personal task management
- 4.6 GPS, maps and live traffic
- 4.7 Email integration and travel assistance
- 4.8 Advanced calendar management (recurrence, editing details, invitations)

Phase 5 Intelligent Reminders is deliberately deferred. Owner approved adding native notifications and migration of proactive Discord delivery to the app in Phase 5, not 4.1. Existing Discord interface may remain optional afterward. Proposed updated Phase 5 ordering: reminder preferences; standalone reminders; appointment-specific reminders; departure notifications; location-aware reminders; automated scheduling/tracking; rescheduling/cancel/deduplication; native iPhone push (5.8); migrate proactive Discord delivery (5.9); acceptance/deployment (5.10). Do not start any of these future capabilities now.

## 4. Existing production architecture

Observed on Lume, not assumed present on the Mac:

| Component | Existing state |
|---|---|
| VM | Lume-hosted Ubuntu 24.04, VM name openclaw, OS hostname lume |
| Service account | openclaw, home /home/openclaw, UID observed 996 |
| OpenClaw | 2026.10.8 (dc2523e), user-local |
| Gateway | systemd user unit openclaw-gateway.service, 127.0.0.1:18789 and ::1:18789 |
| CLI | /home/openclaw/.openclaw/bin/openclaw |
| Node | /home/openclaw/.openclaw/tools/node-v24.22.1/bin/node |
| Main config | ~/.openclaw/openclaw.json |
| Cortana agent | cortana; workspace ~/.openclaw/workspace-cortana (verify actual config) |
| Discord | #pa-cortana, channel:1581502887257833665 |
| Local documentation | ~/.openclaw/tools/node-v24.22.1/lib/node_modules/openclaw/docs |
| Scheduler store | ~/.openclaw/state/openclaw.sqlite; use supported CLI/API only |
| Shared Knowledge | /home/openclaw/shared-knowledge/releases/v5-5812bda; production DB /home/openclaw/shared-knowledge/production/shared-knowledge.sqlite |
| Calendar plugin | /home/openclaw/cortana-google-workspace/releases/v0.4.0 |

OpenClaw other agents (master-chief, hannibal, norm) have separate roles and authority. Cortana cannot delegate to them. Global deny includes automation management, exec and process; elevated tools disabled. Existing sandbox and tool policy must remain intact (read-only workspace, rootless Docker, no network inside sandbox, existing per-agent allow/deny). Do not give the iPhone generic access to OpenClaw admin or tool APIs.

Cortana's personal knowledge is restricted to working documents in Area personal-cortana, restricted sensitivity, personal-knowledge type. Existing interactive tools allow authorized draft discovery/get/create/update/append; no publication or cross-area access. Mandatory first-message initialization retrieves current operating preferences and relevant context; failures must be disclosed, successful initialization normally silent. App-created sessions must preserve this behavior.

Calendar integration: read four authorized calendars separately; Cortana's own appointment calendar supports managed appointment creation, rescheduling and cancellation under existing tool constraints; personal and family calendars read-only. HITRUST manual schedule has restricted work-block creation/update under existing standing instructions, no deletion. No live employer feed; screenshots may be stale. Read pagination uses pageSize 20 and explicit correct America/Chicago date boundaries. Existing tools and restrictions must be reused, not copied into the app or widened. Writes require existing owner authorization semantics, verified readback, and conflict handling. No arbitrary REST access, credential export, bulk delete or new calendar capabilities.

Relevant prior reference: Cortana_Technical_Handoff(1).md (Dec 17), Library ID libfile_3f4cd7963a38819183b8a4e2c09c077a. Its Phase 3 status is superseded by this document. Use it for details of previously accepted calendar/knowledge behavior, not to redo earlier phases.

## 5. Phase 3 deployed integration — preserve unchanged

Tailscale 1.106.6 is installed on Lume and connected to the owner's personal tailnet. iPhone iphone182 has 100.76.164.32; Lume 100.86.171.70. These are observed stable device IPs until re-registration or reassignment. Other stale registrations were removed. Current visual access policy is a single TCP 443 grant from iPhone IP to Lume IP; no wildcard allow-all rule. DNS/route acceptance and Tailscale SSH disabled, no advertised subnet routes, shields-up disabled after configuring the restricted grant. Standard SSH exists on Lume's LAN interface; do not open port 22 through the tailnet. Ordinary Wi-Fi and cellular operation tested. Safari negative checks for gateway/SSH passed but are not exhaustive TCP isolation tests.

Private HTTPS host: https://lume.taild3932c.ts.net (tailnet only, no public Funnel). Serve currently proxies root to http://127.0.0.1:18790. TLS hostname is published in certificate transparency logs; do not infer public access. No router port forwarding. Preserve private routing and the single device grant.

Trigger service:
- /home/openclaw/cortana-iphone-trigger/trigger.py (Python standard library).
- /home/openclaw/cortana-iphone-trigger/auth.token, existing dedicated 256-bit credential: never print, reuse or transfer into the new application.
- /home/openclaw/cortana-iphone-trigger/trigger.sqlite, existing daily state DB: never use for app conversation storage.
- ~/.config/systemd/user/cortana-iphone-trigger.service, enabled; user lingering enabled; loopback binding 127.0.0.1:18790.
- POST /good-morning, Authorization: Bearer <existing token>, no user-supplied payload or destination. Fixed job ID c36067b5-f8c6-4930-b514-b9f69e0c489a.
- 202 accepted/already_running, 200 already_delivered, 401 unauthorized, 409 requires_review for uncertain prior execution. Persistent duplicate tracking by America/Chicago calendar date. 405 on GET. Recovery marks interrupted running records uncertain; no automatic ambiguous retry. Do not promise exactly-once delivery.
- 30/30 automated tests passed, real authenticated delivery/duplicate suppression/service restart/VM cold start verified, authenticated iPhone and locked alarm path verified (duplicate response). Last live delivery state 2026-12-17 delivered.
- Phone shortcuts Cortana - Good Morning (authenticated POST to existing endpoint) and Cortana - Morning Alarm (Any Alarm Is Stopped, local phone time HHmm between 400 and 1159, runs Good Morning, no confirmation; temporary testing notification should be off). No snooze trigger.

Existing morning job is retained as an on-demand agentTurn and recurring 7 a.m. execution is disabled: enabled=false, nextRunAtMs=null; owner CLI force-run verified delivers and leaves disabled; reboot verified. Do not delete the job, enable its schedule, or change its payload. Dedicated briefing allowlist: knowledge_draft_list, knowledge_draft_get, calendar_list_calendars, calendar_list_events, calendar_get_event. Separate Sunday 10 p.m. and Wednesday 10 p.m. Central briefings remain unchanged (jobs 53948b5d-4c28-4a77-9014-67131a82db48 and 48baabf4-12c6-43e1-9a03-ed33357aaacb respectively). Phase 3 real morning acceptance is pending December 18; no dependency for native app development.

Rollback backup before disabling schedule: ~/.openclaw/backups/pre-alarm-cutover-20261217T192933Z/job.before.json. Prompt correction backup: ~/.openclaw/backups/pre-morning-prompt-20261217T071731Z. Do not restore blindly. If alarm failure warrants rollback, owner can explicitly re-enable the same existing job; account for possible duplicates during overlap.

## 6. Proposed API architecture (not implemented)

iPhone SwiftUI / URLSession -> private Tailscale HTTPS -> dedicated authenticated Cortana app API -> verified local OpenClaw interactive interface -> existing Cortana agent with existing interactive policy.

Keep a distinct iOS repository and separate server-side integration from the alarm service. Reuse Tailscale connectivity but not its old alarm bearer credential. Create a new high-entropy revocable credential scoped to this app (owner provisions it out of band). Store it in Keychain on the device, protected server-side on Lume. Do not hardcode credentials in the app binary, source, build settings, URL, or logs. Do not expose gateway credentials to iOS. Use normal trusted TLS validation, no disabled certificate checks. Prefer a separate loopback port (verify availability), private path-prefix routing e.g. /app/v1 on current Serve host, and preserve root proxy /good-morning. Path and port are proposed, not yet approved or tested. Verify installed Serve syntax, path forwarding/stripping behavior and status; never reset existing Serve configuration to deploy the new service.

Use narrowly scoped endpoints (illustrative contract; refine after verifying gateway capabilities):

| Method/path | Purpose |
|---|---|
| GET /app/v1/health | Authenticated minimal readiness |
| GET /app/v1/conversations | List only owner app conversations, bounded pagination |
| POST /app/v1/conversations | Create a new app conversation |
| GET /app/v1/conversations/{id}/messages | Read app-owned conversation messages, bounded pagination |
| POST /app/v1/conversations/{id}/messages | Send bounded user message, return final assistant response or documented execution ID |
| PATCH /app/v1/conversations/{id} | Rename app conversation only |
| DELETE /app/v1/conversations/{id} | Scoped app removal/archive; disclose semantics |

No passthrough endpoints. Never accept client-supplied agent ID, arbitrary session key, gateway method, tool allowlist, provider/model, delivery target, role/system instruction, tool calls or shell arguments. Client conversation IDs are opaque. The server validates the authenticated owner/app scope and maps each conversation to a server-controlled Cortana-only session identifier; reject unknown/manipulated IDs. Distinct sessions from Discord. Use actual OpenClaw transcript/session storage through a supported API when possible. If additional metadata persistence is needed, propose a bounded SQLite mapping store; avoid storing a redundant transcript unless supported retrieval cannot meet requirements and owner approves a specific approach. No direct edits to internal OpenClaw DBs. Back up any new state and validate restoration.

Before choosing a transport, inspect the installed OpenClaw version's bundled docs/help, supported interactive agent execution APIs, identity/session semantics, tool policy intersection/provenance, message history APIs, streaming and response format. Do not assume an endpoint exists from an unrelated release. Test with synthetic data. A successful generic gateway handshake is not proof of agent scoping. If an interface would bypass Cortana boundaries, impersonate other users, give elevated authority, or cannot reliably bind sessions to Cortana, stop and propose a safer alternative before exposing anything. Do not use Discord bot tokens, generic webhook access, raw admin RPC forwarding, elevated exec, or caller-controlled tool policy as shortcuts.

Initial implementation should use a fixed allowlist of application routes and existing Cortana interactive authorization, request size/time/concurrency limits, explicit JSON schemas, authenticated server responses, non-sensitive operational logs, rate limiting appropriate for one owner, fail-closed handling, and stable request IDs to prevent duplicate message execution on retries (particularly important for write-capable calls). Serialize turns within a conversation or explicitly reject overlaps. Unknown execution outcome is not automatic retry authority. Return safe actionable errors; never expose raw stack traces, prompts, credentials or internal tool outputs unnecessarily. Do not claim definitive delivery on acceptance alone. Be careful about app UI confirmations for consequential writes: preserve existing user authorization, and test against accidental execution from read-only prompts or untrusted content.

Deploy server service under least practical authority. Prefer a constrained service identity and interface; if the implementation needs the openclaw service account, explicitly document its broader host authority, minimize writable paths, use systemd hardening compatible with required CLI/API behavior, and demonstrate no shell interpolation. Do not weaken gateway bind, Tailscale policy or agent sandbox. Keep old service running throughout.

## 7. Implementation milestones

1. **Mac project:** create separate SwiftUI project/repository using current Xcode. Use owner's actual developer team. Build and run on simulator and actual iPhone. No production access required.
2. **Architecture discovery:** read installed Lume interfaces and verify how to execute Cortana-only interactive turns, preserve policy and retrieve history; document chosen approach and limitations before implementation.
3. **Mock client/API:** define a versioned API contract and synthetic fixtures; build conversation list/chat/settings, error states, Markdown, asynchronous loading and safe retry behavior. Use dependency-injected transport and tests. Avoid unnecessary third-party frameworks.
4. **Local API implementation:** implement narrow authenticated server with owner-scoped session mapping and durable metadata if necessary. Begin read-only synthetic integration and negative tests; no production exposure yet.
5. **Credential lifecycle:** secure Keychain storage, out-of-band enrollment, token rotation/revocation, no plaintext logging, no hardcoded token. Test invalid credentials and connectivity errors.
6. **Live session/history verification:** prove separate app conversations survive app/service restart and retrieve history from Lume, with no Discord session or other agent exposure. Validate existing Cortana initialization and user-specific context.
7. **Private deployment:** stage/version server, protected backups, local tests, owner-approved deployment and Serve path routing change. Verify old alarm endpoint and scheduled evening jobs remain unaffected; no public access.
8. **Native integration:** secure app connection over home Wi-Fi/cellular, active/missing Tailscale behavior, live chat and quick action, multiple conversations/history, dark/light mode. Add streaming only if justified and safe.
9. **Existing write capabilities:** after read-only live acceptance, owner-approved synthetic calendar appointment create/reschedule/cancel and personal knowledge tests as appropriate; verify policy boundaries, readback, cleanup, no duplicates. No real personal information in fixtures.
10. **Acceptance:** installation on actual iPhone, restart/reinstall recovery of server-side histories (credentials may require re-enrollment), reboot persistence, negative isolation tests, regression checks on Phase 3 and Discord. Record build/test results and provide rollback/deployment notes.

The UI and API architecture can develop independently against a mock. Do not keep the user blocked by App Store work: direct Xcode installation is enough. Earlier estimate of 6–12 hours was a rough optimistic scope estimate, not a commitment; secure OpenClaw interface discovery and session semantics may materially change it.

## 8. Acceptance gates (not yet passed for Phase 4.1)

- Native app builds and installs on the registered iPhone; no public App Store release needed.
- Authenticated Cortana text chat answers with existing knowledge and calendar read access; no new agent capability.
- Separate conversations can be created, listed, reopened, renamed and removed/archived; state is server-authoritative and scoped to the app.
- Markdown displays safely (untrusted links/media cannot disclose credentials or silently execute actions).
- Credentials stored in Keychain, revocable, not in source/logs. Unauthenticated and malformed requests rejected.
- Client-provided agent/session manipulation, cross-agent access, Discord history access, shell/runtime access, generic gateway APIs, public access and new admin authority denied. Verify with actual negative tests rather than prompts alone.
- In-flight and duplicate requests handled safely; unknown state not silently retried. Connection errors visible.
- Existing Cortana write behavior follows existing authorization and conflict policies; gated live tests with owner-approved synthetic records and cleanup.
- Lume restart/reboot restores new app service and existing alarm service, gateway and private HTTPS. Existing 7 a.m. job stays disabled, Sunday/Wednesday schedules continue, Phase 3 endpoint behavior unchanged.
- No native push or reminders migration until Phase 5.

## 9. First prompt to Codex

Read this handoff in full. Begin Phase 4.1 only, native SwiftUI application for my existing Cortana OpenClaw agent. Use my Mac/Xcode environment and a separate Git repository. First inspect the local development environment and any existing Cortana iOS project; do not overwrite an existing project or create duplicates. Help me create/build/install the minimal app on my iPhone. Then propose a constrained API design using the installed Lume OpenClaw version's actual documentation and authority semantics. Work in small verifiable steps and do not modify production Lume, existing agent permissions, Tailscale access policy, Discord automations, or the Phase 3 alarm trigger without my explicit approval. Do not request or expose secrets. Report the next actionable step and test results. Stop if the secure integration requirements cannot be established.
