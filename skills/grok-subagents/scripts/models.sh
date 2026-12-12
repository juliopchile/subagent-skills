#!/usr/bin/env bash
# Models the Grok Build login offers now (`grok models`), joined with the catalog. A Cursor login on
# the free plan offers only the default model.
# Usage: models.sh [--rated] [regex]
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
BIN=${GROK:-$(command -v grok || command -v "$HOME/.local/bin/grok" ||
  echo "${GROK_HOME:-$HOME/.grok}/bin/agent-host")}
[ -x "$BIN" ] || die 98 "grok not found (set GROK)"
# The list is indented under "Available models:", the default marked "* <id> (default)".
GROK_DISABLE_AUTOUPDATER=1 "$BIN" models 2>/dev/null \
  | sed -nE '/^Available models:/,$ s/^[[:space:]]+\*?[[:space:]]*([A-Za-z0-9._:\/-]+).*/\1/p' \
  | catalog_table "$@"
