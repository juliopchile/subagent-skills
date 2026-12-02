#!/usr/bin/env bash
# Summarise a `cursor-agent -p --output-format stream-json` run: chat, model, duration, tools
# with their outcome, tokens and the final message. Usage: report.sh <out.jsonl> [--tools] [--texts] [--raw]
# The result event joins every message of the turn: if the report is not the last one, use --texts.
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
report_args "$@"
report '
  ([$ev[] | .session_id | strings] | first) as $chat
  | ([$ev[] | select(.type == "system") | .model | strings] | last) as $model
  | ([$ev[] | select(.type == "result")] | last // {}) as $r
  | ($r.usage | obj) as $u
  | [ $ev[] | select(.type == "tool_call" and .subtype == "completed") | (.tool_call | obj) as $c
      | ($c | keys_unsorted | first // "?") as $name
      | ($c[$name] | obj) as $b
      | ($b.result | obj) as $res
      | ($res | keys_unsorted | first // "?") as $outcome
      | (if ($b.args | obj) != {} then $b.args else $res[$outcome] end | obj) as $a
      | "\($name | sub("ToolCall$"; "")) -> \($a | target | cut) [\($outcome)]" ] as $tl
  | [ $ev[] | select(.type == "assistant") | (.message | obj).content | arr | .[] | objects
      | select(.type == "text") | .text | str ] as $tx
  | render($ev; head($chat; $model; ($r.duration_ms | num) / 1000); $tl;
      "tokens in=\($u.inputTokens | num) out=\($u.outputTokens | num) cache_read=\($u.cacheReadTokens | num)";
      $tx + (if $r.is_error == true then ["[ERROR] \($r.result | str)"] else [] end))'
