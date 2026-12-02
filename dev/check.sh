#!/usr/bin/env bash
# Static checks for development, not a gate: script syntax, shellcheck when installed, catalogs,
# parity between languages, templates in sync with rules.tsv and Codex rules that load.
# Usage: dev/check.sh
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT" || exit 1
fail=0
bad() { echo "FAIL $*"; fail=1; }

for f in scripts/*/*.sh tools/*.sh dev/*.sh; do bash -n "$f" || bad "syntax $f"; done
if command -v shellcheck >/dev/null; then
  shellcheck -x scripts/*/*.sh tools/*.sh dev/*.sh || bad shellcheck
else
  echo "skip shellcheck (not installed)"
fi

for c in catalog/*.json; do
  jq -e --arg h "$(basename "$c" .json)" '
    def day: type == "string" and test("^[0-9]{4}-[0-9]{2}-[0-9]{2}$");
    .harness == $h and (.reviewed | day) and ([.models[].id] | length == (unique | length))
    and all(.models[]; (.id | type == "string") and has("tier")
      and (.tier == null or (.tier as $t | ["S", "A", "B", "C"] | index($t)))
      and (.seen | day) and ((.basis // "usage") | IN("usage", "benchmark", "vendor")))' "$c" >/dev/null \
    || bad "catalog $c"
done

for d in scripts/*/; do
  h=$(basename "$d"); [ "$h" = common ] && continue
  for f in run.sh report.sh models.sh; do [ -x "$d$f" ] || bad "missing or not executable: $d$f"; done
  [ -f "catalog/$h.json" ] || bad "missing catalog/$h.json"
  for l in skills-*/; do [ -f "$l$h-subagents/SKILL.md" ] || bad "missing $l$h-subagents/SKILL.md"; done
done
ref=$(cd skills-en && find . -type f | sort)
for l in skills-*/; do
  [ "$(cd "$l" && find . -type f | sort)" = "$ref" ] || bad "the files of $l differ from skills-en/"
done

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
tools/templates.sh "$tmp" >/dev/null
for l in empty low medium high; do
  diff -r --no-dereference "$tmp/$l" "templates/$l" >/dev/null || bad "templates/$l is out of date: run tools/templates.sh"
done
if command -v codex >/dev/null; then
  for r in templates/*/.codex/rules/*.rules; do
    codex execpolicy check --rules "$r" -- git status >/dev/null 2>&1 || bad "codex cannot load $r"
  done
fi

[ "$fail" = 0 ] && echo "all checks passed"
exit "$fail"
