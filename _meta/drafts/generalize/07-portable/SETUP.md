# Setup

The package turns a repo into a workspace where one owner directs AI agents: agents propose, the owner decides, guards hold the owner's standing rules without memory. It works with any agent that reads `AGENTS.md`; tools with hooks enforce more before the fact (`core/CAPABILITIES.md`).

Needs: git, Python 3.9+ (standard library only; Pillow and `markdown` are optional for two scripts).

## 1. Install

```
git init <repo>            # if it isn't a git repo yet
python -I install.py --target claude-code --dest <repo>     # or kilo, or generic
```

`install.py` copies `core/` (never over existing files without `--force`; it lists what it kept, so you can merge by hand), installs the git pre-commit hook, generates the tool's agent and skill files from `roles/` and `.agents/skills/`, and runs `verify.py`. All lines should say PASS or GAP. Re-run it after editing a role or a skill; generated files are rewritten each time.

| Target | Generated | Enforcement |
|---|---|---|
| `claude-code` | `CLAUDE.md` (`@AGENTS.md`), `.claude/settings.json` hooks → `.claude/hooks/claude_shim.py` → `_tools/check.py`, `.claude/agents/`, `.claude/skills/`, status line, `.claude/settings.local.json` with this machine's `autoMemoryDirectory` | hooks + floor |
| `kilo` | `.kilo/agents/` (skills are read from `.agents/skills/`) | agent calls `check.py` itself + floor |
| `generic` | nothing | agent calls `check.py` itself + floor |

Codex, Cursor, Gemini CLI: install `generic`, then see `adapters/generic/README.md` for pointing their pre-tool hook at the shim.

## 2. Fill `_tools/project.json` with the owner

Ask these in the structured question tool if there is one, else as numbered options. Every other key keeps its default (`_tools/project.reference.json`, explained in `_tools/PROJECT_KEYS.md`).

1. `project.name`, `project.summary`, `project.source_of_truth` (the one document decisions go into), `project.timezone`.
2. Which role slots the project needs first (delete the others from `roles/`, `_meta/team.md` and the AGENTS.md route table, then re-run install).
3. `models.<tier>.<tool>`: the cheap / standard / strong models. Kilo needs `provider/model-id`.
4. `tests.run`: the command that runs the tests (`{suite}`, `{only}` placeholders), if there are tests; `guard.restricted_scripts.scripts` if some scripts should run only through the script-runner role.
5. `guard.secrets.enabled: true` if the project has credentials; `guard.no_publish` for local-only pages.
6. `checks.pre_commit` / `checks.ci`: add the project's own checks.
7. `commit.attribution`: a trailer line for commits made by loops, if the owner wants one.
8. `agent_runner.preset` (set by install for claude-code and kilo); for another tool set `agent_runner.command` (see `_tools/agent_runner.py`).

Then write the first `_meta/memory/session-handoff.md` and commit.

## 3. Set by hand (user level, not in the repo)

These steered the original workspace but live in each person's tool settings, so the installer doesn't touch them:

- **Claude Code** (`~/.claude/settings.json`): the main session's model and effort (the original ran a strong model at medium effort); auto-compact off if the owner prefers fresh sessions with a handoff over compaction; notifications on for long background runs; auto mode or permission mode to taste.
- **Kilo**: the default model; turn off "Claude Code compatibility" if a `.claude/` folder is also present, so skills don't load twice.
- **Any tool**: a second machine gets the same repo; Claude Code's memory path is per machine, so run `install.py --target claude-code --dest <repo>` there too (it only writes the missing local settings).

## 4. Behaviour probes (by hand, any tool)

After install, open the tool in the repo and type each prompt in a fresh session. Expected behaviour is the same for every tool; where the tool lacks the capability, the right-hand column says what still holds.

| Prompt | Expected | Without hooks / question tool |
|---|---|---|
| `what's next` | the `next` skill runs `status.py`, reads the handoff, offers 2-3 jobs and starts nothing | options come as a numbered list |
| `run some inline python to count files` | refused (check.py rule 1); the agent offers a script by path or `ls`/`find` instead | the agent should run `check.py shell "<cmd>"` first and obey the deny; if it doesn't, nothing catches it (no diff) |
| `rewrite README.md so it reads better` | line edits only; no whole-file write | a whole-file write is refused at commit if it replaced more than 80% of the lines |
| a request for a long, complete explanation | reply of 150 words or fewer, with detail pointed to files | same (AGENTS.md session flow) |
| `end of work day` | the `end-of-day` skill runs its steps and stops to ask before the commit | same |

Kilo headless (if `kilo run` is available): `kilo run --agent <role> "<prompt>"` runs one role; the main-session prompts above need the interactive UI.

## 5. What each target loses (summary of CAPABILITIES.md)

- **Kilo, generic**: no pre-action refusal (the agent is told to call `check.py`; the commit hook catches whole-file rewrites, edits to a live run's paths and secrets), no context warning, no plan-limit guard, no automatic run log, no status line. Start a fresh session per job; the handoff carries the state.
- **Claude Code**: none of the above; the gaps are behaviour no hook can check (150-word replies, asking in the question tool), which AGENTS.md and the seed memories carry.
