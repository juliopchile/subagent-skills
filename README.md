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

## Installing

Clone the branch of your language (`main` for English, `es` for Spanish) in one of two places, and update it with a pull:

```bash
# A. One clone per computer, shared by every project
git clone -b main --single-branch https://github.com/juliopchile/subagent-skills ~/.local/share/subagent-skills
git -C ~/.local/share/subagent-skills pull

# B. A clone inside the project; add .subagent-skills/ to the project's .gitignore
git clone -b main --single-branch https://github.com/juliopchile/subagent-skills .subagent-skills
git -C .subagent-skills pull
```

Each harness you delegate to must be installed and logged in on that computer: the skills install and authenticate nothing.

## Using the skills in a project

The recommended layout keeps every skill of the project in its own `skills/` folder: each sub-agent skill is a symbolic link there, next to the project's own skills, and the `skills` folder of every harness the project uses (`.agents`, `.claude`, `.codex`, `.opencode`, `.cursor`, `.grok`…) is a symbolic link to `skills/`. Every harness then sees the same skills, and only inside that project.

```bash
cd <project>
mkdir -p skills
ln -s ~/.local/share/subagent-skills/skills/*-subagents skills/     # A: absolute links into your home
ln -sr .subagent-skills/skills/*-subagents skills/                  # B: relative links into the project
for h in .agents .claude .codex .opencode .cursor .grok; do mkdir -p "$h" && ln -sn ../skills "$h/skills"; done
```

- With A, the links in `skills/` point into your home: keep them out of git (`skills/*-subagents` in `.gitignore`) and create them in each computer's setup. With B they are relative and can be committed.
- The harness links (`.claude/skills` → `../skills`) are relative: they belong to the project and are committed.
- Linking the skills into user folders (`~/.claude/skills`, `~/.agents/skills`) also works, but then every session of every project loads them and they mix with the user's own skills; it is not recommended.

| Harness | Reads skills from |
|---|---|
| Claude Code | `.claude/skills/` |
| Codex | `.agents/skills/` |
| OpenCode | `.opencode/skills/`, `.claude/skills/`, `.agents/skills/` |
| Cursor | `.cursor/skills/`, `.agents/skills/`, `.claude/skills/`, `.codex/skills/` |
| Grok Build | `.grok/skills/`, `.agents/skills/`, `.claude/skills/`, `.cursor/skills/` |
| Antigravity | `.agents/skills/` |

## Permission templates

`templates/<level>/` has ready-to-copy permission files for the six harnesses, plus the `.claude/skills` and `.agents/skills` links to a project's `skills/` folder. The levels are `empty` (the default: no rules), `low`, `medium` and `high`; they are starting points that each project adapts. See `templates/README.md`.

## Maintaining

`AGENTS.md` holds the conventions for anyone, person or agent, changing this repository. In short:

- A change to a script goes with the matching change to its `SKILL.md`. A change to `lib.sh` or `delegation.md` goes to the copy in every skill.
- Translations: a script change is made on `main` and reaches `es` with `git merge main`; only the Markdown needs translating there.
- Permission rules live in `templates/rules.tsv`; run `templates/templates.sh` after editing it.
- Catalogs: `dev/README.md` has the fields, the rubric and the review procedure.
- `dev/check.sh` runs the static checks; `dev/smoke.sh` tests a harness live.
- New harness: a `skills/<harness>-subagents/` folder like the others.
