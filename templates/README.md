# Permission templates

Starting points for a project's agent permissions, one folder per level, generated from `rules.tsv` by `templates.sh`. Each project adapts its copy (its own build and test commands, its own protected files); copies are not updated from here.

```bash
cp -a templates/medium/. <project>/    # -a keeps the skills links
```

Every level holds the same files, and `empty` (no rules: each harness's defaults) is the default:

| File | Harness |
|---|---|
| `.claude/settings.json` | Claude Code |
| `.cursor/cli.json` | Cursor CLI |
| `.codex/rules/project.rules` | Codex |
| `opencode.json` | OpenCode (V2 format: `permissions`) |
| `.claude/skills`, `.agents/skills` → `../skills` | links to the project's `skills/` folder |

`.claude/skills/` and `.agents/skills/` are enough for the four harnesses: Claude Code reads the first one, Codex the second, OpenCode and Cursor both. A project that keeps other harness folders (`.codex`, `.opencode`, `.cursor`) gives each the same `skills` → `../skills` link, as the root `README.md` recommends.

## Levels

Each level adds to the one before.

| Level | Blocks |
|---|---|
| `empty` | nothing |
| `low` | irreversible damage: recursive deletes, `sudo`, `git push`, and `git reset`, `clean`, `checkout` and `restore`, which discard work; editing `.env` files |
| `medium` | also changing git state (`commit`, `add`, `merge`, `rebase`, `stash`, `switch`…), adding or removing dependencies, reading `.env` files and editing the agents' own permission files. The usual level for sub-agents: commits and installs stay with the user |
| `high` | also the network (web tools, `curl`, `wget`, `ssh`, `scp`, `rsync`), nested sub-agents and files outside the project (except `/tmp`); the shell becomes allow-list only, so the project adds the commands it needs (`make test`, `npm run lint`…) |

`.env.example` stays readable and editable where the harness can express an exception.

## What each harness can enforce

| Guard | Claude Code | Codex | Cursor | OpenCode |
|---|---|---|---|---|
| Shell commands | `Bash(…)` deny | `prefix_rule` forbidden | `Shell(…)` deny | `shell` deny |
| Files by path | `Read` and `Edit` deny | not available: the sandbox writes only in the workspace and `/tmp` | `Read` and `Write` deny | `read` and `edit` deny |
| `.env.example` exception | yes (`!` pattern) | not needed | no | yes (a later allow) |
| Web | `WebFetch`, `WebSearch` deny | the sandbox has no network unless `NETWORK=1` | `WebFetch(*)` deny | `webfetch`, `websearch` deny |
| Nested sub-agents | `Agent` deny | not covered | not covered | `subagent` deny |
| Outside the project | denied in print mode: it would need a prompt | the sandbox | not covered | `external_directory` deny |
| Allow-list shell (`high`) | `allow` rules; run with `ALLOW_SHELL=0` | not possible: an `allow` rule runs outside the sandbox | `allow` rules; run with `ALLOW_SHELL=0` | `shell *` deny, then the allows |

## Caveats

- Command rules match prefixes: `rm -v -rf x`, `bash -c "…"` or a script that runs the command slip past them. They stop accidents, not a determined agent; the sandbox (Codex) and reviewing the diff are what hold.
- The rules apply to interactive sessions too, not only to sub-agents.
- Claude Code in print mode ignores a settings file that fails validation without a warning; Codex does not report a broken rules file at start. Try one denied command after editing either.
- OpenCode's V1 format (`permission`, `bash`, `task`) differs from V2; these templates use V2.
