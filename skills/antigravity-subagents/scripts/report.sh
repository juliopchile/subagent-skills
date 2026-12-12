#!/usr/bin/env bash
# Summarise an `agy --output-format stream-json` run: conversation, model, duration, tools with their
# outcome, tokens and the final message. Usage: report.sh <out.jsonl> [--tools] [--texts] [--raw]
# Tokens and turns in the result are totals for the whole conversation, not for this run alone.
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
report_args "$@"
report '
  def body: (.[.event | str] | obj) as $b | if $b == {} then . else $b end;
  [ $ev[] | select(.event == "step_update") | body ] as $steps
  | ([$ev[] | select(.event == "init") | body] | first // {}) as $init
  | ([$ev[] | select(.event == "result") | body] | last) as $r
  | ($r | obj | .usage | obj) as $u
  | ([$r | obj | .conversation_id | strings] + [$steps[] | .conversation_id | strings] | first) as $conv
  | [ $steps[] | select(.step_type == "tool" and .state == "DONE") | (.tool_info | obj) as $t
      | ($t.parameters | obj) as $p
      | ($p | target | if . == "" then ([$p[] | strings] | first // "") else . end) as $target
      | "\($t.name // .tool_name | str) -> \($target | cut) [\(if ($t.error | obj) != {} then "error: \($t.error.type | str)" else "ok" end)]" ] as $tl
  | [ $steps | map(select(.step_type == "agent_response")) | group_by(.step_index)[]
      | map(.text_delta | strings) | join("") | select(. != "") ] as $said
  | ($r | obj | .response | if type == "string" then . else null end) as $final
  | render($ev; head($conv; $init.model; $r | obj | .duration_seconds); $tl;
      "tokens (conversation) in=\($u.input_tokens | num) out=\($u.output_tokens | num) cache_read=\($u.cache_read_tokens | num) thinking=\($u.thinking_tokens | num)";
      (if $final != null and $final != "" then ($said | if length > 0 then .[:-1] else . end) + [$final] else $said end)
      + (if $r == null then ["[ERROR] no result event: the run did not finish (see the .stderr file)"]
         elif ($r.status // "SUCCESS") != "SUCCESS" then ["[ERROR] \($r.status | str): \($r.error | str)"]
         else [] end))'
