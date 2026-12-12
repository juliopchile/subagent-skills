#!/usr/bin/env bash
# Models OpenCode offers now (`opencode models`), joined with the catalog. Shows the free models of
# Zen and of OpenRouter by default; pass a regex for others ("." for every provider, "^openai/" for
# one). With curl, OpenRouter's own list of free models is added (OpenRouter=0 skips it): OpenCode
# lists only some of them, and the rest must be declared in opencode.json before use.
# Usage: models.sh [--rated] [regex]
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
need opencode
DEFAULT_RE='^opencode/|^openrouter/(.*:free|openrouter/free)$'
known=$(opencode models 2>/dev/null | grep -E '^[^ /]+/[^ ]+$')
free=
if [ "${OPENROUTER:-1}" = 1 ] && command -v curl >/dev/null; then
  free=$(curl -fsS --max-time 20 https://openrouter.ai/api/v1/models 2>/dev/null | jq -r '
    .data[]? | select((.pricing.prompt | tonumber? // 1) == 0 and (.pricing.completion | tonumber? // 1) == 0)
    | select((.supported_parameters // []) | index("tools")) | "openrouter/" + .id' 2>/dev/null)
fi
printf '%s\n%s\n' "$known" "$free" | grep -v '^$' | sort -u | catalog_table "$@"
if [ -n "$free" ]; then
  undeclared=$(comm -23 <(sort -u <<< "$free") <(sort -u <<< "$known") | tr '\n' ' ')
  if [ -n "$undeclared" ]; then
    echo "free on OpenRouter but not in \`opencode models\` (declare them in opencode.json first): $undeclared"
  fi
fi
