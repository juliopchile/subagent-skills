#!/usr/bin/env bash
# Summarise a Claude Code stream-json run: session, model, duration, tools (with denials),
# tokens, cost and the final message. Usage: report.sh <out.jsonl> [--tools] [--texts] [--raw]
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
report_args "$@"
report '
  ([$ev[] | select(.type == "system" and .subtype == "init")] | first // {}) as $init
  | ([$ev[] | select(.type == "result")] | last // {}) as $r
  | ($r.usage | obj) as $u
  | ([$ev[] | select(.type == "user") | (.message | obj).content | arr | .[] | objects
      | select(.type == "tool_result")
      | {key: (.tool_use_id | str), value: (if .is_error == true then "error" else "ok" end)}]
     | from_entries) as $res
  | [$r.permission_denials | arr | .[] | objects | .tool_use_id | str] as $denied
  | [ $ev[] | select(.type == "assistant") | (.message | obj).content | arr | .[] | objects
      | select(.type == "tool_use") | (.id | str) as $id
      | "\(.name | str) -> \(.input | obj | target | cut) [\(if any($denied[]; . == $id) then "denied" else ($res[$id] // "?") end)]" ] as $tl
  | [ $ev[] | select(.type == "assistant" and .parent_tool_use_id == null)
      | (.message | obj).content | arr | .[] | objects | select(.type == "text") | .text | str ] as $tx
  | render($ev; head($init.session_id // $r.session_id; $init.model; ($r.duration_ms | num) / 1000); $tl;
      "tokens in=\($u.input_tokens | num) out=\($u.output_tokens | num) cache_read=\($u.cache_read_input_tokens | num) cache_write=\($u.cache_creation_input_tokens | num)"
      + (if ($r.total_cost_usd | num) > 0 then " · cost=$\($r.total_cost_usd)" else "" end)
      + (if ($denied | length) > 0 then " · denied=\($denied | length)" else "" end);
      $tx + (if $r.is_error == true then ["[ERROR] \($r.subtype | str): \($r.result | str)"] else [] end))'
