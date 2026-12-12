# Known issues

Bugs in the scripts, harness problems and things not yet verified. When an item is settled, move what stays true into the "Known quirks" of the skill it concerns and delete it here.

| # | Area | Issue | Status |
|---|---|---|---|
| 1 | all | The scripts were rewritten around a shared `lib.sh` (watchdog, reports, catalog table, `turn_failed`, `prompt_arg`) and have not run against the CLIs yet, the new grok and antigravity skills included. Run `dev/smoke.sh` once per harness. | to verify |
| 2 | claude | `report.sh` follows the documented stream-json events (`system` init, `assistant`, `user`, `result` with `permission_denials`); not yet checked against real output. | to verify |
| 3 | claude | The docs say deny rules are evaluated first, but not explicitly that they hold under `PERMISSION_MODE=bypassPermissions`. | to verify |
| 4 | opencode | Projects still on the V1 `permission` map (`bash`, `task`): confirm that OpenCode 2.5 still enforces it, or migrate them to V2 `permissions`. | to verify |
| 5 | opencode | run.sh now maps an `error` event with exit 0 to exit 95; confirm that a real quota or 429 failure writes that event. | to verify |
| 6 | codex | Do project rules (`.codex/rules/`) load when the project is not trusted (`--trust`)? | to verify |
| 7 | all | With skills linked in both `.claude/skills` and `.agents/skills`, OpenCode, Cursor and Grok read both: check whether they list each skill twice. | to verify |
| 8 | cursor | `--sandbox enabled` and `--auto-review` are new: evaluate them as safer alternatives to `--force`. | open |
| 9 | grok | report.sh follows the documented `stream-json` events (`tool_call` bodies `shellToolCall`, `readToolCall`, `function`); check against real output, and that `--trust` loads the project's `.grok/config.toml` deny rules under `--always-approve`. | to verify |
| 10 | antigravity | report.sh follows the documented `step_update` and `result` events; check against real output, including how `text_delta` arrives on `DONE` steps. | to verify |
| 11 | antigravity | Does `--settings` with only `permissions` merge with the user's `settings.json` rules or replace them? Do `read_file(.env.*)` patterns match as globs? Does a bare family (`gemini-4-hydrogen`) plus `--effort` work? | to verify |
| 12 | antigravity | Print mode in a workspace outside `trustedWorkspaces`: does it run, refuse or skip project files? | to verify |
| 13 | cursor | run.sh now passes the brief after `--`: confirm `cursor-agent` takes it as the prompt. | to verify |
| 14 | opencode | 2.5 reads the message from stdin when `run` gets no message argument (seen in its code): confirm live. Confirm the `providers` form of `variants` (`[{"id": "high", "settings": {…}}]`) and of an OpenRouter model declaration. | to verify |
