#!/usr/bin/env bash
# Model families the Cursor account offers now, joined with the catalog. Ids carry the effort and
# a -fast variant (grok-4.7-high-fast); they are folded into families: add the suffix you need.
# Usage: models.sh [--rated] [regex]
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
BIN=${CURSOR_AGENT:-$(command -v cursor-agent ||
  echo "$HOME/.config/Cursor/User/globalStorage/anysphere.cursor-agent-worker/agent-cli/.local/bin/cursor-agent")}
[ -x "$BIN" ] || die 98 "cursor-agent not found (set CURSOR_AGENT; for Grok Build use grok-subagents)"
"$BIN" models 2>/dev/null | awk '/ - /{print $1}' \
  | sed -E 's/-(low|medium|high|xhigh|max|none|minimal)(-fast)?$//; s/-fast$//' | sort -u \
  | catalog_table "$@"
