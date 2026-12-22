# T11.1 and T11.2 — backend simplification review

Status: implemented sequentially under the owner’s 2026-12-21 joint authorization; **owner-approved**. T5.1 is owner-approved and closed. T9.1 was not started during that cleanup; subsequent authorized lifecycle work is recorded separately. No iOS implementation changes, OpenClaw/Lume contact, production changes, staging, commits or pushes.

## Result

T11.1 replaced fake transcript publication with request-bound current-operation results. Message acceptance commits existing SQLite execution metadata before dispatch. The synthetic producer returns its execution ID, original request UUID and server-selected session key; all three must match before the service accepts completion or displays output. Only explicit complete visible assistant parts are projected, in order, into the approved `result.replies` shape. Raw reasoning, tool payloads, hidden/unknown records and extra result fields never become API output. A visible incomplete/malformed part makes the entire body unavailable; no clipped snapshot is presented as complete.

Verified completion is persisted independently of text. Missing/incomplete text after verified completion returns `state:"completed"`, `resultAvailability:"unavailable"`, `result:null`. Missing or mismatched execution evidence remains uncertain, tracked and non-replayable. Neither completed nor failed turn status confirms or rolls back a particular external effect. The existing client-facing distinction remains “Request finished. The original response is unavailable.” versus “Outcome uncertain. This request may still complete. Do not resend it.” No new wire-message field was added to the approved Operation shape.

Current result bodies exist only in RAM inside the existing execution service: at most two, reusing the global concurrency bound. A new accepted turn for the same target drops that target’s previous body; restart/close or displacement can also make a former body unavailable. This is not a transcript provider, durable response cache, historical collection API or new service. Opaque reply identity roots remain durable non-content metadata in the existing `assistant_message_id` column; part IDs are stable within the operation. Content is never written to SQLite or application logs. Duplicate replay returns the same operation with HTTP 200; fresh message acceptance returns 202.

T11.2 removed catalog/history readers, naming/archive/restore mutation, pagination validation and snapshot cursors, fake transcript providers and history fixtures. The owner-scoped `GET /requests/{requestId}` replaces the old conversation-scoped status URL, using only the original UUID. Both execution ownership and its original conversation association are validated from protected database mappings. Query/body target overrides cannot retarget a result. Removed routes fail with safe 404/405 responses after authentication; no old route enumerates messages or bindings.

Removal was kept sequential and bounded: first routing/store/validation removal with migrated route assertions; then deletion of the four remaining unused provider/pager/history-test/fixture files after the migrated safety suite passed. The obsolete capture test was retired in T11.1 only after its relevant assertions had replacements. No additional verification gate or owner checkpoint was added.

## Actual exposed endpoint inventory

All routes require the existing fixed-owner bearer credential and emit JSON with `Cache-Control: no-store`. This is a loopback-only local mock, without production TLS/deployment or a native adapter.

| Method and route | Actual local behavior |
| --- | --- |
| `GET /app/v1/health` | Authenticated readiness; no body/query. |
| `POST /app/v1/conversations` | Existing durable/idempotent fake binding creation. Current closed input remains `{requestId}`; 201 for fresh and 200 for repeated creation, returning only `{id,createdAt,updatedAt}`. |
| `POST /app/v1/conversations/{conversationId}/messages` | Closed `{requestId,content}`; 202 after fresh durable acceptance, 200 for a known identical request. Returns a message Operation with independent result availability. |
| `GET /app/v1/requests/{requestId}` | Same-owner message Operation by original UUID, with an available complete current result or explicit unavailable/uncertain status. No query/body. |

There is **no** GET conversation catalog, GET historical messages, PATCH/rename/archive/restore, historical pagination/search or old `/conversations/{id}/requests/{requestId}` route. CLI credential administration remains an existing local owner-only command, not an HTTP endpoint.

The approved [five-route D2.1 target contract](api.md) is unchanged. These tasks do not claim it is fully implemented: `GET /conversations/{id}` availability verification and unified New Chat Operation/creation input, active-pointer compare-and-set, owner-wide cross-kind identity conflict checks and stale-target/confirmation rules remain T9.1 and the existing subsequent tasks. Independent operation behavior across active-pointer transitions still needs T10.1. No placeholder route claims native availability, and no native session is created, reset or deleted here.

## Safety assertion migration

| Retired area | Preserved coverage |
| --- | --- |
| Original-user/history publication and retention | Exact input bytes and protected payload equality remain in execution tests. Acceptance rollback still dispatches zero times. No transcript retention/reconstruction assertion is retained as a V1 requirement. |
| Visible history projection / wrong-session records | Current-result tests check complete ordered multipart text, explicit visibility, hidden/tool/reasoning exclusion, malformed/incomplete text and mismatched request/session/execution identities. |
| Provider loss/restart/metadata restore | Verified completed status and duplicate suppression survive reopen and an isolated metadata-only restore, while response availability becomes unavailable. No content is restored or fabricated. |
| Archive while pending / duplicate after archive | Retained busy/global bounds, original-target binding after another fake creation, same-ID suppression/conflicts and accepted completion. Archive behavior itself is removed. |
| Catalog pagination and mutation validation | Closed creation/message schemas reject naming, archive, cursor and authority fields. Removed-route tests verify authentication, no data exposure, no dispatch and unchanged existing binding metadata. |
| History cursor owner scoping | Owner-scoped request lookup verifies original association, rejects target overrides and returns identical unknown/foreign-request errors. No cursor mechanism remains. |
| Historical database restore | Metadata-only restore checks fixed-owner associations, known status and no replay without a provider. Historical content restoration is intentionally retired. |

Existing auth/revocation/private-file/rate-limit tests, exact-input and target-conflict assertions, rollback/persistence failures, deadline handling, error redaction, known-failure versus uncertainty, and **all three real SIGKILL recovery tests** remain. The reduced test count reflects removed history requirements, not newly passing historical gates. No tests were disabled/skipped to obtain a pass.

## Red → Green → Refactor evidence

Local Node **v25.8.1**, built-in `node:test`/HTTP/SQLite; package/lockfile and dependencies unchanged. Commands run from `server/`.

| Stage | Actual result | Log under `/private/tmp/` |
| --- | --- | --- |
| Existing baseline | 63 passed, zero failed/skipped | `cortana-t1112-baseline-verified.log` |
| T11.1 retained ownership/rollback migration before deletion | 2 passed | `cortana-t111-migrated.log` |
| T11.1 RED: new current-result contract against original implementation | 7 failed, 2 retained checks passed | `cortana-t111-red.log` |
| T11.1 focused GREEN, including execution and real crash tests | 24 passed, zero failed/skipped | `cortana-t111-green-verified.log` |
| T11.1 full regression after retiring obsolete capture tests | 60 passed, zero failed/skipped; syntax passed | `cortana-t111-regression.log`, `cortana-t111-check.log` |
| T11.2 retained closed-route validation before removal | 1 passed | `cortana-t112-migrated.log` |
| T11.2 RED: removed-route/status/provider contract | 5 failed, 1 retained check passed | `cortana-t112-red.log` |
| T11.2 reduced route GREEN | 6 passed | `cortana-t112-routes-green.log` |
| T11.2 migrated safety regression before remaining provider/history files were deleted | 36 passed, zero failed/skipped | `cortana-t112-migrated-green.log` |
| T11.2 regression after removal | 49 passed, zero failed/skipped; syntax passed | `cortana-t112-regression.log`, `cortana-t112-check.log` |
| Final refactor regression | **49 passed, zero failed/skipped; syntax passed** | `cortana-t1112-verified.log`, `cortana-t1112-verified-check.log` |

The response regression compares both parts in full, including a visible part over 4 MiB; the retired provider/snapshot ceilings do not clip a current mock response. A real ephemeral localhost HTTP test additionally verifies complete Markdown response delivery, original request association, stable duplicate replay, no-store headers and denied historical retrieval. Synthetic input/response/internal sentinels are checked against all application-created files; the SQLite statement bindings and logging paths were also reviewed. They contain only metadata, protected bindings and fixed diagnostics.

The sandbox initially prevented existing HTTP tests from binding 127.0.0.1; the authorized local regression was rerun with listener access. An initial focused command used the repository root instead of `server/`, so the crash helper was not found; its working directory and an incorrectly updated fresh-acceptance test expectation were corrected before the 24-test GREEN. These harness/environment failures are not counted as intended RED evidence. The final SIGKILL tests reach their requested crash points, verify expected synthetic effects and prove zero redispatch.

Reproduce the full local checks:

```sh
cd server
npm test
npm run check
```

Focused RED/GREEN used `node --test tests/current-results.test.mjs` and `node --test tests/surfaces.test.mjs`; retained-test migrations used their respective `--test-name-pattern` filters. No native/live integration or iOS test run is claimed.

## Files and line counts

Relative to a snapshot captured before this task, not Git HEAD: **440 lines added, 769 removed; net 329 fewer lines** across 17 backend source/test/fixture files. Runtime source alone is **153 lines smaller**. Documentation is counted separately.

| File | Added | Removed | Net |
| --- | ---: | ---: | ---: |
| `server/src/app.mjs` | 21 | 47 | -26 |
| `server/src/executions.mjs` | 47 | 31 | +16 |
| `server/src/history.mjs` | 0 | 81 | -81 |
| `server/src/pagination.mjs` | 0 | 34 | -34 |
| `server/src/store.mjs` | 2 | 18 | -16 |
| `server/src/validation.mjs` | 0 | 12 | -12 |
| `server/tests/boundaries.test.mjs` | 4 | 6 | -2 |
| `server/tests/conversations.test.mjs` | 6 | 71 | -65 |
| `server/tests/current-results.test.mjs` | 159 | 0 | +159 |
| `server/tests/executions.test.mjs` | 40 | 37 | +3 |
| `server/tests/fixtures/history.json` | 0 | 16 | -16 |
| `server/tests/helpers/crash-child.mjs` | 2 | 2 | +0 |
| `server/tests/history-capture.test.mjs` | 0 | 198 | -198 |
| `server/tests/history.test.mjs` | 0 | 212 | -212 |
| `server/tests/http.test.mjs` | 35 | 1 | +34 |
| `server/tests/recovery.test.mjs` | 3 | 3 | +0 |
| `server/tests/surfaces.test.mjs` | 121 | 0 | +121 |

Documentation changed: root `AGENTS.md`, [PLAN.md](PLAN.md), [api.md](api.md), [T5.1 approval record](t5-1-review.md), and this review. No package/dependency, auth module, HTTP listener, CLI administration, main entry-point or production configuration change. A SHA-256 manifest verifies **every file under `ios/` is unchanged** from task start. Existing unrelated working-tree changes are preserved; nothing is staged.

## Security findings, limitations and review point

- No material security/architectural blocker was found for the authorized cleanup. Authentication precedes route handling, ownership remains fixed/server-controlled, original native-target mappings never cross the API, and input cannot select agent/session/RPC/tools/policies. Protected state permissions, rate/concurrency bounds and durable duplicate facts remain. Mock tests do not close actual native adapter-boundary obligations or reopen Gate 1.
- Uncertain operations continue to occupy their original slot and keep their identity. Unknown lookup never dispatches. Verified completion survives body loss, and no status is represented as proof of a particular external side effect.
- Existing SQLite `title`/`archived` columns are dormant compatibility fields: new rows use empty title/false, and no API exposes or mutates them. Existing rows are not dropped, rewritten or deleted. The legacy-named assistant reference column holds only an opaque identity root. Avoiding a destructive schema migration is deliberate; these columns provide no history functionality.
- The current-result holder contains at most two operation bodies in process memory; prior bodies may become unavailable. There is no persistent content cache/history or historical reader. This is best-effort recovery, not a retention promise.
- The synthetic projection contract and large-response tests do not prove native response identity/visibility, native frame limits or secure expected-session guards. Those remain the existing T12/T13/T15 obligations. No new production response bound or infrastructure was invented here.
- The four-route local inventory and legacy creation response are a deliberate intermediate task boundary, not the full five-route product. T9.1/T10.1 and later tasks remain necessary before a functional live V1. **Do not begin T9.1 without owner authorization.**

The owner subsequently approved both tasks. T9.1/T10.1 implementation is separately authorized; this record remains the evidence for the accepted cleanup.
