#!/usr/bin/env bash
# Summarise an `opencode run --format json` run: session, tools, tokens, cost and the final message.
# Usage: report.sh <out.jsonl> [--tools] [--texts] [--raw]
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
report_args "$@"
report '
  ([$ev[] | .sessionID | strings] | first) as $session
  | [ $ev[] | (.part | obj) | select(.type == "tool") | (.state | obj) as $s
      | "\(.tool | str) -> \($s.input | obj | target | cut) [\($s.status | str)]" ] as $tl
  | [ $ev[] | (.part | obj) | select(.type == "step-finish") ] as $steps
  | def sum(f): [$steps[] | (.tokens | obj) | f | num] | add // 0;
    ([$steps[] | .cost | num] | add // 0) as $cost
  | [ $ev[]
      | if (.part | obj).type == "text" then .part.text | str
        elif .type == "error" then "[ERROR] \(.error | if type == "object" then (.data.message // .message // tojson) else str end)"
        else empty end ] as $tx
  | render($ev; head($session; null; 0); $tl;
      "tokens in=\(sum(.input)) out=\(sum(.output)) reasoning=\(sum(.reasoning)) cache_read=\(sum(.cache | obj | .read))"
      + (if $cost > 0 then " · cost=$\($cost)" else "" end);
      $tx)'
