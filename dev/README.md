# Development

Manual tools for maintaining this repository. Nothing here runs automatically or gates a commit.

| File | Use |
|---|---|
| `check.sh` | Static checks: script syntax, shellcheck when installed, catalogs, parity between languages, templates in sync with `rules.tsv`, Codex rules that load |
| `smoke.sh` | Live test of one harness: two short turns in a throwaway repository; appends a line to `metrics.tsv` |
| `metrics.tsv` | Results of smoke tests and of real delegations worth keeping |
| `issues.md` | Known bugs, harness problems and things to verify |

## Smoke test

```bash
dev/smoke.sh claude sonnet
dev/smoke.sh codex gpt-6-luna low
dev/smoke.sh cursor auto
dev/smoke.sh opencode opencode/deepseek-v4.1-flash-free
```

It builds the English skills into `/tmp/smoke-<harness>.*`, creates a git repository there with the `medium` templates and checks that the sub-agent edits a file, runs a command, cannot commit, and remembers a keyword when the session is resumed; it also checks that the report parses. It spends a little quota. An OpenCode effort works only for variants the model defines, since the templates declare none. Run it after a CLI update and after changing a script.

## From every orchestrator

The scripts do not care who calls them, but every orchestrator has to find a skill and follow it. With the skills installed (root `README.md`), open a session in each harness and ask, for each target harness:

```text
Use the <harness>-subagents skill to delegate this task to <model>: create notes.txt containing "ok".
Verify the result yourself and tell me the session id.
```

Record each pair in `metrics.tsv` with kind `orchestrated` and the orchestrator in `notes`.

## Metrics

`metrics.tsv` columns: `date`, `kind` (`smoke`, `orchestrated`, `delegation`), `harness`, `cli` (version), `model`, `effort`, `result` (`pass`, or `fail:` and what failed), `seconds`, `tokens_in`, `tokens_out` and `notes`. A real delegation is worth a line when a model clearly beats or misses its tier: those lines are the best evidence for the catalog.

## Model catalogs

`catalog/<harness>.json` holds `harness`, `reviewed` (date of the last full review) and one entry per model:

| Field | Meaning |
|---|---|
| `id` | what `run.sh` takes; for Cursor, the family without effort or `-fast` suffix |
| `tier` | `S`, `A`, `B`, `C` or `null` (unrated) |
| `free` | usable on the harness's free tier: `true`, `false` or `null` (unknown) |
| `context` | window in tokens, or `null` |
| `efforts` | accepted effort values |
| `good_for` | tags from: `coding`, `debugging`, `refactoring`, `architecture`, `agentic`, `review`, `vision`, `simple`, `fast`, `cheap`, `long-context` |
| `basis` | where the tier comes from: `usage`, `benchmark`, `vendor` or `null` |
| `seen` | last date the harness offered it; a model that disappears keeps its last date |
| `note` | a short fact an orchestrator needs (a price, a quirk) |

### Rubric

| Tier | Meaning |
|---|---|
| S | Frontier: open-ended design, hard debugging, long autonomous work |
| A | Strong: most implementation tasks from a clear brief, without supervision |
| B | Capable: bounded, well-specified tasks; needs a precise brief and maybe a review round |
| C | Light: mechanical, short or simple tasks |

Rate a model at its best effort; the effort is chosen per task. Prefer evidence in this order: observed results (`metrics.tsv`, real delegations), public benchmarks (cite them in `note`), the vendor's own positioning within its lineup.

### Review procedure

Run it when `models.sh` shows `new` or `gone` rows, when a catalog is more than 30 days old, or when a model behaves clearly above or below its tier. Any agent can follow it:

1. For each harness, list the live models (`models.sh` from a build, or the CLI command in its `SKILL.md`).
2. Add every new model with `tier: null` and today's `seen`; update `seen` on the live ones; keep the gone ones untouched.
3. Rate what has evidence, following the rubric, and set `basis`.
4. Set `reviewed` to today and run `dev/check.sh`.
