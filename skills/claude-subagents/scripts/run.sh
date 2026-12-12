#!/usr/bin/env bash
# Run a Claude Code sub-agent non-interactively (`claude -p`, stream-json events, brief on stdin).
# Usage: run.sh <model|-> <prompt.md> <out.jsonl> [session-id]   (contract in lib.sh)
# Env: EFFORT=low|medium|high|xhigh|max, PERMISSION_MODE (default acceptEdits; plan = read-only),
#      ALLOW_SHELL=1|0 (1: any shell command not denied; 0: only the allow rules), FORK=1 (with a
#      session id: branch it under a new id), WORKSPACE, WATCHDOG (default 120).
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
run_args "$@"
need claude
WATCHDOG=${WATCHDOG:-120}
MODE=${PERMISSION_MODE:-acceptEdits}
# Print mode cannot ask anyone: whatever would prompt is denied, and the sub-agent sees it.
ARGS=(-p --output-format stream-json --verbose --permission-mode "$MODE" --permission-prompts none)
if [ "${ALLOW_SHELL:-1}" = 1 ] && [ "$MODE" != plan ]; then ARGS+=(--allowedTools Bash); fi
if [ "$MODEL" != - ]; then ARGS+=(--model "$MODEL"); fi
if [ -n "${EFFORT:-}" ]; then ARGS+=(--effort "$EFFORT"); fi
if [ -n "$SESSION" ]; then
  ARGS+=(--resume "$SESSION")
  if [ "${FORK:-0}" = 1 ]; then ARGS+=(--fork-session); fi
fi
run_watched "$PROMPT" claude "${ARGS[@]}"
save_session session_id
# Only the result event says whether the turn failed: a tool_result also carries is_error.
if [ "$RC" -eq 0 ] && turn_failed '.type == "result" and .is_error == true'; then RC=95; fi
finish
