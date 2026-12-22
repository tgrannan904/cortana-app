# Spec: Cortana Native iPhone Application — V1 (Phase 4.1)

Status: **Owner-approved V1 scope and D2.1 architecture/recovery direction — 2026-12-21.** V1 provides one active Cortana conversation, an in-memory display, explicit New Chat and durable non-content execution safety. Complete visible assistant responses remain mandatory in normal connected operation; original response recovery after disconnection is best effort. The owner accepts that some interrupted executions cannot be conclusively resolved: they remain uncertain and tracked without automatic resubmission. The owner subsequently approved the recovery UI simplification below and its local implementation; production contact and Git publication remain prohibited. Gate 1 remains closed with its accepted limitations; native runtime verification remains outstanding in the existing tasks.

Source: [Phase 4.1 handoff](Cortana_Phase_4_1_Codex_Handoff.md), supplemented by subsequent owner decisions, including the approved [D2.1 architecture and installed-source findings](d2-1-source-followup.md). **The approved V1 scope and recovery amendment supersede conflicting history, retention, backup, conversation-management and guaranteed disconnected-response-recovery requirements in earlier records.** Preserve historical evidence and unexecuted outcomes. Historical records retain their original evidence; the owner-approved recovery presentation amendment below governs current implementation.

## Objective and current state

Provide a lightweight, private, native iPhone interface to the owner's existing Cortana personal assistant on OpenClaw. Give immediate access to existing calendar, personal/Shared Knowledge and morning-briefing capabilities, with natural follow-up questions, safe current-turn response delivery and no duplicate execution after interruptions.

V1 has one active conversation. It does not manage a library of conversations or promise recovery of historical transcripts. Existing mock client/API components are available for reuse; their conversation/history features are not a reason to retain removed product scope. Production OpenClaw, Cortana, Tailscale, Discord and the alarm integration remain external systems with their existing behavior.

Success means the owner can open the app, continue available native Cortana context, receive complete visible replies during connected operation, deliberately start a fresh chat, and recover known execution status without duplicating work. Original reply text is recovered after disconnection only when available in complete form; missing evidence remains explicitly uncertain. Existing policies and integrations remain intact.

## Scope change: removed, modified and retained

| Disposition | V1 requirement |
|---|---|
| Removed | History browsing/tab, active/archived lists, naming/renaming, archive/restore, historical search, reopening previous conversations, offline history, historical message pagination and exact historical transcript reconstruction |
| Removed | Indefinite transcript retention guarantees, application-managed transcript storage/backups, separate transcript infrastructure and OpenClaw maintenance changes solely for app history |
| Modified | Conversation lifecycle becomes one active server-bound native Cortana session, an ephemeral display and explicit New Chat; previous native sessions are left untouched |
| Modified | Relaunch resumes the persisted opaque active conversation identifier with an empty display; only outstanding-request status/current-turn recovery may supply a recovered result |
| Modified | Disconnected original-response recovery is best effort; verified completion with unavailable text is distinct from uncertain execution. Complete normal connected output and duplicate prevention remain mandatory |
| Retained | Existing Cortana identity/initialization/capabilities, calendar/knowledge authorization and confirmation, Good Morning, Discord/alarm behavior, Markdown/link safety, credential protection and app-switcher privacy |
| Retained | Gate 1 Option B authority/security obligations, minimum durable non-content execution metadata, safe interrupted-request handling and no automatic replay of uncertain execution |

Removed capabilities are outside V1, not promised future work. Do not add infrastructure or requirements to anticipate them.

## Approved architecture and security boundary

- Native Swift/SwiftUI iPhone app using URLSession, with private Tailscale HTTPS to a dedicated authenticated API on Lume and a verified supported local OpenClaw interface.
- One fixed server-controlled owner. App credentials and device identity authenticate access; they do not own or redefine native sessions, personal knowledge or accepted execution identities.
- One active opaque app conversation identifier maps server-side to an isolated Cortana native session. No client-selected native key/agent or generic Gateway passthrough. Outstanding operations retain their original server-owned session associations independently of the current active identifier.
- Preserve supported backend `agent` expected-session protection: construct `expectedExistingSessionId` server-side from the exact mapped native session, with a verified lifecycle revision when available. Missing/replaced targets must fail closed during submission; an external read followed by an unguarded send is insufficient. No silent session replacement, policy override or native configuration change.
- Persist verified execution status and duplicate-prevention metadata in the **existing API database**, independently of whether response text is available. Reuse the existing service and metadata store; no additional infrastructure or transcript storage.
- Displayed messages and unsent drafts live in memory only. No persistent client/server application transcript store, conversation catalog, transcript cache or iCloud dependency. OpenClaw may store native records under its existing policies.
- Independent client/server source and build processes in this repository. Keep the API operationally separate from the alarm trigger. Reuse verified components and avoid speculative infrastructure, shared frameworks and unnecessary dependencies.
- Completed asynchronous replies only; streaming, partial-response UI and native push remain outside V1. Automatic foreground reconciliation and contextual warnings do not require background delivery infrastructure.
- Direct Xcode installation with the owner's existing paid developer team is sufficient; no App Store/TestFlight dependency.

### Preserved Option B security amendment

The Cortana API is the primary application-level security boundary. It authenticates the fixed owner, fixes the Cortana agent and maps opaque app/operation identifiers to server-controlled native targets. Client input and assistant output cannot choose Gateway methods, models/providers, agents, session keys, delivery destinations or tool policies. Tailscale connectivity or a successful handshake alone does not establish this boundary. Fallback `gateway-owner` attribution is not a verified human login.

Use the existing dedicated, independently revocable operator device credential, requesting **exactly `operator.write`**. Do not request redundant read/session scopes. Returned/stored documented implications may be accepted only without additional independent authority. The owner accepts general inherited read and broader operator capabilities, including tool invocation/node relay, and the resulting credential/process compromise risk. This does not expand Cortana's initialization, authorization, sandbox or tool permissions. Administrative, pairing-management, execution-approval and other independent scope grants remain prohibited; no further escalation is authorized.

Normal backend operations use only that dedicated device credential. No shared Gateway token/password/bootstrap fallback. Any future provisioning remains separately owner-approved. Gateway credentials and private keys stay exclusively server-side, protected from unrelated processes/users and excluded from responses, source, logs and public paths. Production deployment requires a restricted OS service account with only necessary state/credential/interface access, without host administration or service-management authority.

Explicitly allowlist upstream RPCs and construct parameters server-side from validated operations and fixed mappings. Reject unsupported fields and target overrides before dispatch. Actual T12 API/adapter tests must demonstrate **zero upstream dispatches** for manipulated owner, agent, native session, method and policy fields. Retain Discord/unrelated-session isolation, server-owned mappings, credential containment, redacted diagnostics and no-fallback behavior. Existing mocks are reusable evidence, not actual adapter acceptance.

### Gate 1 evidence and retained limitations

Gate 1 remains formally closed for dedicated device-only authentication, effective write authority, pairing/execution-approval denials and one empty native Cortana session with verified canonical key, returned ID and agent binding. The approved [closure record](gate-1-closure-review.md) and [verification evidence](gate-1-verification.md) retain their meaning.

Native step 6 remains ambiguous/not passed; step 7 unexecuted; both were retired as native closure conditions in favor of actual T12 boundary tests. Step 8 remains unexecuted with the owner-accepted auxiliary gap. The diagnostic limitation remains. Retain the existing synthetic session pending separate owner direction; this specification does not authorize modifying, reusing, resetting or cleaning it up.

### Native storage and withdrawal of the retention proposal

OpenClaw remains responsible for native session storage, retention, compaction, context management, memory and maintenance. The app does not promise that native records are never stored, that context remains available indefinitely, or that older native transcripts can be reconstructed. Removing the app display is not native deletion or erasure of personal knowledge.

**Withdraw the previously proposed global `session.maintenance.maxDiskBytes: false` change from implementation scope. Do not apply it or change existing OpenClaw retention configuration.** Its earlier architecture approval and app-history-specific monitoring/native-transcript-backup deployment conditions are superseded by this scope reduction. No app-specific transcript-retention or transcript-backup solution is required. Existing native operational/backup practices remain unchanged; their actual coverage must not be misrepresented.

The prior Gate 2 historical retention/pagination/reconstruction work and [projection findings](gate-2-projection-assessment.md) remain factual discovery evidence, not failed current-chat acceptance or tests now deemed passed. Those historical guarantees are no longer V1 requirements. Complete normal connected response delivery and hidden-content exclusion remain mandatory; best-effort disconnected recovery does not waive them.

## Functional requirements

### Active conversation and New Chat

- Maintain one active app conversation, bound server-side to Cortana and isolated from Discord and other agents. Preserve available native context across follow-up questions. Do not substitute other sessions when a target is missing or ambiguous.
- Switching apps, backgrounding or locking the phone must not intentionally clear the active binding or in-memory messages. Obscure snapshots without deliberately erasing the active display. OS process termination may discard messages/drafts; guaranteed iOS background execution is not required.
- Persist only the opaque active conversation identifier needed to resume the binding, scoped to the configured server/fixed owner, in addition to credentials and the minimal interrupted-request markers below. Never persist native session keys, displayed messages or a local conversation catalog.
- When no active binding exists, offer explicit New Chat to establish it; do not select a previous native session or create a replacement implicitly.
- After process termination/relaunch, resume the same native session with an **empty chat display**. Do not load historical messages. Preserve whatever context OpenClaw still has; the UI must not imply that an empty display means a fresh native context.
- Only explicit **New Chat** intentionally starts a fresh conversation. Do not reset based on time, backgrounding, locking or relaunch. OpenClaw's own existing context/retention behavior is not overridden.
- If the native session is unavailable, expired or unexpectedly replaced, inform the user before creating a replacement. Do not silently create/fall back to another session, reset the existing key or claim to have restored unavailable context. A replacement requires explicit user action.
- New Chat creates a fresh isolated Cortana native session, preserves identity and existing first-message initialization, and replaces the app's active binding only after the new target is verified. Leave all previous native sessions untouched: no delete, reset, archive, rename or maintenance operation.
- Protect New Chat itself against duplicate/uncertain requests. Repetition of the same creation identity must not create another session; an ambiguous creation outcome is not retry authority. Late responses must not overwrite a newer active binding. Do not claim a new chat succeeded until its canonical Cortana binding is established.
- Clear the displayed conversation when a successful explicit New Chat switches the active binding. Do not reopen prior chats or expose a previous-conversation selector. No content from an older chat becomes a normal message in the new chat.

### New Chat with an outstanding operation

- Allow New Chat while a turn is pending, running or uncertain. Before proceeding, display a confirmation explaining that the earlier operation is **not canceled and may still complete**. Declining leaves the active chat unchanged. This is lifecycle disclosure, not a replacement for existing tool authorization/confirmation.
- Never cancel, abandon tracking, change the target, mark success/failure or automatically resubmit the earlier operation because New Chat was selected. Retain its execution identity and original session association independently of the active conversation.
- Automatically reconcile earlier operations on foreground/relaunch without requiring their original response text. Preserve verified status internally; if the outcome cannot be confirmed, use the single contextual warning below. Do not inject an old response into a new chat, display routine previous-operation completion notices, or imply that an external effect succeeded or was undone merely from turn status.
- No persistent unresolved-request banner, outstanding counter, manual Check Status control, expandable request-management notification or execution history screen. Acknowledging a contextual warning changes presentation only, never execution tracking or duplicate protection.
- Keep unresolved operations tracked even if the display is discarded, the active identifier changes or the native session becomes unavailable. An unavailable session alone does not prove that its operation failed or was canceled.

### Sending messages and current-turn recovery

- Support text-only input and **complete visible assistant responses during normal connected operation**. Reject blank, malformed or oversized submissions before dispatch; do not silently trim/truncate accepted content. Display original submitted user text in memory while that display exists. The disconnected recovery exception must not become a connected-output truncation allowance.
- Preserve existing first-message initialization: retrieve operating preferences/relevant context according to Cortana's established policy, keep successful initialization normally silent and disclose failures under that policy. New Chat does not bypass initialization or grant extra tool authority.
- Use stable owner-scoped request identities and minimum durable **non-content** server execution metadata: acceptance/state, original session association and supported native execution/response references needed for safe reconciliation. A protected payload-equality binding may detect conflicting reuse without storing message plaintext. Do not create an app transcript to meet this requirement.
- Persist acceptance before claiming acceptance, and persist verified execution status and duplicate-prevention metadata in the existing API database. Distinguish pending/accepted, running, completed, known failed and uncertain states, independently of reply availability. Transport receipt is not completion. **Verified turn completion must never be represented as confirmation of a specific external side effect**; existing tool authorization, result verification and readback remain required. A failed turn also does not prove that prior effects were rolled back.
- Repeating an accepted request identity with identical input returns its existing outcome/status without a new turn. Conflicting reuse is rejected. Do not expire/clear protection in a way that lets a delayed request become fresh after New Chat, restart or credential change.
- Before dispatch, the client may persist minimal non-content interrupted-request markers such as the stable request identity, owner/server scope, submission phase and a non-content warning-acknowledgement flag. Keep these separate from the opaque active conversation identifier. Recovery must not require the original message body or the old chat to be active. No persisted drafts, response text, offline queue or raw content digest in client preferences.
- Accepted work continues independently of app connectivity/lifetime and New Chat. Recover its persisted known execution status by original request identity without resubmission. Recovery of the **complete original visible response after disconnection is best effort**, using supported operation-bound evidence or an already available current-operation result in RAM; no content persistence or historical retrieval is required. Deliver an available complete reply only to its still-active chat. Keep older-chat results out of the new display. If verified completion has no complete reply, omit the body and use a concise contextual unavailable-response message; do not relabel it uncertain or claim an external effect.
- On server/Gateway crash, ambiguous dispatch or missing status evidence, reconcile through supported execution-specific evidence where possible. Otherwise preserve an explicit uncertain state and its original tracking metadata without automatic resubmission. The owner accepts that **some interrupted executions cannot be conclusively resolved**. Missing/unknown lookup, timeout, session expiry and empty display never authorize a new send, replacement identity or repeated consequential effect. Native cache expiry or missing best-effort audit evidence is not proof of non-execution.
- Serialize or explicitly reject overlapping turns within the same native session. Preserve existing global concurrency and tool conflict/authorization policies when an older session's operation overlaps a new chat. Keep replies and execution state associated with their original targets.
- No automatic resubmission of uncertain work, unsent-text submission after relaunch or cancellation feature. Closing the app, losing connectivity, selecting New Chat and timeouts are not cancellation commands. Exactly-once downstream effects and semantic deduplication of separately intended requests are not promised.
- Return only validated complete visible response bodies. Exclude internal prompts, hidden reasoning, raw tool activity/payloads, credentials and unrelated sessions. **Never present a truncated snapshot, prefix, summary, synthetic success or oversized placeholder as a complete response.** The native 4,096-character terminal snapshot is not the full connected-response source or proof of complete original-text recovery. If complete text cannot be recovered, show status without substituting snapshot text. Verify connected output limits/completeness in existing test tasks; do not add historical retrieval requirements.

### Owner-approved recovery presentation simplification — 2026-12-21

- Remove persistent unresolved-request banners, outstanding counters, all manual Check Status controls (including New Chat status), expandable request-management notifications, and standalone Completed labels beneath successful replies. Keep the conversational interface free of execution-management details. No execution history screen.
- When an operation's outcome cannot be confirmed, display a single contextual warning: **“I couldn't confirm your request. If you asked me to make a change, please verify it before trying again.”** Use a native acknowledgement action. Coalesce currently unacknowledged uncertainties into one warning rather than presenting a management list or count.
- Persist only a scoped per-operation non-content acknowledgement flag with existing request/creation recovery metadata. Read legacy records without that flag as unacknowledged. Do not redisplay an acknowledged warning for the same operation on polling, foregrounding or subsequent launches. A separately intended operation may produce a new warning. Store no warning text, messages, drafts or response bodies.
- Do not treat acknowledgement as completion, failure, cancellation, retry permission or removal of the unresolved record. Keep automatic authenticated status reconciliation, original durable identities/targets, dedup protection, no automatic resubmission, New Chat confirmation during outstanding work, authentication and privacy protections. If acknowledgement cannot be persisted, do not silently claim it was saved.
- Preserve the internal distinction between uncertain execution and verified completion without a reply. For the latter, a current-chat contextual message may say **“Request finished. The original response is unavailable.”** Successful visible replies need no separate Completed label. Turn completion never proves an external change succeeded. Older-chat verified outcomes reconcile silently without inserting replies or routine management notices into the new chat.
- Automatic New Chat status lookup continues under its original creation identity; an ambiguous outcome never authorizes another creation. Hide manual status controls without abandoning reconciliation.

### Native interface and Good Morning

Owner-requested physical-testing refinements: use a lightweight local-time welcome title (“Good morning, Travis.” / “Good afternoon, Travis.” / “Good evening, Travis.”), with “How can I help?” as the subtitle; no new settings/backend dependency. Keep the continuation indication subtle and hide it after the first new message is submitted. Use the single contextual uncertainty warning above; its durable acknowledgement affects presentation only, never execution tracking, duplicate protection or uncertainty semantics.

- Provide one chat/composer, manual New Chat, Good Morning, settings/enrollment and contextual connection feedback. No history tab, conversation list, naming/renaming, archive/restore, search, previous-chat reopening or execution-history screen.
- Show loading, empty-display-with-existing-context, unavailable/expired-session, authentication failure, working, known failed, uncertain and recovered states using conversational feedback without fabricated messages or success claims. Offline/missing Tailscale/unreachable Lume must not silently submit work.
- Support light/dark appearance, standard native accessibility, accessible labels and system text scaling. Formal VoiceOver certification is not required.
- Good Morning sends the verified established on-demand conversational request in the current active session through normal execution/recovery and existing interactive authorization rules. Explain any write-capable effect in labeling/help.
- Good Morning must not invoke the alarm endpoint, force the once-per-Central-day Discord briefing job or change schedules. Use ordinary request identity, not alarm daily deduplication. Existing proactive delivery remains on Discord.
- Preserve native device security/optional system locking and app-switcher privacy. No custom Face ID/passcode lock. Locking may defer credential access/networking; it does not intentionally reset the chat or cancel accepted work.

### Installation, enrollment and credentials

- Install/run on the owner's verified iPhone, with simulator-based development independent of signing delays. Verify actual device/OS/Xcode/provisioning values instead of guessing.
- Manual enrollment, high-entropy app credential issuance, rotation and revocation. No public registration, multi-user management, self-service recovery or multi-device enrollment workflow.
- Never reuse the alarm credential or expose Gateway credentials to iOS. Store app credentials in device-only Keychain storage accessible while unlocked; exclude them from source, build settings, URLs, logs, preferences, fixtures and the binary.
- Rotation/revocation/re-enrollment must not change fixed-owner authority, delete native sessions/personal knowledge or erase server protection for accepted executions. A replacement same-owner credential can recover known outstanding request identities. Historical message/display restoration after reinstallation or device replacement is not required.
- Revocation rejects subsequent authenticated operations, including on an existing connection. It does not roll back an already authorized turn. Removing a local credential does not claim server revocation.
- Settings expose connection/enrollment state and credential replacement/removal without showing credentials. Replacement-device/tailnet enrollment stays owner-managed.

### Markdown and external links

- Render standard formatting, headings, tables, lists, inline code and fenced code blocks. Treat assistant content as untrusted data.
- Disable remote images, embedded HTML, executable content and automatic external resource loading. Unsupported content must not execute or make network requests.
- Open only validated HTTPS links after confirmation showing the parsed destination hostname. Reject unsupported schemes, malformed destinations and embedded authentication credentials; do not trust label text as the destination.
- Use the system browser without app credentials/headers, referrer conversation content or appended private context. Explicit opening sends the selected URL to its destination; confirmation must disclose that destination.

## API, security, privacy and persistence

The owner-approved [five-endpoint API direction](api.md) provides authenticated readiness, active opaque-ID validation, idempotent New Chat, message submission and original-request lookup. Status recovery is independent of the active identifier and reply availability. The approved architecture is not implemented or runtime-verified yet. Do not retain a history/catalog API merely because the mock implements one.

- Authenticate every route, including readiness and prior-operation status. Expose only needed data. Scope each access to the fixed owner, authorized app namespace and exact original operation/session association.
- Accept only validated opaque app/operation IDs, text, request identity and specifically allowed metadata. Never accept client-selected owner/agent/native session/method/model/provider/policy/delivery/role/system/tool/shell parameters. Reject unsupported or stale targets before upstream dispatch; an old operation cannot be retargeted to the current chat.
- Use closed schemas, content-type/body/message/response bounds, rate limits, timeouts and bounded concurrency. Confirm numeric bounds in the authorized design; no total historical transcript size/pagination limit needs to be designed. Do not silently truncate a current accepted message or reply.
- Bind loopback behind trusted private Tailscale HTTPS. No public Funnel/port forwarding/new tailnet SSH, disabled certificate verification, widened grants, relaxed Gateway binding or changed sandbox/tool policy.
- Protect state/credentials with the restricted production service account. Keep necessary metadata, backups and logs outside served paths; use supported interfaces without direct native database access/edits, custom patches or plugins.
- Bound operational logs and use correlation IDs/safe error categories. Exclude credentials, chat text, private calendar data, raw prompts/tool outputs and stack traces from errors/logs/debug/crash reporting. Prevent shell interpolation and generic process invocation.
- Prevent unintended tool writes through existing enforced authorization and negative tests; prompts, quick-action labels and New Chat confirmation are not security controls.
- Keep displayed chat, recovered-response content, drafts and status-notice bodies in memory only. No disk HTTP cache containing messages, transcript debug files, analytics/session recordings or iCloud transcripts. Audit caches/temp files/logging and snapshots; do not promise forensic erasure of OS artifacts.
- On authentication failure or credential removal, clear private in-memory display and stop access. Preserve required non-content recovery markers safely; clearing a display does not cancel/delete server work or native records.
- Persist only the opaque active identifier and minimum execution/owner/mapping/idempotency metadata necessary for context resumption and safe operation recovery, plus protected credentials. Store verified execution status and duplicate-prevention facts in the existing API database, even when the response body is unavailable. Old associations needed by outstanding requests are not a conversation library. Do not store message/response content to improve best-effort text recovery.
- Reuse existing backup infrastructure for necessary **non-content application state and protected credential recovery/reissuance**. Verify appropriate restoration/failure safety for active binding, outstanding execution associations and duplicate protection. A restored older snapshot must not cause automatic replay of an operation whose effect may already exist. No separate platform, formal RPO/RTO, native transcript backup/reconstruction gate or restore of chat display is required for this app.
- Test any necessary recovery with separately approved synthetic data in isolation; never overwrite production state. Do not claim existing backup coverage or restore testing that has not been established. Preserve existing OpenClaw/Shared Knowledge operational practices without changing them for removed app history requirements.

## Preservation constraints

Preserve existing production behavior and reuse applicable accepted evidence:

- Cortana identity, initialization, agent-only target, no delegation to other agents, Gateway loopback binding, global denials, elevated-tool disablement, sandbox/network restrictions and existing tool authorization/confirmation.
- Calendar boundaries: separately read four authorized calendars; managed Cortana appointment writes only under existing constraints; personal/family read-only; restricted HITRUST work-block writes without deletion. Preserve pagination, America/Chicago/DST boundaries, authorization, conflict handling and readback.
- Personal/Shared Knowledge capabilities under existing area/sensitivity/type constraints, draft-only permissions and no cross-area access/publication. New Chat or display loss neither publishes knowledge nor erases it; existing authorized tools control knowledge changes.
- Alarm trigger service, credential and daily-state database, root routing and `/good-morning`, uncertain-outcome handling and Central-day deduplication. Never use its state/credential for the app.
- Disabled 7 a.m. job remains disabled; Sunday/Wednesday evening jobs and Discord sessions/delivery stay unchanged. Do not edit/delete/force jobs for app verification.
- Existing OpenClaw native storage, retention, compaction and maintenance configuration. No app-driven reset/archive/delete of previous native sessions.
- Phase 3 real morning acceptance remains a separate outstanding item, not evidence of Phase 4.1 readiness or a reason to block mock development.

## Remaining verification scope

### Gate A: supported interface, policy and isolation

Reuse Gate 1 and the architecturally approved D2.1 installed-source findings. Supported backend expected-session protection and the status/reply distinction are selected design directions; actual containment, complete connected delivery, initialization/tool policies and safe errors remain verification obligations in existing T12–T15 tasks. Verify hidden-content and Discord/other-agent exclusion. Do not perform additional discovery unless a concrete implementation blocker arises. No historical browsing, pagination, retention or reconstruction requirement is reintroduced; documentation/mock success is not actual boundary acceptance.

Read-only discovery still forbids Gateway turns/session writes, private transcript exports, service/configuration changes, restarts and endpoint exposure. Separately agreed runtime tests and production effects need owner approval. If safe binding, policy preservation or current-turn delivery/recovery cannot be established, stop with the specific limitation; do not invent success, widen authority or introduce transcript infrastructure.

### Historical Gate 2 / Gate B: no longer a V1 requirement

The history-only Gate 2/Gate B conditions are **retired as removed by owner scope decision, not passed**. Keep their evidence and unexecuted outcomes truthful. Do not continue lossless-history discovery, require native transcript backups or apply the withdrawn maintenance change for this product.

This does not close connected-output or interrupted-execution verification. Those remain in the existing Gate A/Gate 3 and implementation test tasks; no additional gate is introduced.

### Gate 3: current-operation execution safety remains mandatory

Verify durable API request identity/observed status, supported native reconciliation, reconnect/relaunch, ambiguous dispatch, New Chat during outstanding work, durable acknowledgement of the single contextual uncertainty warning and no automatic replay. Test both verified completion with unavailable text and genuinely unresolved execution. Original response recovery is best effort; connected output completeness remains mandatory. Inconclusive interrupted executions may stay uncertain and tracked. Gate 3/runtime verification remains unstarted; D2.1 architecture approval is not an execution or production pass.

### Other external dependencies

Reuse verified device/signing, installed-source and capability evidence. Exact provider/frame limits, initialization/Good Morning behavior and concrete deployment account/route/port fit remain in the corresponding existing implementation/test/deployment tasks. Refresh a fact only when a concrete blocker or stale deployment-specific dependency requires it; do not restart discovery. Preserve root/alarm routing and policies; never reset Serve as a shortcut. Exact live effects, recovery and deployment packets require separate authorization in their scheduled phase.

## Project conventions and verification commands

Keep native source/tests in `ios/`, API source/tests in `server/`, and all Markdown in `md/` except root `AGENTS.md`. `md/PLAN.md` remains the single ordered implementation checklist and is aligned with this owner-approved amendment. Existing local mock API uses Node ES modules/built-in HTTP/test runner/SQLite; this revision adds no dependencies or runtime changes.

Existing local server checks, when relevant implementation changes are later authorized:

```sh
cd server
npm test
npm run check
```

Verified native build/test/install commands remain in [development evidence](development.md); verify actual signing/device values rather than invent commands. Existing mock counts and historical physical-device acceptance are reusable only for unchanged behavior; the revised lifecycle needs focused acceptance after implementation. No test rerun or runtime pass is claimed by this documentation-only change.

Use Swift naming/native concurrency, typed transport models and injected networking. Keep server input validation and execution transitions explicit and testable. TDD remains mandatory for later behavioral changes; no code is added in this review. Reuse verified rendering/authentication/recovery components and avoid unrelated refactors.

## Measurable acceptance

Use synthetic data and focused tests, preserving prior applicable evidence with its source and limits. No arbitrary coverage percentage, latency SLA, formal VoiceOver audit or broad plugin/infrastructure requalification. New lifecycle/security behavior needs new evidence; old mock history passes do not establish it.

| ID | Required evidence |
|---|---|
| A1 | D2.1 architecture/five-endpoint direction is owner-approved; preserve source evidence and allocate remaining runtime policy/isolation/recovery verification to existing T12–T15 tasks. Reuse closed Gate 1; history-only Gate 2/B remains retired, not passed. No further discovery absent a concrete implementation blocker. |
| A2 | Install/enroll on the verified owner iPhone and complete a text interaction over home Wi-Fi and cellular with Tailscale. Record provisioning/renewal constraints. |
| A3 | Follow-ups use the same available native Cortana context. Background/lock preserves the live display; relaunch restores only the opaque ID with an empty display and no history fetch. Backend `agent` expected-session constraints reject absent/replaced targets during submission; inform the user before explicit New Chat. No automatic time reset or unguarded replacement. |
| A4 | Explicit New Chat creates a fresh verified Cortana session, changes the active binding once, preserves initialization and leaves previous native sessions untouched. Duplicate/delayed creation responses cannot create or select extra/stale sessions. No prior-chat catalog or reopen flow. |
| A5 | Complete visible normal connected replies are mandatory, including all visible parts beyond the native snapshot cap. On disconnection, recover persisted verified status independently of text; complete original response recovery is best effort. Never present a clipped snapshot as complete. Verify internal completion/unavailable versus uncertainty separation, contextual warnings without repeated acknowledged warnings, one dispatch per identity, conflict rejection and no replay/history reload. Some interrupted executions may remain uncertain and tracked. Verified turn completion is not confirmation of an external effect. |
| A6 | Allow confirmed New Chat during pending/running/uncertain work without cancellation, retargeting or lost tracking. Prior-operation status stays internally distinct from uncertainty; known older outcomes reconcile silently, unconfirmed outcomes use one contextual warning, and no old response enters the new chat. Preserve concurrency/conflict rules and duplicate protection through reply loss, restart and active-binding changes; unresolved evidence does not permit resubmission. |
| A7 | Verify Keychain/server credential protection, rotation/revocation and same-owner known-operation recovery. Invalid/revoked credentials fail on subsequent access. Credential/display removal does not delete native knowledge/sessions or erase server duplicate protection. No historical display restoration is required. |
| A8 | Actual T12 adapter tests prove zero upstream dispatches for manipulated owner/agent/native-session/method/policy fields; reject malformed/unauthenticated/oversized/stale/foreign targets and operation IDs without disclosure. Verify active-generation/original-operation mappings, Discord isolation, RPC allowlists, server-built parameters, restricted service account, protected keys and device-only no-fallback behavior. Preserve existing Cortana policies/integrations and accepted broader credential-risk limits. |
| A9 | Distinguish offline/Tailscale/Lume/TLS/authentication/observation-timeout states where evidence permits. Verified completion with unavailable text stays distinct from uncertain execution; contextual uncertainty warnings use the approved wording and durable acknowledgement. No fabricated response, effect-success claim from turn status alone, automatic send or credential-bearing error. |
| A10 | Safe Markdown/code/tables/lists and HTTPS confirmation with parsed host; no active HTML/images/unsupported schemes/external auto-load or forwarded authentication/private context. |
| A11 | Native appearance/accessibility/text scaling and obscured app-switcher snapshots. Inspect persistent state/cache/logging to ensure no displayed content, drafts or notice bodies are stored. Allow only credentials, opaque active identifier and necessary non-content safety markers/state, including scoped warning acknowledgement. No history tab/screen. |
| A12 | Reuse applicable plugin evidence; under separately approved live tests verify unchanged initialization, Good Morning and representative authorized calendar/knowledge interactions with readback and no duplicate effects. Confirm affected Discord/alarm/schedules remain unchanged; do not rerun entire plugin suites. |
| A13 | Verify persistence and appropriate isolated recovery of necessary non-content active-binding/owner/execution/idempotency relationships using existing infrastructure. Lost/stale recovery evidence stays uncertain without replay. No transcript backup, historical reconstruction or displayed-message restore acceptance. |
| A14 | After separately approved deployment, verify private routing, authentication/isolation, new-service recovery and affected root/alarm behavior with proportionate reused evidence. No forced briefings, unrelated job runs or unapproved restarts. |

## Boundaries and approval state

**Always:** preserve Gate 1 security and existing production restrictions; use supported interfaces and minimal non-content safety state; protect credentials/content; keep uncertain outcomes explicit; preserve old native sessions; report actual evidence and use proportionate checks.

**Ask first:** implementation/PLAN changes beyond current authorization; agreed live tests, production deployment, service restart, routing/security changes and real calendar/knowledge effects. New authority or product scope requires owner review. This specification is not blanket production approval.

**Never:** persist app-managed transcripts/history, expose generic RPC/admin/tool access, weaken TLS/binding/sandbox/tailnet isolation, reuse alarm credentials/state, modify native retention for removed app history, automatically retry uncertain execution or abandon its tracking during New Chat, claim cancellation/exactly-once effects without evidence, or overwrite production backup state.

Outside V1: history browsing/navigation, conversation/archived lists, naming/renaming, archive/restore, historical search/reopening/pagination/reconstruction/retention guarantees, transcript backups/storage infrastructure; offline queues/cache/iCloud transcripts; streaming, attachments/media execution, editing/regeneration, cancellation and extra quick actions beyond Good Morning; public/multi-user/multi-device management, custom app locks, older-iOS/iPad support; rebuilding existing systems, voice/Siri/GPS/email/advanced calendar, reminders/native push/proactive migration/new scheduling, separate backup platforms/formal recovery SLAs and shared framework packages. These exclusions do not authorize native-record deletion or weaken current-turn delivery/security.

The owner approves D2.1 architecturally, including best-effort original response recovery after disconnection and the possibility of inconclusive interrupted executions. Mandatory connected completeness, durable known status/duplicate protection and native expected-session guards remain. Runtime correctness, provider/frame bounds, policy preservation and deployment facts remain verification work in the existing tasks, not new architecture blockers requiring repeated discovery.

**This turn updates approved documentation and prepares T5.1 for owner review only. Do not start T5.1 implementation, another task, Gateway/runtime work or production contact; do not stage, commit or push.**
