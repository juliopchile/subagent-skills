---
name: antigravity-subagents
description: Delegate a task to a Google Antigravity CLI sub-agent (`agy --print`) from any orchestrator (Claude Code, Codex, Cursor, Grok, OpenCode, another Antigravity or a terminal), then read, resume or verify it. Use when work should go to Gemini models through Antigravity (AGY), on a free or paid Google account, or to inspect or continue an Antigravity conversation started that way.
---

# Antigravity sub-agents

How to drive the Antigravity CLI (`agy`) in print mode from another agent. The protocol shared by every harness (choosing a model, writing the brief, launching, verifying, relaying) is in `references/delegation.md`: read it first. `S` is the directory of this file.

| | Antigravity CLI |
|---|---|
| Command | `agy --print=<brief> --output-format stream-json --mode accept-edits` |
| Models | `agy models`; the account decides which (a free account: Gemini 4 Hydrogen) |
| Effort | part of the model id (`gemini-4-hydrogen-high`), or `EFFORT` (`--effort`) |
| Sessions | resume by conversation id (`--conversation`); no fork outside the interactive UI |
| Read-only | `MODE=plan` |
| Permissions | allow, ask and deny rules in `settings.json` (`permissions`); a mode on top |
| Billing | Google account plan: free and AI Plus refill a quota weekly; Pro and Ultra every five hours up to a weekly limit |

## Prerequisites

```bash
agy --version   # written against 1.5.30
agy usage       # the quota left; fails without a login
jq --version    # 1.6 or later
```

- Sign-in: run `agy` once in a terminal (Google OAuth: the user does it); print mode reuses the cached login and, without one, exits with `authentication required`. An API key works only with `"modelProvider": "gemini"` in `~/.gemini/antigravity-cli/settings.json` plus `GEMINI_API_KEY`.

## Models and usage

- `$S/scripts/models.sh` folds the account's ids into families (no effort suffix) and joins them with the catalog. Pass the suffixed id to run.sh (`gemini-4-hydrogen-high`); `EFFORT` adds `--effort`.
- `agy usage` shows the share of the weekly limit left and when it resets. A run that cannot answer (quota, unknown model) ends with `status: "ERROR"` and exits 1; a bad `--model` does not fall back to another model.
- The CLI may collect usage data for Google; the setting lives in the account, not in `settings.json`.

## Permissions

- Print mode cannot ask: a call that needs approval is soft-denied, the sub-agent is told and goes on, and the run still exits 0. `ALLOW_SHELL=1` (default) passes `--dangerously-skip-permissions`, so every call not denied runs; deny rules apply in every mode. `ALLOW_SHELL=0` keeps the shell to the allow rules.
- `MODE`: `accept-edits` (default) edits files in the workspace; `plan` is read-only; `auto` lets a classifier decide and needs the sandbox.
- Rules: `"permissions": {"allow": [], "ask": [], "deny": []}` in `~/.gemini/antigravity-cli/settings.json`. Syntax `action(target)`: `command(git push)` matches by word prefix (the bare command too); `command(regex:…)` per token; `read_file(path)` and `write_file(path)` cover a directory recursively (`write_file` implies read); `read_url(domain)` and `execute_url(domain)` for the web; `mcp(server/tool)`. `deny` wins over `ask` and `allow`; there is no exception syntax.
- Project permissions are stored outside the repository (in Antigravity's own project records), so a repository cannot carry them. This skill's convention: `.agents/antigravity-settings.json` in the workspace (see `templates/`) holds `{"permissions": …}` and run.sh passes it with `--settings` for that run. `SETTINGS=<file>` points elsewhere; `SETTINGS=` turns it off.
- Writes outside the workspace need approval, so print mode denies them unless `allowNonWorkspaceAccess` is set; reads outside are allowed.
- `SANDBOX=1` (`--sandbox`): Linux namespaces; writes only in the workspace, temp and build caches; no network except the domains `read_url` allows; `~/.ssh` and `.env` hidden. It does nothing where unprivileged user namespaces are blocked.

## Launch specifics

```bash
$S/scripts/run.sh gemini-4-hydrogen-high "$O/brief.md" "$O/task.jsonl"
```

- Besides the common variables: `MODE`, `ALLOW_SHELL`, `SANDBOX`, `SETTINGS` and `AGY`. Watchdog default: 120 s.
- The CLI takes the brief only as the value of `--print`: run.sh passes `--print=<brief>` (a leading `-` is safe) and refuses a brief of 128 KiB or more (the Linux limit for one argument). It is visible in `ps` while the run lasts.
- The sub-agent reads `GEMINI.md` and `AGENTS.md`, and the skills, rules, hooks and MCP servers under `.agents/` from the working directory up to the repository root, plus `~/.gemini/config/`.

## Sessions

| Need | How | Effect |
|---|---|---|
| Send findings back | `run.sh <same model> fix.md task-2.jsonl <conversation>` | Keeps the conversation |
| Relay to another model | the same with another model | `--model` applies to the resumed conversation |
| Retry without contaminating | a new conversation with a brief that carries the state | `/fork` is interactive only |
| Archive | `agy conversations list`; stored under `~/.gemini/antigravity-cli/` | Conversations are scoped to the working directory: resume from the same one |

## Known quirks

- Tokens, turns and duration in the `result` event add up the whole conversation, not this run: report.sh labels them `(conversation)`.
- A soft-denied call does not fail the run: check `report.sh --tools` for `[error: …]` and the stderr notice.
- A workspace that is not in `trustedWorkspaces` (`settings.json`) has not been tried in print mode: trust it in an interactive `agy` first.
- `agy -p` with no value is an error: `--print` takes the prompt as its value.
