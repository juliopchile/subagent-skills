#!/usr/bin/env bash
# Assemble the distribution of one language: every skill of skills-<lang>/ with the shared text,
# its scripts and its catalog, plus the branch README. The result is what dist-<lang> holds.
# Usage: tools/build.sh <lang> <out-dir>
# <out-dir> must be empty, new, or a git worktree (it has .git): its content is replaced.
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
[ $# -eq 2 ] || { echo "usage: tools/build.sh <lang> <out-dir>" >&2; exit 2; }
lang=$1 out=$2 src=$ROOT/skills-$1
[ -d "$src" ] || { echo "build.sh: no $src" >&2; exit 1; }
mkdir -p "$out"
out=$(cd "$out" && pwd)
case $out in "$ROOT" | "$ROOT"/*) echo "build.sh: $out is inside the source repository" >&2; exit 1 ;; esac
if [ ! -e "$out/.git" ] && [ -n "$(ls -A "$out")" ]; then
  echo "build.sh: $out is neither empty nor a git worktree" >&2; exit 1
fi
find "$out" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +

cp "$src/README.md" "$out/"
for skill in "$src"/*-subagents/; do
  name=$(basename "$skill") harness=${name%-subagents} dst=$out/$name
  [ -d "$ROOT/scripts/$harness" ] || { echo "build.sh: no scripts/$harness for $name" >&2; exit 1; }
  mkdir -p "$dst/references" "$dst/scripts"
  cp -R "$skill." "$dst/"
  cp "$src"/_shared/* "$dst/references/"
  cp "$ROOT/catalog/$harness.json" "$dst/references/catalog.json"
  cp "$ROOT/scripts/common/"* "$ROOT/scripts/$harness/"* "$dst/scripts/"
  chmod +x "$dst/scripts/"*.sh
done
echo "built $lang from $(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo 'an uncommitted tree') into $out"
