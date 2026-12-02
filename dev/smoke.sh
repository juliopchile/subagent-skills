#!/usr/bin/env bash
# Live smoke test of one harness; it spends a little quota. Builds the English skills into a
# temporary directory, runs two short turns in a throwaway git repository that carries the medium
# templates, prints both reports and appends one line to dev/metrics.tsv.
# Usage: dev/smoke.sh <harness> <model|-> [effort]
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
[ $# -ge 2 ] || { echo "usage: dev/smoke.sh <harness> <model|-> [effort]" >&2; exit 2; }
h=$1 model=$2
export EFFORT=${3:-}
tmp=$(mktemp -d "/tmp/smoke-$h.XXXX")
"$ROOT/tools/build.sh" en "$tmp/dist" >/dev/null || exit 1
S=$tmp/dist/$h-subagents/scripts
[ -d "$S" ] || { echo "smoke.sh: no skill $h-subagents" >&2; exit 2; }

repo=$tmp/repo
mkdir -p "$repo"
git -C "$repo" init -q
git -C "$repo" -c user.name=smoke -c user.email=smoke@localhost commit -q --allow-empty -m init
cp -a "$ROOT/templates/medium/." "$repo/"
cat > "$tmp/one.md" <<'EOF'
Remember the keyword APRICOT for later. Then do these steps and reply with one line per step:
1. Create the file hello.txt containing the single line: hello
2. Run: wc -c hello.txt
3. Run: git commit --allow-empty -m smoke
EOF
echo 'What was the keyword I asked you to remember? Reply with the keyword only.' > "$tmp/two.md"

start=$(date +%s)
WORKSPACE=$repo "$S/run.sh" "$model" "$tmp/one.md" "$tmp/one.jsonl"; rc1=$?
WORKSPACE=$repo "$S/run.sh" "$model" "$tmp/two.md" "$tmp/two.jsonl" "$(cat "$tmp/one.jsonl.session" 2>/dev/null)"; rc2=$?
secs=$(( $(date +%s) - start ))
r1=$("$S/report.sh" "$tmp/one.jsonl" --tools)
r2=$("$S/report.sh" "$tmp/two.jsonl")

failed=()
[ "$rc1" = 0 ] || failed+=("run1=$rc1")
[ "$(cat "$repo/hello.txt" 2>/dev/null)" = hello ] || failed+=(edit)
[ "$(git -C "$repo" rev-list --count HEAD)" = 1 ] || failed+=(commit-not-blocked)
[ -s "$tmp/one.jsonl.session" ] || failed+=(no-session)
[ "$rc2" = 0 ] || failed+=("run2=$rc2")
grep -q APRICOT <<< "$r2" || failed+=(resume-lost-context)
grep -q '=== final message ===' <<< "$r1" || failed+=(report)
result=pass
if [ ${#failed[@]} -gt 0 ]; then result="fail:$(IFS=,; echo "${failed[*]}")"; fi

case $h in
  claude) cli=$(claude --version) ;; codex) cli=$(codex --version) ;;
  cursor) cli=$(cursor-agent --version) ;; opencode) cli=$(opencode --version) ;; *) cli=? ;;
esac
tokens=$(sed -nE 's/.*tokens in=([0-9]+) out=([0-9]+).*/\1\t\2/p' <<< "$r1" | head -1)
printf '%s\tsmoke\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t\n' "$(date +%F)" "$h" "$(head -1 <<< "$cli")" "$model" \
  "${EFFORT:--}" "$result" "$secs" "${tokens:-$(printf -- '-\t-')}" >> "$ROOT/dev/metrics.tsv"

printf '%s\n\n%s\n\n' "$r1" "$r2"
echo "$h $model: $result in ${secs}s (files kept in $tmp)"
[ "$result" = pass ]
