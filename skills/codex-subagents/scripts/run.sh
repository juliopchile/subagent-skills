#!/usr/bin/env bash
# Run a Codex CLI sub-agent non-interactively (`codex exec --json`, brief on stdin).
# Usage: run.sh <model|-> <prompt.md> <out.jsonl> [thread-id]   (contract in lib.sh)
# Env: EFFORT=low|medium|high|xhigh|max (ultra on some models), SANDBOX=workspace-write|read-only|
#      danger-full-access (default workspace-write), NETWORK=1 (network inside the sandbox),
#      WORKSPACE, WATCHDOG (default 120), CODEX_API_KEY (instead of the ChatGPT login).
# Also writes <out>.last.md, the last message as Codex saves it.
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
run_args "$@"
need codex
WATCHDOG=${WATCHDOG:-120}
# approval_policy=never: nobody can approve in exec, so whatever needs approval fails instead of
# hanging. `resume` accepts neither -s nor -C: the sandbox goes by -c and the directory by cd.
ARGS=(--json --skip-git-repo-check -c "sandbox_mode=\"${SANDBOX:-workspace-write}\""
      -c 'approval_policy="never"' -o "$OUT.last.md")
if [ "$MODEL" != - ]; then ARGS+=(-m "$MODEL"); fi
if [ -n "${EFFORT:-}" ]; then ARGS+=(-c "model_reasoning_effort=\"$EFFORT\""); fi
if [ "${NETWORK:-0}" = 1 ]; then ARGS+=(-c 'sandbox_workspace_write.network_access=true'); fi
if [ -n "$SESSION" ]; then
  run_watched "$PROMPT" codex exec resume "${ARGS[@]}" "$SESSION" -
else
  run_watched "$PROMPT" codex exec "${ARGS[@]}" -
fi
save_session thread_id
if [ "$RC" -eq 0 ] && grep -q '"type": \?"turn.failed"' "$OUT"; then RC=95; fi
finish
