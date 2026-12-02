# subagent-skills

Agent skills that let any coding agent delegate work to the CLI of another harness (Claude Code, Codex, Cursor or OpenCode), then read the result, resume the session and verify the work. Any harness can orchestrate any other. Linux only: the scripts need bash and jq, nothing else.

## The skills

| Skill | CLI | Models |
|---|---|---|
| `claude-subagents` | `claude -p` | Claude: Fable, Opus, Sonnet, Haiku |
| `codex-subagents` | `codex exec` | OpenAI GPT, through a ChatGPT plan or an API key |
| `cursor-subagents` | `cursor-agent -p` | the Cursor account's catalog: Auto, Composer, Claude, GPT, Grok, Gemini… |
| `opencode-subagents` | `opencode run` | OpenCode Zen (free and paid) and any provider configured in OpenCode |

Each skill, once built, holds:

- `SKILL.md`: the harness's capabilities, models and usage, permissions, sessions and known quirks.
- `references/delegation.md`: the protocol every skill shares (choosing a model, the brief, launching, verifying, relaying).
- `references/catalog.json`: the models known at the last review, with a tier (S, A, B, C), strengths and dates.
- `scripts/`: `run.sh` (launch or resume with a watchdog), `report.sh` (summary of the run) and `models.sh` (live models joined with the catalog), with the same arguments in every harness.

## Layout and naming

```text
main                         the source: edit here
├── skills-<lang>/           skill texts in one language (ISO 639-1 code: en, es…)
│   ├── README.md            README of the dist-<lang> branch
│   ├── _shared/             text copied into every skill (delegation.md)
│   └── <harness>-subagents/SKILL.md
├── scripts/<harness>/       run.sh, report.sh and models.sh of each harness
├── scripts/common/lib.sh    code shared by every script
├── catalog/<harness>.json   model catalog of each harness
├── templates/<level>/       permission files by level: empty, low, medium, high
├── tools/                   build.sh (assembles one language) and templates.sh
└── dev/                     manual checks, smoke tests, metrics and known issues
dist-<lang>                  generated branch: the skills of one language, ready to use
```

Code, catalogs and templates exist once; only the Markdown is per language. `tools/build.sh` copies each skill with its scripts and catalog into the tree of the `dist-<lang>` branch, which is what projects use.

## Using the skills

Clone a `dist-<lang>` branch once per computer, link the skills where each harness looks for them, and update with a pull:

```bash
git clone -b dist-en --single-branch https://github.com/juliopchile/subagent-skills ~/.local/share/subagent-skills
mkdir -p ~/.claude/skills ~/.agents/skills
ln -s ~/.local/share/subagent-skills/*-subagents ~/.claude/skills/
ln -s ~/.local/share/subagent-skills/*-subagents ~/.agents/skills/
git -C ~/.local/share/subagent-skills pull
```

| Harness | Project folders | User folders |
|---|---|---|
| Claude Code | `.claude/skills/` | `~/.claude/skills/` |
| Codex | `.agents/skills/` | `~/.agents/skills/` |
| OpenCode | `.opencode/skills/`, `.claude/skills/`, `.agents/skills/` | `~/.config/opencode/skills/`, `~/.claude/skills/`, `~/.agents/skills/` |
| Cursor | `.cursor/skills/`, `.agents/skills/`, `.claude/skills/`, `.codex/skills/` | `~/.cursor/skills/` |

`.claude/skills/` and `.agents/skills/` reach all four, whether in a project or in the home folder; how a project wires them in is up to the project. Each harness you delegate to must be installed and logged in on that computer: the skills install and authenticate nothing.

## Permission templates

`templates/<level>/` has ready-to-copy permission files for the four harnesses, plus the `.claude/skills` and `.agents/skills` links to a project's `skills/` folder. The levels are `empty` (the default: no rules), `low`, `medium` and `high`; they are starting points that each project adapts. See `templates/README.md`.

## Maintaining

- Edit on `main`. A change to a script goes with the matching change to its `SKILL.md` in every language.
- Permission rules live in `templates/rules.tsv`; run `tools/templates.sh` after editing it.
- Catalogs: `dev/README.md` has the fields, the rubric and the review procedure.
- `dev/check.sh` runs the static checks; `dev/smoke.sh` tests a harness live.
- Publish a language; the worktree is created once and reused:

  ```bash
  git worktree add --orphan -b dist-en ../subagent-skills-dist-en   # first time only
  tools/build.sh en ../subagent-skills-dist-en
  git -C ../subagent-skills-dist-en add -A
  git -C ../subagent-skills-dist-en commit -m "build: from main $(git rev-parse --short HEAD)"
  git -C ../subagent-skills-dist-en push -u origin dist-en
  ```

- New language: copy `skills-en/` to `skills-<lang>/` and translate the Markdown, keeping the file names. New harness: `scripts/<harness>/`, `catalog/<harness>.json` and `<harness>-subagents/SKILL.md` in every language. `dev/check.sh` checks both.
