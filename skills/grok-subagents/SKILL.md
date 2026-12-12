---
name: grok-subagents
description: Delegate a task to a Grok Build sub-agent (`grok -p`, xAI's coding CLI) from any orchestrator (Claude Code, Codex, Cursor, OpenCode, Antigravity, another Grok or a terminal), then read, resume, fork or verify it. Use when work should go to Grok models, or when the user says "Cursor" but only `grok` is installed or signed in (Grok Build signs in with a Cursor account), or to inspect or continue a Grok session started that way.
---

# Grok Build sub-agents

How to drive Grok Build in headless mode from another agent. The protocol shared by every harness (choosing a model, writing the brief, launching, verifying, relaying) is in `references/delegation.md`: read it first. `S` is the directory of this file.

**Grok or Cursor?** Grok Build now signs in with a Cursor account as well as a Grok one, reads `.cursor/` rules, skills and hooks, and its installer also names it `agent`. Users may call it either name. If the user asks for "Cursor" and `cursor-agent` is missing or not signed in while `grok` is (`grok whoami`), use this skill and say so; if they ask for "Grok" and only `cursor-agent` works, use `cursor-subagents`.

| | Grok Build |
|---|---|
| Command | `grok -p --prompt-file <brief> --output-format stream-json --trust` |
| Models | `grok models`; the login (Grok, Cursor or `XAI_API_KEY`) decides which |
| Effort | `EFFORT=none…max` (`--effort`); a model accepts only the levels it advertises |
| Sessions | resume by id (`-r`), fork (`FORK=1`); stored per working directory under `~/.grok/sessions/` |
| Read-only | `PERMISSION_MODE=plan`, or `SANDBOX=read-only` |
| Permissions | a mode plus allow, ask and deny rules in `.grok/config.toml` and `.claude/settings.json` |
| Billing | Grok or Cursor plan (the free plan included) or an xAI API key (per token) |

## Prerequisites

```bash
grok --version   # written against 2.0.15
grok whoami      # "Logged in as …"; `grok models` names the login (cursor.com, grok.com)
jq --version     # 1.6 or later
```

- Install: `curl -fsSL https://x.ai/cli/install.sh | bash` puts `grok` (and `agent`) in `~/.local/bin`. run.sh tries `GROK`, `grok`, `~/.local/bin/grok` and then `~/.grok/bin/agent-host`, never `agent`.
- Auth: `grok login` (browser; the user does it), `grok login --device-auth` on a machine without a browser, or `XAI_API_KEY` in the environment. A stored login wins over the key.

## Models and usage

- `$S/scripts/models.sh` joins `grok models` with the catalog. A Cursor login on the free plan offers only `grok-4.7`.
- `grok usage` prints the plan, the share used and the next reset. Past the limit the run fails: it exits non-zero, or ends without a `result` line (run.sh exits 95).
- `total_cost_usd` appears only when the server reports a complete cost, usually under an API key.

## Permissions

- A headless run cannot ask: whatever would prompt is refused and the sub-agent is told why. `ALLOW_SHELL=1` (default) passes `--always-approve`, so every call not denied runs; deny rules and hooks still hold. `ALLOW_SHELL=0` runs in `PERMISSION_MODE` (default `acceptEdits`): edits go through, the shell only by allow rules (and Grok's built-in read-only commands).
- `PERMISSION_MODE=plan` refuses every edit except the plan file. `SANDBOX=read-only` or `strict` adds an OS sandbox (Linux: writes and, for those two, child network); `workspace` writes only in the workspace and temp dirs.
- Rules come from `~/.grok/config.toml`, the project's `.grok/config.toml` (`[permission] deny = ["Bash(git push:*)", …]`) and also `.claude/settings.json` and `settings.local.json`. They merge; `deny` wins over `ask` and `allow` whatever the file.
- Project rules, `AGENTS.md` and project skills load only in a trusted folder: run.sh passes `--trust`. Delegate only in workspaces you trust.
- `Bash(git push)` is a plain prefix with no word boundary (it also matches `git pushx`); `Bash(cmd:*)` is the same prefix; `Bash(git push *)` is a glob that misses the bare command. A path rule needs `**/` to match at any depth: `Read(.env)` matches only that exact path, `Read(**/.env)` any `.env`. No exception syntax.
- With Bash deny rules, or Read and Edit deny rules, a command Grok cannot split (`$(…)`, backticks, `grep -r` over denied paths) is refused even under always-approve: tell the sub-agent to keep commands simple.
- `SUBAGENTS=0` passes `--no-subagents`: `Agent(...)` rules in settings files are skipped, so this flag is the way to forbid nested sub-agents.

## Launch specifics

```bash
EFFORT=high $S/scripts/run.sh grok-4.7 "$O/brief.md" "$O/task.jsonl"
```

- Besides the common variables: `PERMISSION_MODE`, `ALLOW_SHELL`, `SANDBOX`, `SUBAGENTS`, `FORK=1` and `GROK`. Watchdog default: 120 s.
- The brief goes by `--prompt-file`, so its size and a leading `-` do not matter.
- The sub-agent loads the workspace like an interactive session: `AGENTS.md` (and `CLAUDE.md`), skills from `.grok/`, `.agents/`, `.claude/` and `.cursor/`, hooks and MCP servers.
- A headless run waits up to 10 minutes for background work the sub-agent started before it exits.

## Sessions

| Need | How | Effect |
|---|---|---|
| Send findings back | `run.sh <same model> fix.md task-2.jsonl <session>` | Keeps the conversation and its cache |
| Relay to another model | the same with another model | `-m` switches the model on resume |
| Retry without contaminating | `FORK=1 run.sh … <session>` | New id in `.session`; the original stays intact |
| Archive | `~/.grok/sessions/<encoded cwd>/<session>/`; `grok export <session>` writes Markdown | `grok sessions list` shows the recent ones |

## Known quirks

- `stream-json` has no error event: a failed run ends without a `result` line and the reason is in `<out>.stderr`. report.sh says so.
- A model that thinks silently for 300 s ends the run (`GROK_HEADLESS_RETRY_DEADLINE_SECS` changes it).
- The text of a nested sub-agent (Task) is left out of the stream; only the call that started it shows.
- `-r` also accepts a session title; pass ids, as run.sh does, to avoid an ambiguous match.
- run.sh sets `GROK_DISABLE_AUTOUPDATER=1` and `--no-auto-update`, so a run never updates the CLI midway.
