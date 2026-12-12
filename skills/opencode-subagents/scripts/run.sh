#!/usr/bin/env bash
# Run an OpenCode sub-agent non-interactively (`opencode run --format json`).
# Usage: run.sh <provider/model|-> <prompt.md> <out.jsonl> [session-id]   (contract in lib.sh)
# The brief goes on stdin. A session id that does not exist creates a new session under that id.
# Env: EFFORT (a variant of the model: <model>#<EFFORT>), AGENT, TITLE (default: the prompt's file
#      name), FORK=1 (with a session id: branch it under a new id), WORKSPACE, WATCHDOG (default 60:
#      Zen sometimes hangs before creating the session; 300 for models that think long first).
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
run_args "$@"
need opencode
WATCHDOG=${WATCHDOG:-60}
# --auto approves every request not explicitly denied: only the deny rules of opencode.json protect.
ARGS=(run --standalone --auto --format json)
if [ "$MODEL" != - ]; then
  if [ -n "${EFFORT:-}" ]; then ARGS+=(-m "$MODEL#$EFFORT"); else ARGS+=(-m "$MODEL"); fi
elif [ -n "${EFFORT:-}" ]; then
  echo "EFFORT ignored: it needs an explicit model" >&2
fi
if [ -n "${AGENT:-}" ]; then ARGS+=(--agent "$AGENT"); fi
if [ -n "$SESSION" ]; then
  ARGS+=(--session "$SESSION")
  if [ "${FORK:-0}" = 1 ]; then ARGS+=(--fork); fi
else
  ARGS+=(--title "${TITLE:-$(basename "$PROMPT" .md)}")
fi
# No message argument: `opencode run` reads the message from stdin when stdin is not a terminal.
run_watched "$PROMPT" opencode "${ARGS[@]}"
save_session sessionID
# A turn that fails (quota, HTTP 429, provider error) can still exit 0; it leaves an error event.
if [ "$RC" -eq 0 ] && turn_failed '.type == "error"'; then RC=95; fi
finish
