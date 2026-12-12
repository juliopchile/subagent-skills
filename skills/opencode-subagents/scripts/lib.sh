# shellcheck shell=bash
# Code shared by run.sh, report.sh and models.sh of every *-subagents skill (sourced, never run).
#
# run.sh has the same contract in every harness:
#   run.sh <model|-> <prompt.md> <out.jsonl> [session-id]
#   "-" uses the harness's default model; a session id resumes that session.
#   Env: EFFORT, WORKSPACE (default: git root of the current directory), WATCHDOG (seconds).
#   Writes <out> (events), <out>.stderr, <out>.session and <out>.pid (run.sh itself: kill it to stop).
#   Exit: the CLI's own code, or 2 usage, 95 turn failed with exit 0, 96 no session,
#   97 no output after 3 attempts, 98 CLI not found.

HERE=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")

die() { local code=$1; shift; echo "${0##*/}: $*" >&2; exit "$code"; }
need() { command -v "$1" >/dev/null 2>&1 || die 98 "$1 not found in PATH"; }

# run_args "$@": validates run.sh's arguments and sets MODEL, PROMPT, OUT, SESSION and WS.
# shellcheck disable=SC2034  # the variables are read by the run.sh that sources this file
run_args() {
  [ $# -ge 3 ] || die 2 "usage: ${0##*/} <model|-> <prompt.md> <out.jsonl> [session-id]"
  MODEL=$1 PROMPT=$2 OUT=$3 SESSION=${4:-}
  [ -r "$PROMPT" ] || die 2 "cannot read $PROMPT"
  [ -d "$(dirname "$OUT")" ] || die 2 "no directory for $OUT"
  WS=${WORKSPACE:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}
  echo $$ > "$OUT.pid"
}

kill_tree() { local c; for c in $(pgrep -P "$1"); do kill_tree "$c"; done; kill "$1" 2>/dev/null; }

# run_watched <stdin-file> <cmd...>: runs the CLI in $WS, stdout to $OUT and stderr to $OUT.stderr.
# If $OUT stays empty for WATCHDOG seconds, kills it and retries (3 attempts).
# Sets RC to the CLI's exit code, or to 97 if every attempt stayed silent.
run_watched() {
  local input=$1 attempt pid=; shift
  trap '[ -n "$pid" ] && kill_tree "$pid"; exit 143' INT TERM HUP
  for attempt in 1 2 3; do
    : > "$OUT"; : > "$OUT.stderr"
    ( cd "$WS" && exec "$@" ) < "$input" > "$OUT" 2> "$OUT.stderr" &
    pid=$!
    for _ in $(seq "$WATCHDOG"); do
      sleep 1
      if [ -s "$OUT" ] || ! kill -0 "$pid" 2>/dev/null; then break; fi
    done
    if [ -s "$OUT" ] || ! kill -0 "$pid" 2>/dev/null; then
      wait "$pid"; RC=$?
      trap - INT TERM HUP; return 0
    fi
    echo "attempt $attempt: no output in ${WATCHDOG}s, retrying" >&2
    kill_tree "$pid"; wait "$pid" 2>/dev/null
  done
  trap - INT TERM HUP; RC=97
}

# prompt_arg: sets BRIEF to the brief, for a CLI that takes it only as a command-line argument.
# Linux caps one argument at 128 KiB; pass "$BRIEF" after "--" so a leading "-" is not a flag.
prompt_arg() {
  [ "$(wc -c < "$PROMPT")" -lt 131072 ] || die 2 "$PROMPT is 128 KiB or more: too long for one argument"
  BRIEF=$(cat "$PROMPT")
}

# out_test <jq program>: true when the program, given the events of $OUT as an array, yields true.
# turn_failed <jq filter>: true when some event matches the filter (a failed turn with exit 0).
out_test() { jq -Rne "[inputs | split(\"\\r\")[] | fromjson? | objects] | $1" < "$OUT" >/dev/null 2>&1; }
turn_failed() { out_test "any(.[]; $1)"; }

# save_session <key>: the first "<key>":"<id>" in $OUT is written to $OUT.session.
save_session() {
  local id
  id=$(grep -oE "\"$1\": ?\"[^\"]+\"" "$OUT" | head -1 | sed -E 's/.*"([^"]+)"$/\1/')
  if [ -n "$id" ]; then echo "$id" > "$OUT.session"; fi
}

finish() {
  if [ "$RC" -eq 97 ]; then echo "${0##*/}: no output after 3 attempts" >&2; fi
  echo "exit=$RC session=$(cat "$OUT.session" 2>/dev/null)" >&2
  exit "$RC"
}

# report_args "$@": report.sh <out.jsonl> [--tools] [--texts] [--raw]
report_args() {
  { [ $# -ge 1 ] && [ -f "$1" ] && [ -r "$1" ]; } || die 2 "usage: ${0##*/} <out.jsonl> [--tools] [--texts] [--raw]"
  FILE=$1; shift
  TOOLS=false TEXTS=false RAW=false
  local a
  for a; do
    case $a in
      --tools) TOOLS=true ;; --texts) TEXTS=true ;; --raw) RAW=true ;;
      *) die 2 "unknown option $a" ;;
    esac
  done
}

# report <jq program>: runs a harness's program over FILE; it receives the parsed events as $ev
# and ends with render($ev; head(...); tool lines; usage text; messages).
report() {
  jq -Rrn --argjson tools "$TOOLS" --argjson texts "$TEXTS" --argjson raw "$RAW" '
    def obj: if type == "object" then . else {} end;
    def arr: if type == "array" then . else [] end;
    def str: if type == "string" then . elif . == null then "" else tojson end;
    def num: if type == "number" then . else 0 end;
    def cut: str | gsub("\\s+"; " ") | .[:100];
    def target: [.command, .file_path, .filePath, .path, .pattern, .query, .url, .description]
      | map(select(type == "string" and . != "")) | first // "";
    def head($session; $model; $secs):
      "session: \($session | str)"
      + (if $model then " · model: \($model | str)" else "" end)
      + (if ($secs | num) > 0 then " · \($secs | floor) s" else "" end);
    def render($ev; $head; $tl; $usage; $tx):
      [ $head,
        "tools: \($tl | length) · \($usage)",
        (if $raw then "events: " + ([$ev[] | .type | str] | group_by(.) | map("\(.[0])×\(length)") | join(", ")) else empty end),
        (if $tools then $tl[] | "   " + . else empty end),
        "=== final message ===",
        (if $texts then $tx | join("\n---\n") elif ($tx | length) > 0 then $tx[-1] else "(no final message)" end)
      ] | join("\n");
    [inputs | split("\r")[] | fromjson? | objects] as $ev
    | '"$1" < "$FILE"
}

# catalog_table [--rated] [regex]: live model ids on stdin, joined with references/catalog.json.
# STATUS ok = offered and catalogued; new = offered, not catalogued (unrated); gone = catalogued,
# not offered now. NO_LIVE=1 lists the catalog alone; DEFAULT_RE is the filter when none is given.
catalog_table() {
  local rated=false re=${DEFAULT_RE:-} a
  for a; do
    case $a in --rated) rated=true ;; -*) die 2 "unknown option $a" ;; *) re=$a ;; esac
  done
  jq -Rrn --slurpfile c "$HERE/../references/catalog.json" --arg re "$re" \
    --argjson rated "$rated" --argjson nolive "${NO_LIVE:-0}" '
    def yn: if . == true then "yes" elif . == false then "no" else "-" end;
    def ctx: if . == null then "-" elif . >= 1000000 then "\(. / 1000000 | floor)M" else "\(. / 1000 | floor)K" end;
    def table: (transpose | map(map(length) | max)) as $w
      | .[] | [., $w] | transpose | map(.[0] + " " * (.[1] - (.[0] | length) + 2)) | join("") | sub(" +$"; "");
    $c[0] as $cat
    | [inputs | select(length > 0) | select($re == "" or test($re))] as $live
    | [$cat.models[] | select($re == "" or (.id | test($re)))] as $known
    | [ ($live[] as $id
          | (first($known[] | select(.id == $id)) // {id: $id})
          | . + {status: (if has("tier") then "ok" else "new" end)}),
        ($known[] | select(.id as $id | $nolive == 1 or (any($live[]; . == $id) | not))
          | . + {status: (if $nolive == 1 then "-" else "gone" end)}) ]
    | map(select(($rated | not) or .tier != null))
    | sort_by([{"ok": 0, "-": 0, "new": 1, "gone": 2}[.status], ({"S": 0, "A": 1, "B": 2, "C": 3}[.tier // ""] // 4), .id]) as $rows
    | ((now - ($cat.reviewed + "T00:00:00Z" | fromdate)) / 86400 | floor) as $age
    | ([["STATUS", "TIER", "FREE", "CTX", "MODEL", "EFFORTS", "GOOD FOR", "NOTE"]]
        + [$rows[] | [.status, (.tier // "?"), (.free | yn), (.context | ctx), .id,
                      (.efforts // [] | join(",")), (.good_for // [] | join(",")), (.note // "")]]
        | table),
      "catalog reviewed \($cat.reviewed) (\($age) days ago)"
        + (if $age > 30 then "; stale: ask for a catalog refresh" else "" end),
      (if any($rows[]; .status == "new" or .status == "gone")
       then "new = not catalogued yet (unrated: low-risk tasks only) · gone = catalogued, not offered now"
       else empty end)'
}
