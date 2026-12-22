# Gate 1 closure decision — owner-approved

Status: **CLOSED by explicit owner approval on 2026-12-20**, under the revised Option B credential-authority/native-binding criteria. The owner accepted the recommendation and the specific limitations below. The original offline review and formal recording made no Gateway contact, native state/credential change, cleanup, implementation or Git publication. Closing Gate 1 does not close the whole discovery/security Gate A, authorize Gate 2/Gate 3/T12, or establish production readiness.

## Approved closure criteria and exact test status

The owner accepts the demonstrated device-only backend authentication, effective write permission verification, explicit pairing/execution-approval denials, one empty native Cortana creation and canonical key/returned-ID/agent binding. The Cortana API remains the primary application-level boundary under the accepted broader credential risk.

| Original native step | Recorded status | Closure treatment approved by owner |
|---|---|---|
| 1–2 | Passed: initial synthetic key/ID absence | Retained verified evidence |
| 3 | Passed: exactly one empty Cortana session created | Retain the session for owner-directed cleanup |
| 4–5 | Passed: canonical key/returned-ID/Cortana binding | Retained verified evidence |
| 6 | Ambiguous INVALID_REQUEST; **not passed** | Retired as a native Gate 1 closure condition; diagnostic limitation remains |
| 7 | **Unexecuted** | Retired as a native Gate 1 closure condition |
| 8 | **Unexecuted** | Auxiliary post-creation missing-ID coverage gap explicitly accepted by owner |

The original eight-step sequence did not pass in full and is not relabeled as such. Steps 6–7 security assertions are mandatory actual T12 API/adapter-boundary acceptance, including zero upstream dispatches for manipulated authority fields. Step 8's postcondition remains unverified; no read was run to complete it. All Option B credential protections, restricted deployment account, RPC allowlist, server-controlled mappings/parameters, policy/integration preservation and later gates remain mandatory. No cleanup or additional native action is authorized.

## Verified capabilities supporting closure

| Objective | Evidence and limit |
|---|---|
| Dedicated operator device credential | Owner-assisted native inventory matched the dedicated identity, operator role, approved effective write authority, one non-revoked operator token and no unexpected device/pending entries. Independent revocation is documented by the native CLI; a destructive live revocation test was not performed. |
| Normal backend authentication without shared credentials | Approved backend connections used only the existing dedicated device token and signed identity, requested exactly `operator.write`, and negotiated protocol 4/operator. No shared-token/password/bootstrap or alternate cached-token fallback. Credential/identity/result permissions were verified 0600; restricted production service-account deployment is still future work. |
| Bounded effective-authority verification | Successful synthetic-key session resolution with an absence result; explicit FORBIDDEN/MISSING_SCOPE denials for pairing and execution-approval lists. Persisted redundant read/session-write scopes are implied by write, not independent privileges. These probes are not an exhaustive authorization audit. |
| Empty native Cortana session creation | Both initial absence checks passed before exactly one create call. Returned key matched the prepared Cortana key, native session ID was nonempty, and no run or worktree was reported. No message, initialization turn, tool call or policy override was submitted. |
| Canonical native binding | Separate resolution by the created key and returned native ID both confirmed the same key and agent `cortana`. This resolves the demonstrated ordinary session-access blocker under write; it does not prove app-owner isolation, history durability, messaging, initialization or tool behavior. |

Full commands, approval provenance and outcomes are in [Gate 1 evidence](gate-1-verification.md). The successful session is retained at `agent:cortana:cortana-gate1:b6496556-c22f-443f-aea6-91aa21fa1c6d` for owner-directed cleanup. No further creation or reuse of a create invocation is proposed.

## Why step 6 could not be classified precisely

The saved result preserves Gateway `INVALID_REQUEST`, an unknown diagnostic classification, and no recognized structured detail code/type. `redactGatewayError` in the temporary requester intentionally serializes only closed code/type sets and canonical messages. Unrecognized raw text/details are suppressed rather than logged. The negative-test pass condition separately required INVALID_REQUEST, no structured missing-scope error, the literal field name `agentId`, and recognized parameter-error wording. That conjunction did not match.

The evidence cannot distinguish unsupported-field rejection with different wording, a supported selector that failed agent lookup, another precondition failure, or an unrecognized structured reason. The original raw error is gone. Do not infer an exact cause, count the error code alone as a schema-validation pass, or weaken redaction merely to obtain a pass.

The test design also assumed that an `agentId` absent from the SDK 2026.8.1 describe-parameter schema must be invalid on Gateway 2026.10.8. Shared wire version 4 does not establish identical parameter sets. The supplied installed handler reads `params.agentId`; that makes the assumption particularly unsafe, but does not by itself prove the installed validator accepts it. Further native schema exploration is unnecessary for the proposed API-boundary closure decision.

## Security value of native steps 6–7 under Option B

If they passed, these tests would establish that particular native request fields are rejected in that installed protocol shape. They would not establish fixed application ownership, Cortana-only routing, an app-session namespace, separation from Discord, or resistance to a stolen backend credential. The broad native operator credential may legitimately support agent/session selectors; the Cortana application must prevent clients from selecting them.

The accepted boundary is the dedicated Cortana API. It authenticates the fixed application owner, maps opaque app IDs to server-owned Cortana sessions and constructs allowlisted upstream requests. Therefore the security assertions must be tested there, including proof that rejected input results in **zero upstream dispatches**. Native schema validation remains useful compatibility/defense-in-depth evidence, but these two probes are redundant as prerequisites for the primary application boundary.

Existing evidence is reused rather than duplicated:

- [Conversation creation overrides](../server/tests/conversations.test.mjs#L43), [patch closure](../server/tests/conversations.test.mjs#L67) and [foreign-owner/unknown IDs](../server/tests/conversations.test.mjs#L117).
- [Message authority fields](../server/tests/executions.test.mjs#L143) and [owner/conversation-bound recovery](../server/tests/executions.test.mjs#L154).
- [Foreign-session/request history](../server/tests/history.test.mjs#L130) and [closed history queries/ownership](../server/tests/history.test.mjs#L151).

These are existing mock tests, not live adapter acceptance. No application tests were added retrospectively and no implementation was changed during this review. Existing 121/121 disposable requester evidence was reused, not rerun or relabeled as a new native pass.

## Step 8 — separate unexecuted postcondition

Step 8 would repeat the lookup of synthetic missing native ID `2fcd1d00-a003-4e5e-a2cb-b120196baf4a` after creation and the negative tests. Step 2 proved absence only before creation. Step 8 never ran because step 6 correctly stopped the sequence. The sentinel's post-creation absence is therefore **unverified**; neither step 2 nor canonical resolution is a substitute result.

Its purpose is an auxiliary check that the unrelated missing-ID sentinel was not materialized during the intervening operations. It does not establish an additional application identity or authority boundary. Exact created-key and returned-ID binding already passed. The owner explicitly accepted this specific coverage gap for proportionate single-owner Gate 1 closure, without making another live connection merely to finish the checklist. Any future missing-ID read requires separate approval and is not part of closure; no read, creation or cleanup was performed.

## Mandatory T12 security acceptance retained

These enforce the already-approved Option B boundary; they are not new product scope. No T12 work is authorized by this review or by Gate 1 closure alone.

1. Reuse the existing mock API boundary cases and extend them at the actual adapter seam. Rejected client owner/agent/native-session/method/role/scope/tool-policy/delivery overrides must produce no upstream call. Include the relevant upstream-style field names and nested passthrough attempts. Tests must assert behavior and dispatch absence, not depend on native error-message wording.
2. Resolve every conversation, history, execution and archived access through the fixed owner's server-owned mapping. Unknown/foreign IDs, cross-conversation substitutions and Discord/other-agent targets must fail closed without disclosure or dispatch. Valid synthetic operations must construct the fixed Cortana agent and exact mapped native identity; no adoption of existing unrelated sessions.
3. Explicitly allowlist upstream methods and construct parameters server-side. The iPhone and assistant content cannot select arbitrary RPCs or authority. Archive/restore remains application metadata only, with no native archive/delete/knowledge mutation.
4. Keep device credentials/private keys server-side with no normal shared-credential fallback or scope escalation. Verify protected state/secret paths, redacted operational errors/logs and the restricted OS service account before production deployment. No native admin, pairing-management or execution-approval permission is added.
5. Preserve Cortana's existing first-message initialization, authorization, sandbox/tool policies and integrations. Empty-session success is not evidence of live first-turn/tool behavior. T12 adapter tests and later separately approved live acceptance must verify the affected path, reusing prior plugin evidence rather than rerunning full suites. No initialization, calendar/knowledge write or other turn is authorized by closure.
6. Preserve all history retention/completeness/pagination/size/backup and durable execution/uncertainty requirements. Gates 2–3 remain open and unstarted. No claim of complete history, safe recovery, native foreign-owner isolation or production readiness follows from Gate 1.

## Accepted risks and formal decision

The owner has accepted `operator.write` and inherited authority as the minimum broader candidate. A stolen device credential or compromised API process can have authority beyond Cortana/app sessions, including broader reads and operator operations. API validation does not constrain a compromised backend. No verified human profile is established by fallback `gateway-owner` attribution. The tested native permission denials are bounded evidence, and revocation/restart/production service-account behavior has not been newly runtime-tested.

The owner explicitly approved all three decisions: (1) formal Gate 1 closure for the verified credential-authority/native-binding objectives under Option B; (2) retirement of native steps 6–7 as closure conditions in favor of mandatory actual T12 API/adapter-boundary acceptance, preserving ambiguous/not-run statuses; and (3) acceptance of step 8's unexecuted auxiliary gap. Gate 1 alone is marked closed. No permission to begin T12, Gates 2–3, another Gateway call, credential changes or cleanup is implied. The [Gate 2 proposal](gate-2-review.md) is for review only.
