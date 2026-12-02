# Delegating a task to a sub-agent

The protocol every `*-subagents` skill shares; each skill's `SKILL.md` adds what is specific to its harness. The **orchestrator** is whoever delegates: any agent in any harness, or a person at a terminal. The **sub-agent** is a fresh session of another harness (or the same one) that sees only the brief and the workspace.

## 1. Choose harness and model

- Run `scripts/models.sh` of the target harness: the models it offers now, joined with the skill's catalog (`references/catalog.json`). One call is enough; do not research models on every delegation.
- Tiers rate capability, not cost:

  | Tier | Use for |
  |---|---|
  | S | open-ended design, hard debugging, long autonomous work |
  | A | most implementation tasks from a clear brief |
  | B | bounded, well-specified tasks; expect a review round |
  | C | mechanical, short or simple tasks |
  | ? | unrated |

- Choose the model by the task's difficulty and the effort separately: a strong model at low effort often beats a weak one at maximum.
- `new` (offered but not catalogued) and `?` models get only low-risk work until rated: read-only analysis, small isolated edits. Tell the user how one did, so the catalog can be updated.
- `gone` means catalogued but no longer offered. A catalog older than 30 days is flagged: ask for a refresh.
- Free tiers run out per model or per account. Probe a model with a one-line brief ("Reply only: ok") before discarding it, then fall back to another model or another harness.

## 2. Write the brief

The sub-agent starts with no context. The brief is a self-contained file: what to read, what to deliver, how to check it and how to report. For small models, close the reading list.

```text
You are a sub-agent working in this directory. You have no prior context: everything you need is below or in the files listed.

## Goal
<the outcome, in one or two sentences>

## Read first
1. <file>: <why>

## Deliverable
1. <file or behaviour>: <the exact contract>

## Checks: run them and paste the output verbatim
<one command per line, with the expected result as a comment>

## Constraints
- Touch only the deliverable's files; delete nothing that is not listed.
- Do not commit, push, switch branches or install dependencies.
- Do not open secret files (.env and the like) or print credentials.
- If you find a defect outside the task, report it with file and line; do not fix it.

## Final message
1. Files created or modified, one per line.
2. Output of each check, verbatim.
3. Deviations from this brief, or "none".
4. Defects found, or "none".
```

- Give design, not hints: contracts, signatures, snippets. For a refactor, list what changes and what must stay.
- For tests, ask for a positive and a negative case per rule, and proof that each new test fails without the fix.
- Harnesses load the project's own instructions (`AGENTS.md`, `CLAUDE.md`) unevenly: repeat in the brief the rules that matter.

## 3. Launch

```bash
S=<directory of the skill>                                    # holds SKILL.md and scripts/
O=${XDG_STATE_HOME:-$HOME/.local/state}/subagents/<project>   # outside the repo and outside /tmp
mkdir -p "$O"
$S/scripts/run.sh <model|-> "$O/brief.md" "$O/task.jsonl"                                   # new session
$S/scripts/run.sh <model|-> "$O/fix.md" "$O/task-2.jsonl" "$(cat "$O/task.jsonl.session")"  # same session
```

- The same arguments in every harness; `-` is the harness's default model. Common variables: `EFFORT`, `WORKSPACE` (default: the git root of the current directory) and `WATCHDOG` (seconds without output before a retry; 3 attempts).
- Files: `<out>` (events), `<out>.stderr`, `<out>.session` (the id to resume) and `<out>.pid` (run.sh itself: `kill` it to stop the run and its CLI).
- Launch in the background with the orchestrator's own mechanism (Claude Code's `run_in_background`, a terminal's `&`) and wait for the notification; do not poll with `sleep`. A task takes from minutes to over an hour.
- Exit codes: the CLI's own, or `2` usage, `95` the CLI exited 0 but the turn failed (quota, rejected model), `96` no session could be created, `97` no output after 3 attempts, `98` CLI not found.
- Never `pkill -f` with text from the brief or the run command: some harnesses carry the brief on the CLI's command line, and the orchestrator's own shell holds the command, so you would kill yourself.
- Do not run two sub-agents that edit the same files at the same time.

## 4. Read the result

```bash
$S/scripts/report.sh "$O/task.jsonl" --tools    # --texts: every message; --raw: event types
```

It prints the session (and the model and duration when the harness reports them), every tool call with its outcome, tokens and the final message. That message is the sub-agent's report, **not the truth**.

## 5. Verify before accepting

1. Run the checks yourself and compare them with what the report pasted.
2. `git status --short` and `git diff`: only the deliverable's files changed.
3. `grep` for what had to be preserved.
4. Red or deviation: send the findings to the same session (template below). Two reds with the same model: relay the same session to a stronger model, or to another harness with a brief that carries the state.
5. Green: accept. Whether and how to commit is the project's rule, never the sub-agent's.

```text
Review of your delivery. Accepted except:
1. <file>: <what is wrong, with evidence: check output, line, diff>. <What must result>.
Re-run and paste: <affected checks>. Change nothing else.
End with the list of files you touched.
```

A cheap second opinion: a new read-only session (each skill says how) that reviews only the diff; confirm each of its claims with `grep`.

## 6. Sessions across models and harnesses

- Resuming with the same model keeps the conversation and its cache. Another model on the same session re-sends the history uncached and needs a large enough window.
- Sessions do not move between harnesses: write a relay brief with the context, the rules, the current state and what is left.
- The model taking over does not know which model spoke before; say so if it matters.
- Record each session id wherever the project keeps its log.
