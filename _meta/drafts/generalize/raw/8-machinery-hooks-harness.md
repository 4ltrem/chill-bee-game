# Machinery inventory: harness, skills, hooks and status (session 3, step 1)

Readers: two Sonnet subagents, read-only. Harness + skills read in full except `icm-architect/` (SKILL.md and README in full; references, templates and scripts skimmed and grepped). Hooks group read in full.

## Harness and skills

| path | what it does | reads / writes | domain names | Claude Code-specific | verdict | layer |
|---|---|---|---|---|---|---|
| `.claude/settings.json` | status line, allowlist, 6 hook groups | points at 5 `_tools/` scripts | `godot_path.py --path game*` (l.17-18) | all: `statusLine`, `$CLAUDE_PROJECT_DIR` (no fallback in hooks, `:-.` in status line), matchers `Agent\|Workflow`, `Artifact` | template | adapter claude-code |
| `.claude/settings.local.json` (gitignored) | `autoMemoryDirectory` (absolute machine path) + broad read allowlist | - | machine path | `autoMemoryDirectory`; `Bash(python -I - *)` allows stdin Python | drop; `install.py` writes an equivalent | adapter claude-code |
| `~/.claude/settings.json` | model opus, effortLevel medium, update channel, theme, notifications; no hooks or secrets | - | - | all | drop (user level) → SETUP.md | - |
| `~/.claude/skills/synced/` | 15 account-synced Anthropic skills + manifest | - | - | all | drop (not ours) | - |
| `CLAUDE.md` | `@AGENTS.md` | - | - | `@` import | port | adapter claude-code |
| `AGENTS.md` Session flow | one job per session via /next; wait on notices; scripts to the runner; ≤150 words; rewrite handoff; /clear on context warning; decisions in the question tool | W handoff | Opus, Rex, godot_run etc. | "Opus main session", /next, /clear, AskUserQuestion | template | core |
| skills/dream | memory consolidation: sync gate, 3 readers, Add/Change/Prune proposal, apply approved | R decisions, git log, memory; W `_meta/drafts/dream/`, memory | game name, two machines | "three Sonnet subagents", auto-memory, Edit | port + config | core |
| skills/end-of-day | export, decisions D<n>, decision page + publish, doc audit, checks, commit | W `_meta/sessions/`, commit | game name, Doris, Toronto TZ, fixed artifact URL (l.50), release tags | Artifact publish (l.48-51), autoMemoryDirectory (l.20), transcript export, Co-Authored-By | template (steps 0,2,5,6 general; 1,3 adapter) | core + adapter step |
| skills/icm-architect (26 files) | third-party MIT skill, already Agent Skills format | target workspace | none found (grep) | none | port as is | core |
| skills/next | status.py + handoff NEXT/Still open → 2-3 jobs in the question tool | R status, handoff | owners (Patricia, Rex) | AskUserQuestion | port + config | core |
| skills/status | status.py + ≤3 lines | R status | handoff path | none | port + config | core |
| skills/planner | 7-step plan file for a fresh session | W `_meta/drafts/<v>/plan-*.md` | game vs tooling scope, goal_agent, Rex, Martin, `--time-scale 6` | AskUserQuestion, `[[memory]]` links, /clear | template | core |

### Hooks in `.claude/settings.json`

1. PreToolUse `Agent|Workflow` → `budget_guard.py` (15 s)
2. PreToolUse `Bash|PowerShell|Write|Edit|Artifact` → `guard_shell.py` (10 s)
3. SubagentStop → `log_subagent.py` (30 s)
4. Stop → `log_session.py` (30 s)
5. PostToolUse `*` → `context_guard.py --window 1000000`
6. UserPromptSubmit → same
Permissions: `allow` only (tool tests and checks, godot_run, godot_path). No deny/ask.

## Hooks and status scripts

| path | what it does | domain names | Claude Code-specific | verdict | layer |
|---|---|---|---|---|---|
| guard_shell.py | 8 rules (below); `decide(tool, inp, repo, agent)` returns reason or None | `game/*` run-owned paths, `_meta/memory/` exemption, `_meta/drafts/`, votes paths, runner script list, `script-runner`/`qa-build-engineer`, `CHILLBEE_HEADLESS`, L21/L45 | stdin `tool_name/tool_input/agent_type`; tool names; `hookSpecificOutput.permissionDecision` | port + config (decide → `check(action)`, main → shim) | core rules, adapter shim, floor partial |
| context_guard.py | warn once at 50/75% of window | handoff path, `CHILLBEE_HEADLESS` | transcript JSONL `message.usage`; `additionalContext` | port + config; measure function per adapter | core logic, adapter measure |
| budget_guard.py | deny agent launch near plan limits; per-type cost; weekly pace; override file | `COST` by roster type, `WEEK_RESET` Toronto | Claude plan `rate_limits` via status line readings | template (Claude only) | adapter |
| log_subagent.py | one run-log row per subagent | `.claude/agents/`, `post-ICM` | transcript layout, `.meta.json` | template (Claude only) | adapter |
| log_session.py | one row per main session | `CHILLBEE_HEADLESS` | Stop event, transcript | template (Claude only) | adapter |
| runlog.py | CSV schema + upsert; transcript parser; `--calibrate` | `_meta/agent-runs.csv` | `~/.claude/projects`, `/usage` | port + config (CSV) / adapter (parser) | core + adapter |
| statusline.py | model, 5h/week %, live runs; saves readings | `_meta/usage/` | stdin `rate_limits.*` | template (Claude only) | adapter |
| status.py | git, uncommitted by folder, goal runs, newest test run, STOPs, next D-ID, usage, live | nearly all paths, Godot log format | reads `readings.jsonl` only | port + config | core |

### guard_shell.py rules

All rules **fail open** (`main` wrapped in `try/except: return 0`; `OSError` = not matched).

| # | Refuses | Reason cited | Floor on a staged diff? |
|---|---|---|---|
| 1 | inline interpreter code (`-c`/`-e`, heredoc, pipe into interpreter) | none | no (command time); a floor can scan committed scripts for `python -c` instead |
| 2 | whole-file rewrites: `sed -i`, redirect/tee/Set-Content onto an existing file, Write onto an existing file (except memory dir) | team rule 5 | weak heuristic only |
| 3 | leading `cd` and absolute repo paths | repo-only memory | no |
| 4 | Write/Edit outside the repo (except `/.claude/plans/`) | drafts-folder memory | n/a |
| 5 | publishing a vote-page file as a new artifact | dated 12/4 | no |
| 6 | edits to run-owned folders while a goal-run lock is under 12 h old | dated 11/8 | yes, pre-commit only (lock is local) |
| 7 | runner scripts from any agent but the script runner | L21 | no (agent identity) |
| 8 | recursive delete through a folder holding links | L45 | no |

Header docstring says "five rules"; there are 8.

### context_guard.py

Thresholds `(50, 75)`, `--at` override; window hard-coded 1,000,000 (no per-model lookup); usage = last assistant call's input + cache tokens; state `_meta/usage/context-guard.json` by session; skips subagents and headless; fail open.

## Uncertain rows

- icm-architect: references and templates only skimmed; its `scripts/links.py` may diverge from `_tools/links.py`.
- end-of-day commit step and one-branch rule are repo policy: project.json or floor?
- dream's sync gate assumes two git-synced machines.
- Session flow "≤150 words" and "Opus main session" are owner preferences: config block or seed memory?
- budget_guard, log_*, statusline, context_guard depend on token data Kilo may not expose.
- `.githooks/pre-commit` not inventoried by the readers; the floor builds on it.
