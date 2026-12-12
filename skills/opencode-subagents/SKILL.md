---
name: opencode-subagents
description: Delegate a task to an OpenCode sub-agent (`opencode run`) from any orchestrator (Claude Code, Codex, Cursor, Grok, Antigravity, another OpenCode or a terminal), then read, resume, fork or verify it. Use when work should go to OpenCode Zen models (free ones such as DeepSeek, MiMo or Nemotron, or paid ones), to OpenRouter models (its free `:free` ones included) or to any other provider configured in OpenCode, or to inspect or continue an OpenCode session started that way.
---

# OpenCode sub-agents

How to drive OpenCode non-interactively from another agent. The protocol shared by every harness (choosing a model, writing the brief, launching, verifying, relaying) is in `references/delegation.md`: read it first. `S` is the directory of this file.

| | OpenCode |
|---|---|
| Command | `opencode run --standalone --auto --format json` |
| Models | `opencode models`: every provider you are logged into; Zen ids start with `opencode/` (free ones end in `-free`), OpenRouter ids with `openrouter/` (free ones end in `:free`) |
| Effort | `EFFORT=<variant>`, sent as `-m <model>#<variant>`; the variant must exist for that model |
| Sessions | resume by id, fork (`FORK=1`), export and import as JSON |
| Read-only | no flag: `AGENT=plan` denies the edit tools, but the shell can still write |
| Permissions | ordered rules in `opencode.json` (`permissions`; the last match wins) |
| Billing | Zen free models (rate-limited; their providers train on your data), Zen paid, OpenRouter (free models rate-limited, paid ones per token) or your own provider keys |

## Prerequisites

```bash
opencode --version   # written against 2.5.1
opencode models      # run it inside the workspace
jq --version         # 1.6 or later
```

## Models and usage

- `$S/scripts/models.sh` joins `opencode models` with the catalog. By default it shows Zen and the free models of OpenRouter; `models.sh .` shows every provider and `models.sh '^openai/'` just one.
- Free Zen models come and go without notice, and their providers train on prompts and outputs: keep secrets out of the brief.
- Free quota is per model or per account: `provider.free-limit`, or HTTP 429 with `retryAfterMs` (about 5 h).
- `opencode stats --models --cost` shows usage per model (`--json` for scripts).
- A variant the provider does not define must be declared in `opencode.json`. 2.5 moved provider settings from `provider` (still read, deprecated) to `providers`, where `variants` is a list:

  ```json
  {"providers": {"opencode": {"models": {"deepseek-v4.1-flash-free": {"variants": [{"id": "high", "settings": {"reasoningEffort": "high"}}]}}}}}
  ```

## OpenRouter

OpenRouter is a gateway, not a harness: it runs no agent, so it has no skill of its own. OpenCode is the harness, and OpenRouter one of its providers; models go as `openrouter/<vendor>/<model>`.

- Connect it once with `opencode auth login` (choose OpenRouter, paste the key); `opencode auth list` shows it.
- Free models end in `:free`. Limits per account: 20 requests a minute, and 50 a day, or 1000 a day after buying 10 credits or more (all time). Past them OpenRouter answers HTTP 429 `rate_limit_exceeded`; a negative balance answers 402 even for free models.
- `openrouter/openrouter/free` is a router: it picks a random free model that supports what the request needs (tools, images). The model changes from call to call, so a resumed session may continue on another model: use a named `:free` model for delegations.
- `~vendor/family-latest` ids follow the newest model of the family (`~recursive/flint-latest:free`); a session started on one may resume on a newer model.
- OpenCode lists only the OpenRouter models its registry knows. With `curl`, models.sh also asks OpenRouter for its free models and names those OpenCode does not list (`OPENROUTER=0` skips the query); declare one before using it:

  ```json
  {"providers": {"openrouter": {"models": {"google/gemma-4-31b-it:free": {"name": "Gemma 4 31B (free)", "limit": {"context": 262144}, "capabilities": {"tools": true}}}}}}
  ```

- OpenRouter itself keeps no prompts unless you opt in; what each free provider logs or trains on is its own policy: keep secrets out of the brief, as with Zen.

## Permissions

- Non-interactive runs need `--auto` (run.sh passes it). It approves every request not explicitly denied, including `ask` rules and the default `ask` for reading `.env` files: only `deny` protects.
- `opencode.json` in the V2 format: `"permissions": [{"action": "shell", "resource": "git push *", "effect": "deny"}, …]`, applied in order, the last match winning. Actions include `shell`, `read`, `edit`, `webfetch`, `websearch`, `subagent`, `skill` and `external_directory`. `*` matches anything, `/` included; a shell pattern ending in ` *` also matches the bare command. V1 used `permission`, `bash` and `task` instead; 2.5 still reads `permission` but marks it deprecated.
- Paths outside the project are allowed by default: deny `external_directory` and allow back what the task needs (`/tmp/*`, for example).

## Launch specifics

```bash
EFFORT=high $S/scripts/run.sh opencode/deepseek-v4.1-flash-free "$O/brief.md" "$O/task.jsonl"
```

- Besides the common variables: `AGENT`, `TITLE` (default: the brief's file name) and `FORK=1`. Watchdog default: 60 s, because Zen sometimes hangs before creating the session; use `WATCHDOG=300` for models that think long before their first event.
- The brief goes on stdin: `opencode run` reads the message from stdin when it gets no message argument, so the brief's size and a leading `-` do not matter.
- A turn that fails with exit 0 (quota, HTTP 429, a provider error) leaves an `error` event: run.sh exits 95 and report.sh prints the message.
- `--standalone` gives each run a private server, independent of the background service.

## Sessions

| Need | How | Effect |
|---|---|---|
| Send findings back | `run.sh <same model> fix.md task-2.jsonl <session>` | Keeps the conversation; with the same model the prefix stays cached. A mistyped id starts a new session under that id instead of failing |
| Relay to another model | the same with another model | Re-sends the history uncached: the target needs a large enough window |
| Retry without contaminating | `FORK=1 run.sh … <session>` | New id in `.session`; the original stays intact |
| Archive or move | `opencode session export <id> > s.json`, `opencode session import s.json` | The whole session as JSON |

## Known quirks

- Hang before the session exists: the log (`~/.local/share/opencode/log/`) shows `init` and never `created id=`. It is intermittent and hits any model; the watchdog retries.
- If run.sh fails mid-task (a provider 400, for example), check whether the session finished anyway before relaunching: `opencode session export <id>` shows its last message.
- Every turn re-sends about 8K tokens of OpenCode's system prompt, cached within a session; switching models mid-session loses the cache.
- `AI_APICallError: Insufficient balance` in the log comes from the agent that titles sessions: harmless.
- MiniMax models end their turn when they announce a step ("now I will…"): send short blocks, one per message on the same session, and ask for no text between tool calls.
- Beam models skip tests and pad code on large tasks; as a relay they finish a started task well.
