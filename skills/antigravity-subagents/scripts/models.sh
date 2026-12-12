#!/usr/bin/env bash
# Model families the Antigravity account offers now (`agy models`), joined with the catalog. Ids
# carry the effort (gemini-4-hydrogen-high); they are folded into families: add the suffix you need,
# or pass the family with EFFORT. Usage: models.sh [--rated] [regex]
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
BIN=${AGY:-$(command -v agy || echo /usr/bin/agy)}
[ -x "$BIN" ] || die 98 "agy not found (set AGY)"
# Lines are "<id><TAB><label>", after a "Fetching available models..." notice.
"$BIN" models 2>/dev/null | awk -F'\t' 'NF >= 2 {print $1}' \
  | sed -E 's/-(none|minimal|low|medium|high|xhigh|max)$//' | sort -u \
  | catalog_table "$@"
