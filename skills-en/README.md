# subagent-skills · English

Generated from the `main` branch of <https://github.com/juliopchile/subagent-skills>. Do not edit this branch: changes go to `main`.

Skills that let any coding agent delegate a task to another harness's CLI, then read the result, resume the session and verify the work:

| Skill | CLI |
|---|---|
| `claude-subagents` | Claude Code (`claude -p`) |
| `codex-subagents` | Codex (`codex exec`) |
| `cursor-subagents` | Cursor (`cursor-agent -p`) |
| `opencode-subagents` | OpenCode (`opencode run`) |

Each skill holds `SKILL.md`, `references/delegation.md` (the protocol all of them share), `references/catalog.json` (known models, rated and dated) and `scripts/` (`run.sh`, `report.sh`, `models.sh`). Requirements: Linux, bash, jq, and the CLI you delegate to, installed and logged in.

## Install and update

```bash
git clone -b dist-en --single-branch https://github.com/juliopchile/subagent-skills ~/.local/share/subagent-skills
mkdir -p ~/.claude/skills ~/.agents/skills
ln -s ~/.local/share/subagent-skills/*-subagents ~/.claude/skills/   # read by Claude Code, OpenCode and Cursor
ln -s ~/.local/share/subagent-skills/*-subagents ~/.agents/skills/   # read by Codex, OpenCode and Cursor
git -C ~/.local/share/subagent-skills pull                           # update
```

To use them in a single project, put the same links in its `.claude/skills/` and `.agents/skills/` instead. Permission templates and development notes live on `main`.
