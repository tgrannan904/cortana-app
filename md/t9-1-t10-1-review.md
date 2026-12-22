# T9.1 / T10.1 — active binding and independent execution review

Status: implemented sequentially under the owner’s authorization, **owner-approved**. T11.1/T11.2 are recorded as owner-approved. At completion of this backend work, T4.1 was unstarted; its subsequent client work is recorded separately in the [T4.1/T4.2 review](t4-1-t4-2-review.md). All work uses local synthetic providers; iOS, OpenClaw/Lume, production configuration and Git publication were untouched.

## Implemented behavior

The backend remembers exactly one active opaque conversation binding per fixed owner in the existing SQLite database. Starting or restarting the API does not create a chat, adopt an old record, change the active pointer or reload messages. A known active ID is validated against its original synthetic session key, physical session identity, fixed Cortana agent and lifecycle revision. Missing/rebound sessions return `availability:"unavailable"`; a provider inspection error returns safe 503. Neither creates a replacement. Unknown/foreign IDs return identical 404 errors, and owned old IDs return `409 stale_conversation`.

Explicit New Chat is an asynchronous durable operation. It records the UUID, exact previous ID, acknowledgement and fresh server-generated candidate session key **before** calling the synthetic factory. An identical UUID returns the same operation without another call. Changed input, target or operation kind conflicts. A competing in-flight creation is rejected. After the factory’s exact identity is verified, one transaction inserts the new protected binding, compares the active ID with the original previous ID and switches the pointer. A stale/late completion cannot overwrite a newer pointer. Old native/fake session records and old app associations are preserved; no reset, deletion, rename or archive operation exists.

A lost/ambiguous creation retains its UUID and prior active binding, becomes uncertain on interrupted restart and is never automatically retried or adopted from a matching-looking session. One unresolved creation blocks competing creation attempts. A positively verified pre-dispatch factory rejection may be recorded as failed; uncertainty is not reclassified as failure simply because text or context is missing.

Message execution is independent of the active pointer after acceptance. Known identical requests are returned before fresh-request active/busy/session checks. New Chat requires `acknowledgeOutstanding:true` when message work is pending, running or uncertain, but does not cancel, retarget, resubmit or clear that work. Fresh requests to an old active ID fail stale-target checks without dispatch. The original uncertain slot remains occupied even when its session becomes unavailable; the existing one-per-session and global-two message bounds remain.

Queued work rechecks the **original admitted** key, physical ID and revision before dispatch. The fake receives server-built expected-session fields; a binding change detected before any agent call becomes a verified pre-dispatch failure. Once a turn has been dispatched, later session loss does not retroactively prove failure. Completed, failed and uncertain outcomes remain distinct. Lookup by original owner/request UUID remains available regardless of which chat is active or whether original reply text is still available.

Old responses always retain their original request UUID and conversation ID. The active-validation endpoint contains no messages, and there is no message-history reader. The backend never attaches an old reply to the new chat. Future iOS lifecycle/delivery tasks must use that association to display old outcomes as notices rather than new-chat rows; that UI work is not claimed here.

## Exposed API — all five approved routes

All routes require the existing bearer credential, closed input schemas and no-store JSON responses. Native keys, physical IDs, payload bindings and provider diagnostics never cross the API.

| Route under `/app/v1` | Actual synthetic behavior |
| --- | --- |
| `GET /health` | Authenticated API readiness, no body/query. |
| `GET /conversations/{conversationId}` | Validate only the known active binding: `200 {conversationId,availability}`; unavailable is explicit, stale is 409, unknown/foreign is 404, transient inspection error is 503. No mutation/messages. |
| `POST /conversations` | Closed `{requestId,previousConversationId,acknowledgeOutstanding}`; 202 after durable new intent, 200 identical known intent. Returns a `kind:"new_chat"` Operation; only verified completion supplies the new ID. |
| `POST /conversations/{conversationId}/messages` | Closed `{requestId,content}`; fresh accepted intent is 202, identical known request is 200. Fresh work requires the current available binding and a free execution slot. |
| `GET /requests/{requestId}` | Owner-scoped creation or message Operation, by original UUID alone. Pending/running/completed/failed/uncertain and response availability remain separate facts. |

Operation shape and New Chat input now follow the approved [D2.1 contract](api.md). This is synthetic functional evidence, not native/runtime acceptance. Catalog, historical message retrieval, mutation, pagination and old conversation-scoped status URLs remain inaccessible.

## Persisted metadata and purpose

All state stays in the existing protected `app.sqlite` and credential store. No message, draft, response, tool content or offline queue is persisted.

| Record | Durable non-content facts | Purpose |
| --- | --- | --- |
| Existing settings/credentials | Fixed owner, protected payload-equality key and existing credential hashes | Stable ownership, exact-input conflict detection, authentication/revocation. No new credential mechanism. |
| Existing conversation associations, with two added identity columns | Opaque app ID, owner, original creation UUID, server-selected session key, physical session ID, optional lifecycle revision, timestamps | Resume/validate the exact context; supply expected-session constraints; retain old accepted-operation targets. Physical identities cannot be rebound through an API. |
| `active_conversations` | One owner primary key and current conversation foreign key | Durable single active pointer and compare-and-set transition. |
| `creation_operations` | Owner/UUID, exact previous ID and acknowledgement, fresh candidate key, state, result conversation ID only after commit, timestamps, fixed failure code | Durable creation acceptance, cross-kind conflict detection, at-most-one attempt, uncertain recovery and stale-result protection. |
| Existing executions | Owner/UUID, original conversation reference, protected exact-payload binding, state/timestamps, opaque reply identity root, fixed failure code | Duplicate suppression and independent known status even after New Chat, restart or response loss. Original binding snapshot is also retained in RAM while an accepted dispatch is queued. |

Creation and message claims check both namespaces under `BEGIN IMMEDIATE`; neither can reuse the other’s UUID. Database uniqueness additionally limits unresolved creation and per-session message execution. No generic registry, migration framework, queue service or new database was added.

Changes are additive and nondestructive. Legacy conversation rows are not silently selected or assigned an inferred physical ID. Their old creation UUIDs cannot trigger a fresh factory attempt. Old `title`/`archived` compatibility columns remain dormant; no route exposes or changes them. A legacy-state test confirms old rows/native records survive explicit creation unchanged.

## Red → Green → Refactor and regression evidence

Commands run from `server/`, using existing Node v25.8.1, built-in test/HTTP/SQLite facilities and unchanged package files. No tests were disabled/skipped; existing authentication, privacy/file protection, content exclusion, duplicate and message-crash assertions remain.

| Stage | Actual result | Log in `/private/tmp/` |
| --- | --- | --- |
| Accepted backend baseline | 49 passed, zero failures/skips | `cortana-t910-baseline.log` |
| T9.1 lifecycle RED | 8 failed against the previous creation contract | `cortana-t91-red.log` |
| T9.1 initial GREEN | 8 passed | `cortana-t91-green.log` |
| T9.1 migrated full regression | 57 passed | `cortana-t91-regression.log` |
| Identity-metadata RED | 1 failed: malformed/unbounded provider identity could be committed | `cortana-t91-metadata-red.log` |
| T9.1 final regression before T10.1 | **61 passed, zero failures/skips; syntax passed** | `cortana-t91-final.log`, `cortana-t91-check.log` |
| T10.1 RED | 6 failed, 1 existing bound test passed | `cortana-t101-red-verified.log` |
| T10.1 initial focused GREEN | 7 passed | `cortana-t101-green.log` |
| Retained full regression found precedence issue | 65 passed, 3 existing message-crash assertions failed; uncertain occupancy was being checked after availability | `cortana-t101-regression.log` |
| Admitted physical identity RED | 1 failed | `cortana-t101-pin-red.log` |
| Creation-result ownership RED | 1 failed | `cortana-t101-owner-red.log` |
| Hardened lifecycle/execution/crash GREEN | 24 passed | `cortana-t101-hardened-green.log` |
| Full integration/refactor | 71 passed; syntax passed | `cortana-t910-final.log`, `cortana-t910-check.log` |
| Final with legacy-preservation regression | **72 passed, zero failed/cancelled/skipped; syntax passed** | `cortana-t910-verified.log`, `cortana-t910-verified-check.log` |

The suite includes concurrent duplicate New Chat requests over a real ephemeral localhost HTTP listener; suspended factory competition and late completion; restart with the same independent synthetic native provider; missing/rebound identity; acceptance/commit rollback; original-request conflicts; pending/running/uncertain work during New Chat; global slots across transitions; late old responses; and owner/authority-field rejection. Complete current-response and no-content-on-disk regressions remain.

All three existing actual SIGKILL message boundaries remain: after acceptance, running and synthetic effect. Three actual SIGKILL creation boundaries were added at equivalent points. They verify the requested signal, expected synthetic effect count, unchanged previous active binding and zero redispatch on restart. Crash children exit with a failing status if they miss the requested fault point.

The initial T10.1 RED fixture awaited an intentionally deferred operation without releasing it in the failing case. It was corrected and the stalled local test processes were stopped; the recorded verified RED has zero cancellations. The three crash-regression failures were fixed by preserving stale-target rejection while checking existing occupancy before native availability. No safety assertions were weakened to make them pass. Other retained tests were migrated from immediate creation to the approved asynchronous Operation contract and from obsolete multi-target fresh sends to explicit active transitions.

Reproduce with `npm test` and `npm run check` from `server/`. Focused runs used `node --test tests/lifecycle.test.mjs`, `node --test tests/independent-executions.test.mjs` and targeted name filters for the two hardening reproductions.

## Files and scope

Relative to the task-start snapshot: 14 backend files changed, 750 lines added and 87 removed (net +663). Most additions are tests. Runtime additions are the small session service/fake provider, active/creation metadata and guards in the existing store/execution/router. Full file accounting:

| File | Added | Removed | Net |
| --- | ---: | ---: | ---: |
| `server/src/app.mjs` | +18 | −6 | +12 |
| `server/src/executions.mjs` | +16 | −6 | +10 |
| `server/src/sessions.mjs` | +126 | −0 | +126 |
| `server/src/store.mjs` | +22 | −13 | +9 |
| `server/tests/conversations.test.mjs` | +18 | −10 | +8 |
| `server/tests/current-results.test.mjs` | +17 | −9 | +8 |
| `server/tests/executions.test.mjs` | +35 | −25 | +10 |
| `server/tests/helpers/crash-child.mjs` | +5 | −2 | +3 |
| `server/tests/helpers/creation-crash-child.mjs` | +21 | −0 | +21 |
| `server/tests/http.test.mjs` | +34 | −2 | +32 |
| `server/tests/independent-executions.test.mjs` | +161 | −0 | +161 |
| `server/tests/lifecycle.test.mjs` | +223 | −0 | +223 |
| `server/tests/recovery.test.mjs` | +32 | −2 | +30 |
| `server/tests/surfaces.test.mjs` | +22 | −12 | +10 |

Documentation: root agent-guide status, PLAN progress, API inventory, the T11.1/T11.2 approval record and this review. Every `ios/` file matches its task-start SHA-256 manifest. SPEC, package/lockfile, authentication module, HTTP listener, core response/privacy helpers, CLI administration and main entry-point are unchanged. No dependency, production setting, native retention policy, service or infrastructure was added. Nothing is staged, committed or pushed.

## Limitations and security findings

- No remaining material blocker was found for these synthetic tasks. Fixed-owner authentication, original target association, exact-input conflicts and private storage remain. Hardened findings are covered by observed failing tests: bounded identity metadata, pinned admitted physical identity, creation-result ownership and uncertain-slot precedence.
- The fake native provider’s records live in process memory. Restart tests deliberately retain/inject that provider to model OpenClaw as an independent service. Restarting the default standalone mock without its fake records preserves the active ID but honestly reports its context unavailable; it never reconstructs/adopts a session from app mappings. Real native persistence, initialization, expected-session RPC enforcement, response decoding and authorization remain T12/T13/T15 verification.
- One API process owns execution/restart recovery, as in the accepted backend. No multi-worker/distributed deployment guarantee was introduced. An uncertain creation blocks another creation until authoritative/manual reconciliation; neither a lookup nor a fresh UUID automatically repeats the factory call. Some uncertainty may remain inconclusive under the approved product limitation.
- A known active opaque ID is required for validation. The API exposes no catalog or current-ID discovery route. Client ID persistence is T4.1; a completely lost client ID/enrollment recovery is not silently solved by selecting a previous native record.
- Response bodies remain short-lived RAM data. Body loss does not erase verified completion; known turn completion still does not confirm a particular external side effect. Read-only provider inspection failure does not imply expiry or authorize replacement.
- iOS active-ID persistence, outstanding-work confirmation UI, status-notice presentation and live integration are not implemented by these backend tasks. Server associations prevent retargeting; future UI routing must honor them. No T4.1 work began, and no actual OpenClaw/Lume state was contacted or changed.

The owner subsequently approved both tasks. Their accepted evidence is preserved here; T4.1/T4.2 are separately authorized.
