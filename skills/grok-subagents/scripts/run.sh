#!/usr/bin/env bash
# Run a Grok Build sub-agent non-interactively (`grok -p`, stream-json events, brief from a file).
# Usage: run.sh <model|-> <prompt.md> <out.jsonl> [session-id]   (contract in lib.sh)
# Env: EFFORT=none|minimal|low|medium|high|xhigh|max (what the model offers), PERMISSION_MODE
#      (plan = read-only; otherwise the mode used when ALLOW_SHELL=0, default acceptEdits),
#      ALLOW_SHELL=1|0 (1: --always-approve, any call not denied; 0: shell only by allow rules),
#      SANDBOX=workspace|read-only|strict (OS sandbox profile), SUBAGENTS=0 (no nested sub-agents),
#      FORK=1 (with a session id: branch it under a new id), GROK (binary), WORKSPACE,
#      WATCHDOG (default 120), XAI_API_KEY (instead of the login).
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
run_args "$@"
WATCHDOG=${WATCHDOG:-120}
# Not `agent`: Grok Build installs that name too, but resolve grok first, then the managed install.
BIN=${GROK:-$(command -v grok || command -v "$HOME/.local/bin/grok" ||
  echo "${GROK_HOME:-$HOME/.grok}/bin/agent-host")}
[ -x "$BIN" ] || die 98 "grok not found (set GROK)"
export GROK_DISABLE_AUTOUPDATER=1
MODE=${PERMISSION_MODE:-acceptEdits}
# --trust: project permission rules (.grok/config.toml, .claude/settings.json), AGENTS.md and
# skills load only in a trusted folder; without it a headless run skips the project's deny rules.
ARGS=(-p --prompt-file "$(readlink -f "$PROMPT")" --output-format stream-json --cwd "$WS" --trust --no-auto-update)
if [ "$MODE" = plan ]; then
  ARGS+=(--permission-mode plan)
elif [ "${ALLOW_SHELL:-1}" = 1 ]; then
  ARGS+=(--always-approve)   # a headless run cannot ask: without it, what would prompt is refused
else
  ARGS+=(--permission-mode "$MODE")
fi
if [ "$MODEL" != - ]; then ARGS+=(-m "$MODEL"); fi
if [ -n "${EFFORT:-}" ]; then ARGS+=(--effort "$EFFORT"); fi
if [ -n "${SANDBOX:-}" ]; then ARGS+=(--sandbox "$SANDBOX"); fi
if [ "${SUBAGENTS:-1}" = 0 ]; then ARGS+=(--no-subagents); fi
if [ -n "$SESSION" ]; then
  ARGS+=(--resume "$SESSION")
  if [ "${FORK:-0}" = 1 ]; then ARGS+=(--fork-session); fi
fi
run_watched /dev/null "$BIN" "${ARGS[@]}"
save_session session_id
# stream-json ends with a result line only when the turn finished; a failed run writes none.
if [ "$RC" -eq 0 ] && out_test '(any(.[]; .type == "result") | not) or any(.[]; .type == "result" and .is_error == true)'; then
  RC=95
fi
finish
