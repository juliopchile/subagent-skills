#!/usr/bin/env bash
# Models OpenCode offers now (`opencode models`), joined with the catalog. Shows the Zen provider
# by default; pass a regex for others ("." for every provider, "^openai/" for one).
# Usage: models.sh [--rated] [regex]
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
need opencode
DEFAULT_RE='^opencode/'
opencode models 2>/dev/null | grep -E '^[^ /]+/[^ ]+$' | catalog_table "$@"
