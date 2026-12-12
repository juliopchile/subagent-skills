---
name: claude-subagents
description: Delegate a task to a Claude Code sub-agent (`claude -p`) from any orchestrator (Codex, Cursor, Grok, OpenCode, Antigravity, another Claude Code or a terminal), then read, resume, fork or verify it. Use when work should go to Claude models (Fable, Opus, Sonnet, Haiku) through the Claude Code CLI, or to inspect or continue a session started that way.
---

# Claude Code sub-agents

How to drive Claude Code in print mode from another agent. The protocol shared by every harness (choosing a model, writing the brief, launching, verifying, relaying) is in `references/delegation.md`: read it first. `S` is the directory of this file.

| | Claude Code |
|---|---|
| Command | `claude -p --output-format stream-json --verbose`, brief on stdin |
| Models | aliases `fable`, `opus`, `sonnet`, `haiku` (the newest of each family) or full ids; no command lists them |
| Effort | `EFFORT=low\|medium\|high\|xhigh\|max` (`--effort`) |
| Sessions | resume by id, fork (`FORK=1`); stored per workspace under `~/.claude/projects/` |
| Read-only | `PERMISSION_MODE=plan` |
| Permissions | a permission mode plus allow, ask and deny rules in `.claude/settings.json` |
| Billing | Claude subscription (5-hour and weekly limits) or API key (per token) |

## Prerequisites

```bash
claude --version     # written against 2.1.332
claude auth status   # a subscription login, or ANTHROPIC_API_KEY in the environment
jq --version         # 1.6 or later
```

## Models and usage

- `$S/scripts/models.sh` prints the catalog: Claude Code cannot list models. An alias always resolves to the newest model of its family; a full id pins one.
- Subscription limits apply per 5-hour window and per week; `/usage` in an interactive session shows what is left. A run that hits them ends with `is_error` (run.sh exits 95; report.sh prints the message).
- Every run reports `total_cost_usd`, its API price even under a subscription; report.sh prints it as `cost`.

## Permissions

- Print mode cannot ask anyone: run.sh passes `--permission-prompts none`, so whatever would prompt is denied and the sub-agent sees the denial. report.sh counts denials (`denied=`) and marks them with `--tools`.
- `PERMISSION_MODE` (default `acceptEdits`): `acceptEdits` edits files in the workspace; `plan` is read-only; `dontAsk` runs only what rules pre-approve; `auto` lets a classifier approve (depends on plan and model); `bypassPermissions` skips every check, only for disposable environments.
- `ALLOW_SHELL=1` (default) adds `--allowedTools Bash` for this run only, so the sub-agent can run its checks; deny rules still win. `ALLOW_SHELL=0` leaves the shell to the allow rules.
- Rules in `.claude/settings.json` (`permissions.allow`, `ask`, `deny`): deny wins over ask and allow, and an allow cannot carve an exception out of a deny. `Bash(git push *)` also matches a bare `git push`; `Read(.env)` and `Edit(.env)` match at any depth; `Read(!.env.example)` after a deny carves that file out.

## Launch specifics

```bash
EFFORT=high $S/scripts/run.sh sonnet "$O/brief.md" "$O/task.jsonl"
```

- Besides the common variables: `PERMISSION_MODE`, `ALLOW_SHELL` and `FORK=1`. Watchdog default: 120 s.
- The sub-agent loads the workspace like an interactive session: `CLAUDE.md`, settings, skills, hooks and MCP servers. A project hook or MCP server runs for it too.

## Sessions

| Need | How | Effect |
|---|---|---|
| Send findings back | `run.sh <same model> fix.md task-2.jsonl <session>` | Keeps the conversation; the prefix stays cached |
| Relay to another model | the same with another model | `--model` switches the model on resume; no cache |
| Retry without contaminating | `FORK=1 run.sh … <session>` | New id in `.session`; the original stays intact |
| Archive | `~/.claude/projects/<workspace path>/<session>.jsonl` | Resumes only from the same workspace |

## Known quirks

- In print mode a settings file that fails validation is silently ignored (`claude --help`): a typo in `.claude/settings.json` drops its deny rules without warning. Check it with `jq . .claude/settings.json` and try one denied command.
- `--output-format stream-json` needs `--verbose` with `-p`; run.sh passes it.
- Print mode skips the workspace trust dialog: delegate only in workspaces you trust.
- The sub-agent can start sub-agents of its own (the `Agent` tool); deny `Agent` to prevent it.
- `--no-session-persistence` makes a session impossible to resume; run.sh never uses it.
