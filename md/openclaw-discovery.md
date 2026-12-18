# OpenClaw read-only discovery

Task: D1. Status: started early alongside T1; installed interface inspection remains outstanding. After accepting C3, the owner requested a [manual read-only discovery packet](d1-discovery-commands.md) and will execute it on Lume and return sanitized results. Packet prepared, not executed by the agent. Gate A has not passed. No T8 or live adapter implementation is authorized by this record.

## Observations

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
| Installed OpenClaw version and supported transport | Not verified; handoff version remains a historical claim |
| Cortana-only binding and app-session isolation | Not verified |
| Tool-policy provenance and initialization behavior | Not verified |
| Complete durable visible history through compaction | Not verified; Gate B decision remains open |
| Dispatch/status/request recovery semantics | Not verified |
| Completed visible output versus internal/tool output | Not verified |
| Least practical API service identity and permissions | Not verified |
| Current Serve routing and private deployment configuration | Not inspected |
| Existing backup coverage and applicable prior evidence | Not inspected beyond the source handoff |

No agent turns, sessions, synthetic writes, service actions, state/database access, credential reads or configuration changes occurred. No secrets or private transcripts were collected.

## Safe continuation

T2–T7 mock-based native development is complete and C3 is owner-accepted after the physical-iPhone walkthrough. The current instruction authorizes discovery command preparation only; await the owner's sanitized results. Do not begin T8. Keep live adapter work blocked until installed interfaces and required authority/history guarantees are verified.

Resume D1 when an existing authorized read-only route is available, or the owner provides sanitized installed documentation and narrowly scoped inspection results. Do not request a password, enable broad sudo, change production access policy or treat these failures as permission to bypass the service-account boundary. An alternative inspection mechanism must itself be authorized and preserve all read-only constraints.
