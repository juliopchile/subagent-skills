#!/usr/bin/env bash
# Summarise a `grok -p --output-format stream-json` run: session, model, duration, tools with their
# outcome, tokens and the final message. Usage: report.sh <out.jsonl> [--tools] [--texts] [--raw]
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
report_args "$@"
report '
  ([$ev[] | .session_id | strings] | first) as $session
  | ([$ev[] | select(.type == "system" and .subtype == "init") | .model | strings] | last) as $model
  | ([$ev[] | select(.type == "result")] | last) as $r
  | ($r | obj | .usage | obj) as $u
  | [ $ev[] | select(.type == "tool_call" and .subtype == "completed") | (.tool_call | obj) as $c
      | ([$c | keys_unsorted[] | select(endswith("ToolCall") or . == "function")] | first // "?") as $key
      | ($c[$key] | obj) as $b
      | ($b.result | obj | keys_unsorted | first // "?") as $outcome
      | (if $key == "function" then ($b.name | str) else ($key | sub("ToolCall$"; "")) end) as $name
      | (if $key == "function" then ($b.arguments | str | fromjson? // {}) else $b.args end | obj) as $a
      | "\($name) -> \($a | target | cut) [\($outcome)]" ] as $tl
  | [ $ev[] | select(.type == "assistant") | (.message | obj).content | arr | .[] | objects
      | select(.type == "text") | .text | str ] as $tx
  | render($ev; head($session; $model; ($r | obj | .duration_ms | num) / 1000); $tl;
      "tokens in=\($u.inputTokens | num) out=\($u.outputTokens | num) cache_read=\($u.cacheReadTokens | num) reasoning=\($u.reasoningTokens | num)";
      $tx + (if $r == null then ["[ERROR] no result line: the run did not finish (see the .stderr file)"]
             elif $r.is_error == true then ["[ERROR] \($r.subtype | str): \($r.errors // $r.result | str)"]
             else [] end))'
