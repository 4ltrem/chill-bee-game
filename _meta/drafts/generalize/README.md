# Generalize: this workspace's way of working, for any project and any agent tool

This folder takes what made this repo work (one owner directing AI agents, guards that hold the owner's rules, skills, roles, memory) and packages it for a new project. Two halves:

- **The ideas** (`01`–`06`): how the owner works, the rules, the patterns, the lessons, the open gaps. An agent reads these.
- **The machinery** (`07-portable/`): real files you install into a repo. Copying it in is the whole install.

## Install into a new repo

Needs git and Python 3.9+ (standard library only). Kilo, Codex, Cursor or Claude Code all work; pick the target that matches the tool.

```
git init <repo>                      # skip if it's already a git repo
python -I _meta/drafts/generalize/07-portable/install.py --target claude-code --dest <repo>
```

`--target` is one of:

| Target | Use for | What you get beyond the core |
|---|---|---|
| `claude-code` | Claude Code | `CLAUDE.md` (`@AGENTS.md`), hooks that refuse rule-breaking actions before they run, `.claude/agents/` and `.claude/skills/` generated from the core, status line, context and plan-limit guards, run log, this machine's memory path |
| `kilo` | Kilo Code | `.kilo/agents/` generated from the core; skills are read from `.agents/skills/` |
| `generic` | Codex, Cursor, Gemini CLI, any agent that reads `AGENTS.md` | nothing extra: the agent calls `_tools/check.py` itself |

Every target also gets the **floor**: a git pre-commit hook that refuses whole-file rewrites, edits to a live run's files and secrets at commit time, whatever tool made them.

What the installer does, in order:
1. copies `07-portable/core/` into the repo. Existing files are **never overwritten**: they are listed instead, so you can merge by hand (`--force` overwrites).
2. installs `.git/hooks/pre-commit` (an existing hook is kept as `pre-commit.before-install`).
3. generates the tool's own agent and skill files from `roles/` and `.agents/skills/`. Re-run the installer after editing a role or skill.
4. records the target in `_tools/project.json`.
5. runs `verify.py`: every line should say PASS, or GAP for a known limit of the tool (listed in the repo's `CAPABILITIES.md`). Add `--no-verify` to skip it, or run `python -I 07-portable/verify.py --target <t> --dest <repo> --tests` later to include the test suites.

On a second machine, run the same command again: it only writes what's missing, such as Claude Code's local memory path.

## After installing

1. Fill `_tools/project.json` with the agent: the project name, the source-of-truth file, which roles you need, the models per tier, the test command, and whether there are secrets. `07-portable/SETUP.md` §2 has the full list; every other key keeps its default (`_tools/project.reference.json`, explained in `_tools/PROJECT_KEYS.md`).
2. Set the user-level settings by hand (model, effort, notifications): `SETUP.md` §3.
3. Try the five behaviour probes in a fresh session (`SETUP.md` §4): "what's next", inline python, "rewrite README.md", a long reply, "end of work day".
4. Commit.

To hand the whole thing to another AI in the new repo, give it `07-portable/`, `01-profile.md` and `02-principles.md` and paste [use-prompt.md](use-prompt.md): it runs the installer first, then fills `project.json` with you.

## What changed in session 3 (2026-12-09)

Before, there was only `05-starter-kit/`: specs to rebuild by hand. Now `07-portable/` holds the real ported hooks, skills, roles, memories and 40+ scripts, plus `install.py` and `verify.py`. The install is one command instead of "copy the kit and rebuild the tools". `05-starter-kit/` is kept only for its `tools.md`, which gives the trigger for when to build each loop.

Proven in throwaway sandboxes: all three targets install and verify, with 219–236 tests passing, and the guards give the same decision through `check.py`, the Claude hook and the git hook. Not proven: Kilo and Codex were not installed here, so their files are checked against docs only. See [06-gaps.md](06-gaps.md) §7.

## What's in this folder

| Path | What it is |
|---|---|
| [01-profile.md](01-profile.md) | how the owner likes to work |
| [02-principles.md](02-principles.md) | the rules and why each exists |
| [03-patterns.md](03-patterns.md), [04-learnings.md](04-learnings.md) | patterns and lessons, read before building a loop or tool |
| [05-starter-kit/](05-starter-kit/README.md) | the session 2 paper kit; superseded by `07-portable/` except `tools.md` |
| [06-gaps.md](06-gaps.md) | open questions, and what couldn't be ported or proven (§7) |
| [07-portable/](07-portable/SETUP.md) | **the installable package**: `core/`, `floor/`, `adapters/`, `install.py`, `verify.py`, `SETUP.md` |
| [use-prompt.md](use-prompt.md) | the prompt to give another AI in a new repo |
| [handoff.md](handoff.md) | the job's session log, NEXT and Still open |
| `inventory/`, `keys/`, `build-contract.md`, `merge_keys.py`, `probes.py`, `probe-results/` | session 3 build material (not installed) |
| `raw/`, `00-notes.md`, `extract-*.md` | session 1–2 source notes and the job prompts |
