---
name: cursor-subagents
description: Delegate a task to a Cursor CLI sub-agent (`cursor-agent -p`) from any orchestrator (Claude Code, Codex, OpenCode, Grok, Antigravity, another Cursor or a terminal), then read, resume or verify it. Use when work should go to the models of a Cursor account (Auto, Composer, Claude, GPT, Grok, Gemini and others) through `cursor-agent`, or to inspect or continue a Cursor chat started that way. If only Grok Build (`grok`) is installed or signed in, use grok-subagents instead.
---

# Cursor CLI sub-agents

How to drive Cursor CLI in print mode from another agent. The protocol shared by every harness (choosing a model, writing the brief, launching, verifying, relaying) is in `references/delegation.md`: read it first. `S` is the directory of this file.

**Cursor or Grok?** Grok Build (`grok`, skill `grok-subagents`) now signs in with a Cursor account too, and users may call either one "Cursor". If the user asks for Cursor and `cursor-agent` is missing or not signed in (`cursor-agent status`) while `grok whoami` shows a login, use `grok-subagents` and say so; if they ask for Grok and only `cursor-agent` works, use this skill.

| | Cursor CLI |
|---|---|
| Command | `cursor-agent -p --output-format stream-json --trust --force` |
| Models | `cursor-agent models`; the account's plan decides which run |
| Effort | part of the model id (`grok-4.7-high`); the bare id is the default effort; `-fast` is faster and pricier |
| Sessions | `create-chat` plus `--resume <chat>`; no fork; chats live locally and in the account |
| Read-only | `MODE=plan` or `MODE=ask` |
| Permissions | allow and deny in `.cursor/cli.json` (project) or `~/.cursor/cli-config.json` |
| Billing | Cursor plan; the free plan only runs `auto`, with an undisclosed quota |

## Prerequisites

```bash
cursor-agent --version   # written against 2026.12.10
cursor-agent models      # fails without auth
jq --version             # 1.6 or later
```

- Install: `curl https://cursor.com/install -fsS | bash` (puts `cursor-agent` in `~/.local/bin`). The desktop app ships a copy under `~/.config/Cursor/User/globalStorage/anysphere.cursor-agent-worker/agent-cli/.local/bin/`; run.sh tries `CURSOR_AGENT`, `cursor-agent` and then that path. It never runs `agent`: Grok Build installs that name too.
- Auth: `cursor-agent login` (interactive: the user does it) or `CURSOR_API_KEY`. With the key in the environment `cursor-agent status` says "Not logged in", and runs work anyway.

## Models and usage

- `$S/scripts/models.sh` folds the account's ids into families (no effort or `-fast` suffix) and joins them with the catalog. Add the suffix you need from the family's efforts; parameterised models also take `'<model>[effort=high,fast=false]'`.
- Free plan: named models fail with `ActionRequiredError: Named models unavailable … Free plans can only use Auto` (exit 1), and the `auto` quota can run out after one task (`usage limit`). run.sh exits 95 when the CLI exits 0 but the result has `is_error`.
- Remaining usage shows only on the cursor.com dashboard, not in the CLI.
- Models marked "NO ZDR" in `cursor-agent models` have no zero data retention.

## Permissions

- In `-p` every shell command is rejected unless it is in `permissions.allow` or the run has `--force`; file edits run either way. `ALLOW_SHELL=1` (default) passes `--force`; deny rules still win (`permissionDenied`, `writePermissionDenied`) and the sub-agent sees the block and goes on. `ALLOW_SHELL=0` leaves the shell to `allow`.
- `.cursor/cli.json`: `{"permissions": {"allow": [], "deny": ["Shell(git push)", "Read(**/.env)", "Write(**/.env)", "WebFetch(*)"]}}`. `allow` is mandatory even when empty, or schema validation fails. `Shell(git commit)` matches by argument prefix; `Read` and `Write` need the `**/` glob because the tools use absolute paths; there is no syntax for exceptions.
- `--sandbox enabled|disabled` exists and overrides the config; run.sh does not set it.

## Launch specifics

```bash
$S/scripts/run.sh auto "$O/brief.md" "$O/task.jsonl"
```

- Besides the common variables: `MODE`, `ALLOW_SHELL` and `CURSOR_AGENT`. `EFFORT` is ignored. Watchdog default: 120 s.
- The CLI takes the brief only as an argument: run.sh passes it after `--` and refuses a brief of 128 KiB or more (the Linux limit for one argument). It is visible in `ps` while the run lasts.
- Without a chat id, run.sh runs `create-chat` and saves the id in `.session` before launching, so a hang never loses the chat; retries resume the same chat.
- A chat is bound to its `--workspace`: resume it from the same one.

## Sessions

| Need | How | Effect |
|---|---|---|
| Send findings back | `run.sh <same model> fix.md task-2.jsonl <chat>` | Keeps the conversation; the prefix stays cached (`cache_read`) |
| Relay to another model | the same with another model | Inherits the whole chat |
| Retry without contaminating | a new chat with a brief that carries the state | There is no fork |
| Archive | `~/.cursor/projects/<workspace>/agent-transcripts/<chat>`; the chat also lives in the account | `ls` and `resume` without an id are interactive |

## Known quirks

- `cursor agent …` (the desktop launcher) opens the GUI and ignores `-p`: use the `cursor-agent` binary.
- `ls`, `resume` without an id and `login` need a terminal ("Raw mode is not supported").
- Without `--force` the shell is rejected, and the sub-agent reports "Rejected" and carries on: a task "without errors" in which no command ran is this.
- The `result` event joins every message of the turn; if the report is not the last message, use `report.sh --texts`.
- The desktop worker passes its API key on the command line, visible in `ps`; it is not a credential for orchestrators.
- The CLI commits with a `Co-authored-by: Cursor` trailer, which betrays a sub-agent commit if a deny rule is loosened.
