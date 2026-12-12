# Setup

The folder is laid out like a repo: `core/` (every agent tool), `floor/` (the commit-time checks), `adapters/` (one per agent tool; generated, never hand-edited per role). `install.py` copies and generates; `verify.py` proves the result.

Needs: Python 3.10+ and git on the PATH. Everything is standard-library Python except the optional image tools in `_tools/optional/` (Pillow).

## Install (any target)

```
python -I install.py --target <claude-code | kilo | codex | generic> --dest <your repo>
```

It copies `core/`, installs `.githooks/pre-commit` and runs `git config core.hooksPath .githooks` (and `git init` if the folder is not a repo yet), adds the local-only paths to `.gitignore`, sets `agent_tool` in `_tools/project.json`, generates the adapter, then runs `verify.py`. Existing files are kept unless `--force`; `_tools/project.json` and `_meta/memory/` are never overwritten. After you add or change a role: `python -I install.py --regenerate --dest <repo>`.

## Per target

### Claude Code

- Generated: `CLAUDE.md` (`@AGENTS.md`), `.claude/settings.json` (hooks → `_tools/hook_shim.py` → `check.py`; context warning on PostToolUse and UserPromptSubmit), `.claude/settings.local.json` (`autoMemoryDirectory` with this machine's path; gitignored), `.claude/agents/` from `roles/`, `.claude/skills/` from `.agents/skills/`.
- `--extras`: usage logging (`runlog`, `log_subagent`, `log_session`), the plan budget gate (`budget_guard`), the status line, transcript export and pricing, the live pane. Claude plan data only. Refit `budget_guard.COST` from your own run log.
- Set by hand in `~/.claude/settings.json` (user level, not in the repo): the main model (the owner's main session runs on the heavy tier, `session.main_model_tier`), effort level, notification settings, and auto-accept or permission mode as you like.
- Run `/hooks` once to confirm the three hooks loaded.

### Kilo Code

- Generated: `.kilo/agents/` from `roles/` (capabilities → a permission map; `model` only if `models.kilo` is filled, as `provider/id`), `.kilo/plugin/guard.ts` (calls `hook_shim.py --tool kilo` before each tool call; throws on deny), `kilo.jsonc` with deny rules for the same shell patterns.
- Kilo reads `AGENTS.md` and `.agents/skills/` natively. It has no memory folder: `AGENTS.md` tells the agent to read `_meta/memory/MEMORY.md` first.
- Set by hand: your provider and default model in `~/.config/kilo/`. Make sure plugins are enabled (not `KILO_PURE=1`).
- Not caught in Kilo: the context warning (no context reading); see `CAPABILITIES.md`.

### Codex CLI

- Generated: `.codex/agents/*.toml` from `roles/`, `.codex/hooks.json` (PreToolUse, PostToolUse, UserPromptSubmit → `hook_shim.py --tool codex`).
- Set by hand: mark the project trusted (project hooks load only then) and approve the hooks with `/hooks`; your model and `approval_policy` in `~/.codex/config.toml`.

### Generic (any agent that reads AGENTS.md)

- Core and floor only. Read `adapters/generic/README.md` for what is lost without hooks; the floor still refuses inline code in committed scripts, whole-file rewrites of long files, and edits to run-owned paths while a build run is live.
- Loops that start agents save each prompt under `reports/_runs/prompts/` for you to run by hand (`agent_tool: "generic"`).

## Fill `_tools/project.json` with the owner (day one)

| Key | What to fill |
|---|---|
| `project.name`, `project.owner`, `project.source_of_truth` | the project's name, how to call the owner, the spec file |
| `session.reply_words`, `session.main_model_tier` | reply length cap (default 150) and the main session's tier |
| `models.<tool>` | the model id per tier for your agent tool |
| `roles` | a persona name per role, if the owner wants names |
| `paths` | the content, research, specs and reports folders; the votes page |
| `guard.run_owned`, `guard.runner_scripts` | folders a build run owns while its lock exists; scripts only the script-runner may run (leave empty outside Claude Code, see CAPABILITIES.md) |
| `context.window` | the main model's context window in tokens |
| `checks.pre_commit`, `checks.ci` | add the project's own fast checks (`templates/test_registry.py`, `templates/contract_check.py` once filled) |
| `docs.maps`, `docs.generated`, `docs.index_folders` | the map tables, files with generated sections, shelves that get an `_index.md` |
| `commit.trailer`, `commit.version_file`, `commit.version_regex` | the attribution line, where the version number lives |
| `tests.command`, `tests.log_glob` | the project's test runner (prints `PASS name` / `FAIL name` and `---- N passed, M failed`) |
| `loops.*` | the roles each loop uses; `loops.style.render_command` and `gate_command` before the visual loop can run |

Then fill the templates you need in `_tools/templates/` (each says what to put where) and write the first `SPEC.md` with the owner.

## Check it

```
python -I verify.py --target <target> --dest <repo>
python -I <repo>/_tools/py_tests.py
```
