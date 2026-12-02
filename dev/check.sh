#!/usr/bin/env bash
# Static checks for development, not a gate: script syntax, shellcheck when installed, catalogs,
# the shared files identical in every skill, templates in sync with rules.tsv, Codex rules that load.
# Usage: dev/check.sh
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT" || exit 1
fail=0
bad() { echo "FAIL $*"; fail=1; }

for f in skills/*/scripts/*.sh templates/templates.sh dev/*.sh; do bash -n "$f" || bad "syntax $f"; done
if command -v shellcheck >/dev/null; then
  shellcheck -x skills/*/scripts/*.sh templates/templates.sh dev/*.sh || bad shellcheck
else
  echo "skip shellcheck (not installed)"
fi

for s in skills/*-subagents/; do
  h=$(basename "$s" -subagents)
  for f in SKILL.md references/delegation.md references/catalog.json scripts/lib.sh; do
    [ -f "$s$f" ] || bad "missing $s$f"
  done
  for f in run.sh report.sh models.sh; do [ -x "${s}scripts/$f" ] || bad "missing or not executable: ${s}scripts/$f"; done
  jq -e --arg h "$h" '
    def day: type == "string" and test("^[0-9]{4}-[0-9]{2}-[0-9]{2}$");
    .harness == $h and (.reviewed | day) and ([.models[].id] | length == (unique | length))
    and all(.models[]; (.id | type == "string") and has("tier")
      and (.tier == null or (.tier as $t | ["S", "A", "B", "C"] | index($t)))
      and (.seen | day) and ((.basis // "usage") | IN("usage", "benchmark", "vendor")))' \
    "${s}references/catalog.json" >/dev/null || bad "catalog ${s}references/catalog.json"
done

# lib.sh and delegation.md are copied into every skill so each one works alone: the copies must match.
for f in scripts/lib.sh references/delegation.md; do
  [ "$(md5sum skills/*/"$f" | cut -d' ' -f1 | sort -u | wc -l)" = 1 ] || bad "the copies of $f differ between skills"
done

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
templates/templates.sh "$tmp" >/dev/null
for l in empty low medium high; do
  diff -r --no-dereference "$tmp/$l" "templates/$l" >/dev/null || bad "templates/$l is out of date: run templates/templates.sh"
done
if command -v codex >/dev/null; then
  for r in templates/*/.codex/rules/*.rules; do
    codex execpolicy check --rules "$r" -- git status >/dev/null 2>&1 || bad "codex cannot load $r"
  done
fi

[ "$fail" = 0 ] && echo "all checks passed"
exit "$fail"
