#!/usr/bin/env bash
# Summarise a `codex exec --json` run: thread, tools, tokens and the final message.
# Usage: report.sh <out.jsonl> [--tools] [--texts] [--raw]
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
report_args "$@"
report '
  ([$ev[] | select(.type == "thread.started") | .thread_id | strings] | last) as $thread
  | ([$ev[] | select(.type == "turn.completed") | (.usage | obj)] | last // {}) as $u
  | [ $ev[] | select(.type == "item.completed") | (.item | obj)
      | select(.type != "agent_message" and .type != "reasoning")
      | (if .type == "file_change" then [.changes | arr | .[] | objects | .path | str] | join(", ") else target end) as $t
      | "\(.type | str) -> \($t | cut) [\(.status // .exit_code | str)]" ] as $tl
  | [ $ev[]
      | if .type == "item.completed" then (.item | obj | select(.type == "agent_message") | .text | str)
        elif .type == "turn.failed" or .type == "error" then "[ERROR] \((.error | obj).message // .message | str)"
        else empty end ] as $tx
  | render($ev; head($thread; null; 0); $tl;
      "tokens in=\($u.input_tokens | num) out=\($u.output_tokens | num) cache_read=\($u.cached_input_tokens | num) reasoning=\($u.reasoning_output_tokens | num)";
      $tx)'
