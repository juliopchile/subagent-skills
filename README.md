# subagent-skills

Agent skills that let any coding agent delegate work to the CLI of another harness (Claude Code, Codex, Cursor, Grok Build, OpenCode or Antigravity), then read the result, resume the session and verify the work. Any harness can orchestrate any other. Linux only: the scripts need bash and jq, nothing else.

## The skills

| Skill | CLI | Models |
|---|---|---|
| `claude-subagents` | `claude -p` | Claude: Fable, Opus, Sonnet, Haiku |
| `codex-subagents` | `codex exec` | OpenAI GPT, through a ChatGPT plan or an API key |
| `cursor-subagents` | `cursor-agent -p` | the Cursor account's catalog: Auto, Composer, Claude, GPT, Grok, Gemini… |
| `grok-subagents` | `grok -p` | Grok, with a Grok or a Cursor login, or an xAI API key |
| `opencode-subagents` | `opencode run` | OpenCode Zen (free and paid) and any provider configured in OpenCode, OpenRouter included (its free models too) |
| `antigravity-subagents` | `agy --print` | Gemini through a Google account (free with a weekly quota) |

Grok Build now signs in with a Cursor account as well, so users may say "Cursor" for either CLI: both skills say when to use the other. OpenRouter is a gateway, not a harness: it is used through OpenCode and documented in `opencode-subagents`.

```text
skills/<harness>-subagents/
├── SKILL.md                  capabilities, models and usage, permissions, sessions, known quirks
├── references/delegation.md  the protocol every skill shares: model, brief, launch, verify, relay
├── references/catalog.json   models known at the last review, with tier (S, A, B, C) and dates
└── scripts/                  run.sh (launch or resume), report.sh (summary), models.sh (live models
                              joined with the catalog), lib.sh (shared code)
```

`delegation.md` and `lib.sh` are the same file in every skill, so each skill works on its own.

## Branches

Each branch is one language, and the folder is called `skills/` in all of them: `main` is English, `es` is Spanish. A project clones the branch of its language.

## Using the skills

Clone once per computer, link the skills where each harness looks for them, and update with a pull:

```bash
git clone -b main --single-branch https://github.com/juliopchile/subagent-skills ~/.local/share/subagent-skills
mkdir -p ~/.claude/skills ~/.agents/skills
ln -s ~/.local/share/subagent-skills/skills/*-subagents ~/.claude/skills/
ln -s ~/.local/share/subagent-skills/skills/*-subagents ~/.agents/skills/
git -C ~/.local/share/subagent-skills pull
```

| Harness | Project folders | User folders |
|---|---|---|
| Claude Code | `.claude/skills/` | `~/.claude/skills/` |
| Codex | `.agents/skills/` | `~/.agents/skills/` |
| OpenCode | `.opencode/skills/`, `.claude/skills/`, `.agents/skills/` | `~/.config/opencode/skills/`, `~/.claude/skills/`, `~/.agents/skills/` |
| Cursor | `.cursor/skills/`, `.agents/skills/`, `.claude/skills/`, `.codex/skills/` | `~/.cursor/skills/` |
| Grok Build | `.grok/skills/`, `.agents/skills/`, `.claude/skills/`, `.cursor/skills/` | `~/.grok/skills/`, `~/.agents/skills/`, `~/.claude/skills/`, `~/.cursor/skills/` |
| Antigravity | `.agents/skills/` | `~/.gemini/config/skills/` |

`.claude/skills/` and `.agents/skills/` reach all six, in a project or in the home folder; how a project wires them in is up to the project. Each harness you delegate to must be installed and logged in on that computer: the skills install and authenticate nothing.

## Permission templates

`templates/<level>/` has ready-to-copy permission files for the six harnesses, plus the `.claude/skills` and `.agents/skills` links to a project's `skills/` folder. The levels are `empty` (the default: no rules), `low`, `medium` and `high`; they are starting points that each project adapts. See `templates/README.md`.

## Maintaining

`AGENTS.md` holds the conventions for anyone, person or agent, changing this repository. In short:

- A change to a script goes with the matching change to its `SKILL.md`. A change to `lib.sh` or `delegation.md` goes to the four copies.
- Translations: a script change is made on `main` and reaches `es` with `git merge main`; only the Markdown needs translating there.
- Permission rules live in `templates/rules.tsv`; run `templates/templates.sh` after editing it.
- Catalogs: `dev/README.md` has the fields, the rubric and the review procedure.
- `dev/check.sh` runs the static checks; `dev/smoke.sh` tests a harness live.
- New harness: a `skills/<harness>-subagents/` folder like the others.
