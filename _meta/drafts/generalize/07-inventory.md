# 07 - Machinery inventory and capability matrix (session 3, step 1)

Step 1 of [extract-tools-prompt.md](extract-tools-prompt.md). Nothing is ported yet: the prompt's checkpoint (verdict counts and uncertain rows, answered by the designer) comes first. Rows per group, with file:line citations, are in:

- [raw/8-machinery-hooks-harness.md](raw/8-machinery-hooks-harness.md): harness, skills, hooks, status line, the 8 guard rules
- [raw/8-machinery-agents.md](raw/8-machinery-agents.md): 15 agents + the agent template, proposed neutral role format
- [raw/8-machinery-session-tools.md](raw/8-machinery-session-tools.md): session, memory and doc tools, live pane
- [raw/8-machinery-loops.md](raw/8-machinery-loops.md): loop scripts, checkers, the one agent-runner seam
- [raw/8-machinery-memory.md](raw/8-machinery-memory.md): 45 memory files

Seven Sonnet readers, read-only, 2026-12-08. Files over ~800 lines (goal_agent, test_generate, test_goal_agent) and `icm-architect/` references were skimmed, not read in full; their verdicts are marked uncertain.

## Verdict counts

| Group | port | port + config | template | drop | rows |
|---|---|---|---|---|---|
| Harness + skills | 2 | 3 | 4 | 3 | 12 |
| Agents | 0 | 4 | 4 | 8 | 16 |
| Hooks + status | 0 | 4 | 4 | 0 | 8 |
| Session + memory tools | 3 | 12 | 1 | 1 | 17 |
| Loops | 4 | 11 | 11 | 1 | 27 |
| **Total** | **9** | **34** | **24** | **13** | **80** |

Memories (45): behaviour 14, behaviour + guard-backed 5, guard-backed 2, project fact 24.

Layer split of the 67 kept rows: Claude-only adapter = `settings.json`, `CLAUDE.md`, `budget_guard`, `log_subagent`, `log_session`, `statusline`, `export_session`, `session_digest`, `run_cost`, the transcript half of `runlog`, `live.tool_line`, `live-pane/`. Floor-capable = `links`, `consistency`, `sync_docs --check`, `spec_lint --staged`, the `end_of_day` staged guard, `test_registry`, `contract_check`, guard rule 6. Everything else is core.

### Drop list (one line each)

- Agents: audiophile, builder, compliance-officer, gameplay-architect, modeler, programmer, progression-tree-expert, qa-build-engineer: game or regulatory domain; the critic and maker shapes survive in `roles/`.
- `~/.claude/settings.json`, `~/.claude/skills/synced/`, `.claude/settings.local.json`: user or machine level; `SETUP.md` and `install.py` cover them.
- `md_to_pdf.py` (Windows Edge path), `audit_data.py` (one-off course report).
- Not inventoried row by row, game only: `build.py`, `compose_variant.py`, `gear_train.py`, `godot_path.py`, `journal_csv.py`, `model_shots.py`, `model_snap.py`, `pick_match.py`, `sfx_cuts.py` + `sfx_recipes*.json`, `snap_recipes.json`, `window_shot.ps1`, `test_sfx_cuts.py`, `test_shot_tools.py` (Godot export, prop variants, audio cuts, window shots). `godot_run.py` and `ui_shots.py` are kit templates (`test_run.py`, `render_moments.py` in [05-starter-kit/tools.md](05-starter-kit/tools.md)), not read this session.

## Findings that shape the port

1. **One agent seam.** Every loop launches agents through `generate.run_agent` (`generate.py:133-176`, `claude -p --agent ... --output-format stream-json`). A `runner` interface (`run(role, prompt, tools, max_turns) -> (text, usage)`) with one adapter per CLI (`claude -p`, `kilo run --format json`, `codex exec --json`) makes every loop tool-neutral; the tests already mock it.
2. **The guard is already nearly neutral.** `guard_shell.decide(tool, inp, repo, agent)` returns a reason or None; only `main()` reads Claude hook JSON. `check.py` = `decide` over a neutral action; the Claude shim = `main`. All rules fail open today.
3. **The floor catches less than the hooks.** On a staged diff only rule 6 (run-owned folders) is checkable as it is; rule 2 only as a heuristic. Rules 1, 3, 4, 5, 7, 8 exist only at tool time. A floor gains new, different checks instead: committed scripts with `python -c`, absolute machine paths, files outside the maps (`consistency.py`), broken links.
4. **Usage and cost machinery is Claude-plan only.** `budget_guard`, `log_*`, `statusline`, `context_guard`'s measure and `run_cost` read Claude transcripts or plan `rate_limits`. Kilo documents no status line, memory or usage feed.
5. **Docstring drift:** `guard_shell.py` header says five rules, it has eight; `checkpoint.py` hard-codes a commit trailer.

## Capability matrix

Researched 2026-12-08 (one Sonnet reader; sources at the end). Cursor's docs now redirect to another vendor's site, so its column is second-hand; Codex is the verified third tool. Gemini CLI not researched.

| Need | Claude Code | Kilo Code | Codex CLI | Cursor (unverified) |
|---|---|---|---|---|
| Always-loaded instructions | `CLAUDE.md`; reads AGENTS.md only via `@AGENTS.md` | `AGENTS.md` native; CLAUDE.md not auto-loaded; `.kilo/rules/` | `AGENTS.md` (+ `AGENTS.override.md`) per directory, 32 KiB cap | `.cursor/rules/`; AGENTS.md reported |
| Skills | `.claude/skills/` | `.agents/skills/` (default), `.kilo/skills/`; `.claude/skills/` only with compatibility on | `.agents/skills/` up to repo root | `.agents/skills/`, `.cursor/skills/` |
| Subagents | `.claude/agents/*.md` (name, description, tools, model) | `.kilo/agents/*.md` (description, mode, model as provider/id, permission map, steps) | `.codex/agents/*.toml` (name, description, developer_instructions, model) | `.cursor/agents/*.md` |
| Pre-action hooks (block) | `PreToolUse` in settings.json, JSON stdin, deny via JSON or exit 2 | no command hooks; TS plugin `tool.execute.before` can throw; `permission` deny rules | `PreToolUse` in `.codex/hooks.json` (trusted projects; approve with `/hooks`), shell + apply_patch, deny via JSON or exit 2 | `.cursor/hooks.json` `beforeShellExecution`/`preToolUse`, `permission: deny`, exit 2, `failClosed` option |
| Post-action hooks | `PostToolUse`, `Stop`, `SubagentStop`, `UserPromptSubmit` | plugin `tool.execute.after`, `session.idle` | `PostToolUse`, `Stop`, `SubagentStop` | `afterShellExecution`, `afterFileEdit`, `stop` |
| Status line | `statusLine` command | cannot (not documented) | not verified | not verified |
| Structured questions | AskUserQuestion | cannot (not documented) → numbered options | not verified → numbered options | not verified |
| Memory | auto memory, `autoMemoryDirectory` | cannot; durable facts in AGENTS.md | a `memories` feature exists; location not verified | not verified |
| Headless run | `claude -p`, `--output-format json/stream-json`, `--agent`, `--allowedTools`, `--max-turns` | `kilo run`, `--format json`, `--agent`, `--auto` | `codex exec`, `--json`, `--sandbox`, `--output-schema` | `cursor-agent -p`, `--output-format json` |
| Permissions | `permissions.allow/ask/deny` | `permission` allow/ask/deny in `kilo.jsonc` (file name differs across pages) | `sandbox_mode`, `approval_policy`, execpolicy `.rules` | `.cursor/cli.json` |

What this decides:
- `AGENTS.md` + `.agents/skills/` is the shared core for Kilo, Codex and Cursor; Claude Code needs `CLAUDE.md` = `@AGENTS.md` and skills copied or linked into `.claude/skills/`.
- Roles are generated four ways (`.claude/agents/*.md`, `.kilo/agents/*.md`, `.codex/agents/*.toml`, `.cursor/agents/*.md`); model tiers map per tool.
- Hooks: Claude Code, Codex and Cursor can all call `check.py` through a JSON shim each (different stdin/stdout fields). Kilo can only via a TS plugin or deny rules; otherwise the floor.
- Memory: only Claude Code loads a memory folder; everyone else must be told by `AGENTS.md` to read `_meta/memory/MEMORY.md` first.

Sources (fetched 2026-12-08): kilo.ai/docs/getting-started/migrating, /customize/skills, /customize/custom-subagents, /automate/extending/plugins, /code-with-ai/platforms/cli-reference, kilo.ai/articles/claude-code-to-kilo-code-migration-guide; learn.chatgpt.com/docs/hooks, /build-skills, /agent-configuration/agents-md.md, /agent-configuration/subagents.md, /non-interactive-mode.md (redirects from developers.openai.com/codex); docs.grok.com/build/agents-window/hooks (redirect target of cursor.com/docs/hooks). Claude Code column from the reader's knowledge and this repo's own settings.

## Uncertain rows (for the checkpoint)

1. **Kilo enforcement:** the prompt says "no hooks", but a Kilo TS plugin (`tool.execute.before`) can call `check.py`. Plugin shim, or floor + deny rules only?
2. **Third and fourth adapters:** Codex (hooks, agents as TOML) verified; Cursor docs second-hand. Add `adapters/codex/` now, Cursor later?
3. **Usage machinery** (`budget_guard`, `log_subagent`, `log_session`, `statusline`, `run_cost`, `export_session`, `session_digest`): ship as Claude-only adapter extras, or leave out of the package?
4. **Big loops** (`goal_agent.py` 2701 lines, `style_loop.py`): port the engine with the runner seam (needs a full read and split from Godot parts), or ship only `generate.py` + `critic_check.py` and leave the rest as kit specs?
5. **Godot-shaped checks** (`test_registry`, `contract_check`, `code_map`, `mutate`, `godot_run`, `ui_shots`): ship emptied templates, or leave as specs?
6. **Borderline memories:** seed "rewrite the handoff when a job ends", "no commit or export unprompted; checkpoint commits allowed", "all tunables in config"; merge `prefer-bash` + `no-select-string`; keep `rex-runs-scripts` as "one runner role"?
7. **Session-flow preferences** ("≤150 words", main session on the strongest model): seed memories or a `project.json` block?
8. **Optional dependencies:** `contact_sheet.py`, `shot_diff.py` need Pillow; ship as optional?
9. **Not read in full:** `icm-architect` references/templates (grep found no domain text), `goal_agent.py`, `test_generate.py` l.755-1300, `.githooks/pre-commit`.
