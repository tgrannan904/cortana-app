# Gate 2 — owner-assisted read-only retention packet

Authorized 2026-12-20: maximum 20 minutes of targeted retention review. Assessment started 19:36 UTC and stopped within 20 minutes. Owner-assisted results and the bounded review are recorded in [findings](gate-2-findings.md). Commands below are the historical packet, not authorization to repeat discovery. Do not count missing results as successful verification. No configuration writes, Gateway requests, credentials, transcript contents, service changes, sessions or cleanup.

Run as `openclaw` on Lume. Review output before sharing. These commands inspect allowlisted settings, static package source and filesystem metadata. Do not paste full configuration, service environments, backup contents or private messages.

## Settings and installed implementation references

```bash
OC="$HOME/.openclaw/tools/node-v24.22.1/lib/node_modules/openclaw"

for key in session.maintenance cron.sessionRetention; do
  printf '\nSETTING %s\n' "$key"
  openclaw config get "$key" --json
done

rg -n -g '*.mjs' \
  'function resolveSessionMaintenanceConfig|function resolveSessionMaintenance|DEFAULT.*MAX_DISK|maxDiskBytes === false|resetArchiveRetention|active-session-cap' \
  "$OC/dist" | head -n 100

rg -n -i -g '*.md' \
  'per-agent.*maintenance|maintenance.*per-agent|maintenance.*override|agents\.list.*maintenance|archived.*history|history.*archived' \
  "$OC/docs/concepts" "$OC/docs/reference" "$OC/docs/gateway" | head -n 60
```

Unset keys require resolution against installed defaults; they do not imply disabled cleanup. Search output is bounded and may require a narrowly selected source read. Absence of matches does not establish absence of a supported override. CLI settings are not independent proof of the running service's configuration/profile or applied state.

## Capacity and aggregate native storage

```bash
df -B1 "$HOME/.openclaw"

python3 - <<'PY'
from pathlib import Path
import json
import subprocess

root = Path.home() / ".openclaw" / "agents"
totals = {
    "cortana": {"sqlite_logical_bytes": 0, "session_artifacts_allocated_bytes": 0},
    "other_agents_combined": {"sqlite_logical_bytes": 0, "session_artifacts_allocated_bytes": 0},
}
errors = 0
for agent in root.iterdir():
    if not agent.is_dir() or agent.is_symlink():
        continue
    bucket = totals["cortana" if agent.name == "cortana" else "other_agents_combined"]
    for suffix in ("", "-wal", "-shm"):
        path = agent / "agent" / ("openclaw-agent.sqlite" + suffix)
        try:
            if path.is_symlink():
                errors += 1
            elif path.exists():
                bucket["sqlite_logical_bytes"] += path.stat().st_size
        except OSError:
            errors += 1
    artifacts = agent / "sessions"
    if artifacts.is_symlink():
        errors += 1
    elif artifacts.is_dir():
        result = subprocess.run(
            ["du", "-s", "-B1", "--", str(artifacts)],
            capture_output=True, text=True
        )
        if result.returncode == 0:
            bucket["session_artifacts_allocated_bytes"] += int(result.stdout.split()[0])
        else:
            errors += 1
print(json.dumps({"storage": totals, "measurement_errors": errors}, indent=2))
PY
```

Measurements use documented default paths. Custom storage locations or separate mounts require targeted confirmation. SQLite logical sizes include main/WAL/SHM and may include non-history state. Session-artifact figures are allocated bytes, not logical bytes. Do not add the figures and claim exact transcript-only consumption. Active writes can change measurements while this non-snapshot inspection runs. Errors or missing paths leave coverage unverified.

## Existing backup facts — summary only

Return already-known sanitized facts, marking unknown items unknown:

- Existing mechanism and whether it covers active and archived SQLite history for Cortana and the required session/artifact/cold directories.
- SQLite consistency method, relevant exclusions and backup retention.
- Latest successful backup and applicable existing restore evidence.
- Access protections and encryption as already documented; no keys or credential values.

Do not inspect archive contents, trigger a backup/restore, print unit environments or introduce new tooling. Native backup support alone does not prove existing coverage.

## Current recommendation and unresolved findings

The installed documentation supports `session.maintenance.maxDiskBytes: false` as a candidate to disable disk-budget enforcement. Subsequent owner-assisted schema/resolver/enforcement excerpts confirmed support and the inspected disabled-budget guards. Prefer this narrow candidate over disabling all maintenance if it satisfies the requirements. The inspected strict agent schema and canonical resolver expose only global maintenance policy; the recommended change would affect other agents' disk-budget reclamation. Unbounded retention increases disk-growth and capacity-management obligations; no finite capacity measurement proves indefinite operation.

Documented archived-session discovery and retained history readers are promising but do not prove full original-message retrieval. Deleted logical sessions can require admin authority to read retained transcripts; that is outside Option B and is not an acceptable fallback.

See [findings](gate-2-findings.md). Gate 2 remains open; no production policy change, runtime history test, Gate 3, T12 or Git publication is authorized.
