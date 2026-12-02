# Known issues

Bugs in the scripts, harness problems and things not yet verified. When an item is settled, move what stays true into the "Known quirks" of the skill it concerns and delete it here.

| # | Area | Issue | Status |
|---|---|---|---|
| 1 | all | The scripts were rewritten around `scripts/common/lib.sh` (shared watchdog, reports and catalog table) and have not run against the CLIs yet. Run `dev/smoke.sh` once per harness. | to verify |
| 2 | claude | `report.sh` follows the documented stream-json events (`system` init, `assistant`, `user`, `result` with `permission_denials`); not yet checked against real output. | to verify |
| 3 | claude | The docs say deny rules are evaluated first, but not explicitly that they hold under `PERMISSION_MODE=bypassPermissions`. | to verify |
| 4 | opencode | Projects still on the V1 `permission` map (`bash`, `task`): confirm that OpenCode 2.4 still enforces it, or migrate them to V2 `permissions`. | to verify |
| 5 | opencode | run.sh cannot tell a failed turn that exits 0 (quota, 429) from a good one: find the event that marks it and map it to exit 95, as the other harnesses do. | open |
| 6 | codex | Do project rules (`.codex/rules/`) load when the project is not trusted (`--trust`)? | to verify |
| 7 | all | With skills linked in both `.claude/skills` and `.agents/skills`, OpenCode and Cursor read both: check whether they list each skill twice. | to verify |
| 8 | cursor | `--sandbox enabled` and `--auto-review` are new: evaluate them as safer alternatives to `--force`. | open |
