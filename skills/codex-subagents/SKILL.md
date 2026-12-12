---
name: codex-subagents
description: Delegate a task to an OpenAI Codex CLI sub-agent (`codex exec`) from any orchestrator (Claude Code, Cursor, Grok, OpenCode, Antigravity, another Codex or a terminal), then read, resume or verify it. Use when work should go to OpenAI GPT models through Codex, with a ChatGPT plan or an API key, or to inspect or continue a Codex thread started that way.
---

# Codex sub-agents

How to drive Codex CLI in exec mode from another agent. The protocol shared by every harness (choosing a model, writing the brief, launching, verifying, relaying) is in `references/delegation.md`: read it first. `S` is the directory of this file.

| | Codex CLI |
|---|---|
| Command | `codex exec --json`, brief on stdin |
| Models | `codex debug models`; the login (ChatGPT or API key) decides which |
| Effort | `EFFORT=low…max` (`ultra` on some models), sent as `model_reasoning_effort` |
| Sessions | `codex exec resume <thread>`; no fork outside the interactive UI |
| Read-only | `SANDBOX=read-only` |
| Permissions | a sandbox plus command rules in `.codex/rules/*.rules`; nothing by file path |
| Billing | ChatGPT plan quota (the free plan included) or API key (per token) |

## Prerequisites

```bash
codex --version        # written against 0.172.0
codex login status     # "Logged in using ChatGPT" or an API key
jq --version           # 1.6 or later
```

- Auth: `codex login` (ChatGPT in a browser: the user does it), `codex login --with-api-key` (reads the key on stdin) or `CODEX_API_KEY` in the environment for exec.

## Models and usage

- `$S/scripts/models.sh` joins `codex debug models` with the catalog. The model `-` uses `model` and `model_reasoning_effort` from `~/.codex/config.toml`.
- The ChatGPT quota runs out per window; past it a turn fails with `turn.failed` "You've hit your usage limit … try again at <date>" (run.sh exits 95). The interactive `/status` shows the limits. An API key has no quota and pays per token; the catalog notes give API prices.
- With a ChatGPT login, prompts may be used for training depending on the account's settings; with an API key they are not.

## Permissions

Two layers, and neither works by file path:

1. **Sandbox** (`SANDBOX`, default `workspace-write`): writes only under the workspace and `/tmp`, no network (`NETWORK=1` turns it on) and `.git` read-only, so the sub-agent cannot commit. `read-only` for reviews; `danger-full-access` removes it.
2. **Command rules** in `.codex/rules/*.rules` and `~/.codex/rules/`: `prefix_rule(pattern=["git", "push"], decision="forbidden")`. The strictest match wins (`forbidden` over `prompt` over `allow`). run.sh sets `approval_policy="never"`, so what needs approval fails instead of hanging.

- An `allow` rule runs its command **outside** the sandbox: never allow-list broadly.
- Commands with redirections, substitutions, variables or globs are not split and match as one `bash -lc "<script>"`, so prefix rules miss them; the sandbox is the barrier that holds.
- Protecting files by path (`.env`, lockfiles) is up to the brief and to `git status --short` when you verify.
- `codex execpolicy check --rules <file> -- git push origin main` prints the decision for a command; `match = [...]` and `not_match = [...]` inside a rule are examples checked when the file loads.

## Launch specifics

```bash
EFFORT=high $S/scripts/run.sh gpt-5.6-terra "$O/brief.md" "$O/task.jsonl"
```

- Besides the common variables: `SANDBOX` and `NETWORK=1`. Watchdog default: 120 s. It also writes `<out>.last.md`, the last message as Codex saves it.
- Codex reads the workspace's `AGENTS.md` by itself; the brief still carries the task's rules.
- Under the sandbox, files a check writes must go inside the workspace or `/tmp`.

## Sessions

| Need | How | Effect |
|---|---|---|
| Send findings back | `run.sh <same model> fix.md task-2.jsonl <thread>` | `codex exec resume`: keeps the conversation; the prefix stays cached |
| Relay to another model | the same with another model | `resume` accepts `-m` and inherits everything read |
| Retry without contaminating | a new thread with a brief that carries the state | `codex fork` is interactive only |
| Archive | `~/.codex/sessions/YYYY/MM/DD/rollout-*-<thread>.jsonl`; `codex archive <thread>` | `--ephemeral` would lose resume; run.sh never uses it |

## Known quirks

- `codex exec` refuses to run outside a git repository without `--skip-git-repo-check`; run.sh passes it.
- `resume` accepts neither `-s` nor `-C`: run.sh sets the sandbox with `-c sandbox_mode=…` and the directory with `cd`, so a resumed turn keeps the task's sandbox.
- `~/.codex/rules/default.rules` collects the `allow` rules approved in interactive sessions (even `git commit`); they are global and every sub-agent inherits them. Review it before trusting project rules.
- A malformed rules file does not fail at start: after editing one, try a forbidden command.
- `resume`, `fork` and `login` without arguments open interactive pickers; keep the ids (run.sh saves them in `.session`).
