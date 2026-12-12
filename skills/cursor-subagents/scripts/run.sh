#!/usr/bin/env bash
# Run a Cursor CLI sub-agent non-interactively (`cursor-agent -p`, stream-json events).
# Usage: run.sh <model|-> <prompt.md> <out.jsonl> [chat-id]   (contract in lib.sh)
# Without a chat id it creates the chat first and saves its id before launching, so a hang never
# loses it; retries resume the same chat.
# Env: MODE=plan|ask (read-only), ALLOW_SHELL=1|0 (1: --force, any shell command not denied;
#      0: only permissions.allow), CURSOR_AGENT (binary), WORKSPACE, WATCHDOG (default 120),
#      CURSOR_API_KEY (instead of the login). EFFORT does not apply: it is part of the model id.
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
run_args "$@"
WATCHDOG=${WATCHDOG:-120}
# Not `agent`: that name now belongs to Grok Build (grok-subagents skill).
BIN=${CURSOR_AGENT:-$(command -v cursor-agent ||
  echo "$HOME/.config/Cursor/User/globalStorage/anysphere.cursor-agent-worker/agent-cli/.local/bin/cursor-agent")}
[ -x "$BIN" ] || die 98 "cursor-agent not found (set CURSOR_AGENT; for Grok Build use grok-subagents)"
if [ -n "${EFFORT:-}" ]; then echo "EFFORT ignored: choose the effort in the model id" >&2; fi
prompt_arg
if [ -z "$SESSION" ]; then
  SESSION=$(cd "$WS" && "$BIN" create-chat 2>/dev/null | tail -1)
  case $SESSION in
    ????????-????-????-????-????????????) ;;
    *) die 96 "create-chat returned no id: '$SESSION' (auth? try: $BIN models)" ;;
  esac
fi
echo "$SESSION" > "$OUT.session"
ARGS=(-p --output-format stream-json --trust --workspace "$WS" --resume "$SESSION")
if [ "$MODEL" != - ]; then ARGS+=(--model "$MODEL"); fi
if [ -n "${MODE:-}" ]; then
  ARGS+=(--mode "$MODE")
elif [ "${ALLOW_SHELL:-1}" = 1 ]; then
  ARGS+=(--force)   # without it every shell command is rejected in -p; deny rules still win
fi
run_watched /dev/null "$BIN" "${ARGS[@]}" -- "$BRIEF"
if [ "$RC" -eq 0 ] && turn_failed '.type == "result" and .is_error == true'; then RC=95; fi
finish
