#!/usr/bin/env bash
# Run an Antigravity CLI sub-agent non-interactively (`agy --print`, stream-json events).
# Usage: run.sh <model|-> <prompt.md> <out.jsonl> [conversation-id]   (contract in lib.sh)
# Env: EFFORT=none|low|medium|high|xhigh|max (--effort), MODE=accept-edits|auto|plan (default
#      accept-edits; plan = read-only), ALLOW_SHELL=1|0 (1: --dangerously-skip-permissions, any
#      call not denied; 0: what needs approval is soft-denied), SANDBOX=1 (terminal sandbox),
#      SETTINGS (permission file passed with --settings; default <workspace>/.agents/
#      antigravity-settings.json when it exists), AGY (binary), WORKSPACE, WATCHDOG (default 120).
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
run_args "$@"
WATCHDOG=${WATCHDOG:-120}
BIN=${AGY:-$(command -v agy || echo /usr/bin/agy)}
[ -x "$BIN" ] || die 98 "agy not found (set AGY)"
prompt_arg
MODE=${MODE:-accept-edits}
ARGS=(--output-format stream-json --mode "$MODE")
if [ "${ALLOW_SHELL:-1}" = 1 ] && [ "$MODE" != plan ]; then
  ARGS+=(--dangerously-skip-permissions)   # deny rules still apply in every mode
fi
if [ "$MODEL" != - ]; then ARGS+=(--model "$MODEL"); fi
if [ -n "${EFFORT:-}" ]; then ARGS+=(--effort "$EFFORT"); fi
if [ "${SANDBOX:-0}" = 1 ]; then ARGS+=(--sandbox); fi
# Antigravity keeps project permissions outside the repository: a project file of this repo's
# templates is passed for this run only.
SETTINGS=${SETTINGS-$WS/.agents/antigravity-settings.json}
if [ -n "$SETTINGS" ] && [ -f "$SETTINGS" ]; then ARGS+=(--settings "$(readlink -f "$SETTINGS")"); fi
if [ -n "$SESSION" ]; then ARGS+=(--conversation "$SESSION"); fi
# The brief goes as the value of --print: the "=" form keeps a leading "-" from reading as a flag.
run_watched /dev/null "$BIN" "${ARGS[@]}" "--print=$BRIEF"
save_session conversation_id
if [ "$RC" -eq 0 ] && out_test '(any(.[]; .event == "result") | not) or any(.[]; .event == "result" and (.result | objects | .status) != "SUCCESS")'; then
  RC=95
fi
finish
