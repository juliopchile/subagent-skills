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
| `.grok/config.toml` | Grok Build (it also reads `.claude/settings.json`) |
| `.agents/antigravity-settings.json` | Antigravity: run.sh passes it with `--settings`, since Antigravity keeps project permissions outside the repository |
| `.claude/skills`, `.agents/skills` → `../skills` | links to the project's `skills/` folder |

`.claude/skills/` and `.agents/skills/` are enough for the six harnesses: Claude Code reads the first one, Codex and Antigravity the second, OpenCode, Cursor and Grok both. A project that keeps other harness folders (`.codex`, `.opencode`, `.cursor`, `.grok`) gives each the same `skills` → `../skills` link, as the root `README.md` recommends.

## Levels

Each level adds to the one before.

| Level | Blocks |
|---|---|
| `empty` | nothing |
| `low` | irreversible damage: recursive deletes, `sudo`, `git push`, and `git reset`, `clean`, `checkout` and `restore`, which discard work; editing `.env` files |
| `medium` | also forced deletes (`rm -f`), changing git state (`commit`, `add`, `merge`, `rebase`, `stash`, `switch`…), adding or removing dependencies, reading `.env` files and editing the agents' own permission files. The usual level for sub-agents: commits and installs stay with the user |
| `high` | also the network (web tools, `curl`, `wget`, `ssh`, `scp`, `rsync`), nested sub-agents and files outside the project (except `/tmp`); the shell becomes allow-list only, so the project adds the commands it needs (`make test`, `npm run lint`…) |

`.env.example` stays readable and editable where the harness can express an exception.

## What each harness can enforce

| Guard | Claude Code | Codex | Cursor | OpenCode | Grok | Antigravity |
|---|---|---|---|---|---|---|
| Shell commands | `Bash(…)` deny | `prefix_rule` forbidden | `Shell(…)` deny | `shell` deny | `Bash(cmd:*)` deny | `command(…)` deny |
| Files by path | `Read` and `Edit` deny | not available: the sandbox writes only in the workspace and `/tmp` | `Read` and `Write` deny | `read` and `edit` deny | `Read` and `Edit` deny (`**/` paths) | `read_file` and `write_file` deny |
| `.env.example` exception | yes (`!` pattern) | not needed | no | yes (a later allow) | no | no |
| Web | `WebFetch`, `WebSearch` deny | the sandbox has no network unless `NETWORK=1` | `WebFetch(*)` deny | `webfetch`, `websearch` deny | `WebFetch`, `WebSearch` deny | `read_url(*)`, `execute_url(*)` deny |
| Nested sub-agents | `Agent` deny | not covered | not covered | `subagent` deny | run with `SUBAGENTS=0` | not covered |
| Outside the project | denied in print mode: it would need a prompt | the sandbox | not covered | `external_directory` deny | not covered (`SANDBOX=workspace` limits writes) | writes denied in print mode; reads allowed |
| Allow-list shell (`high`) | `allow` rules; run with `ALLOW_SHELL=0` | not possible: an `allow` rule runs outside the sandbox | `allow` rules; run with `ALLOW_SHELL=0` | `shell *` deny, then the allows | `allow` rules; run with `ALLOW_SHELL=0` | `allow` rules; run with `ALLOW_SHELL=0` |

## Caveats

- Command rules match prefixes: `rm -v -rf x`, `bash -c "…"` or a script that runs the command slip past them. They stop accidents, not a determined agent; the sandbox (Codex) and reviewing the diff are what hold.
- The rules apply to interactive sessions too, not only to sub-agents; Antigravity's file is the exception, since only its run.sh passes it.
- Claude Code in print mode ignores a settings file that fails validation without a warning; Codex does not report a broken rules file at start. Try one denied command after editing either.
- OpenCode's V1 format (`permission`, `bash`, `task`) differs from V2; these templates use V2.
- Grok's `Bash(cmd:*)` is a prefix with no word boundary, so `Bash(npm i:*)` also blocks `npm init`: it errs on the side of blocking. Grok loads project rules only in a trusted folder; its run.sh passes `--trust`.
- Antigravity's path rules take a path or a directory; whether a pattern like `.env.*` matches as a glob is not documented: try one denied read after copying.
