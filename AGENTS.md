# AGENTS.md

Conventions for changing this repository, for people and agents alike. `README.md` says what the skills do and how to install them; `dev/README.md` has the catalog rubric and the test procedures.

## Layout

- `skills/<harness>-subagents/`: one self-contained skill per harness (`claude`, `codex`, `cursor`, `grok`, `opencode`, `antigravity`). Each holds `SKILL.md`, `references/delegation.md`, `references/catalog.json` and `scripts/` (`run.sh`, `report.sh`, `models.sh`, `lib.sh`).
- `templates/`: permission files per level, generated from `templates/rules.tsv` by `templates/templates.sh`.
- `dev/`: `check.sh` (static checks), `smoke.sh` (live test of one harness), `metrics.tsv`, `issues.md`.

## Rules

- `scripts/lib.sh` and `references/delegation.md` are the same file in every skill, so each skill works alone. Edit one copy, then copy it to the others; `dev/check.sh` fails when they differ.
- A change to a script goes with the matching change to its `SKILL.md` (variables, defaults, exit codes, quirks).
- Every `run.sh` keeps the shared contract written at the top of `lib.sh`: `run.sh <model|-> <prompt.md> <out.jsonl> [session-id]`, the same output files and the same exit codes. Prefer passing the brief by file or stdin; when a CLI takes it only as an argument, use `prompt_arg`.
- Decide a failed turn from the event the CLI documents for it (`turn_failed`, `out_test`), never from a text search of the whole output: tool results carry error fields too.
- Write facts about a CLI only after checking them (`--help`, its docs, a run) and name the version in `SKILL.md`. What is still unverified goes to `dev/issues.md`.
- Catalogs: follow the review procedure and the rubric in `dev/README.md`. A new model starts with `tier: null`; a model that disappears keeps its last `seen` date.
- Permission rules live in `templates/rules.tsv`. Edit it, run `templates/templates.sh` and commit the regenerated files; never edit `templates/<level>/` by hand.
- Run `dev/check.sh` before handing over a change. `dev/smoke.sh` spends quota: run it only when asked.
- Branches are languages: `main` is English, `es` Spanish. Scripts change on `main` and reach `es` with `git merge main`; on `es` only the Markdown is translated.
- Do not commit, push or switch branches unless asked.
- A new harness is a new `skills/<harness>-subagents/` folder like the others, plus its row in `README.md`, its generator in `templates/templates.sh` and its column in `templates/README.md`.
