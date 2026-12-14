# Inventory: harness, hooks, usage tooling

Group: settings files, CLAUDE.md/AGENTS.md, guard and logging scripts. All scripts are stdlib-only Python.

## Table

| path | what it does | reads / writes | domain names hard-coded | Claude Code-specific parts | depends on | verdict | layer |
|---|---|---|---|---|---|---|---|
| `.claude/settings.json` | Project settings: status line, 9 permission allows, 5 hook wirings (see section 2) | reads nothing; runs the scripts below | `_tools/*.py` names, `godot_path.py --path game*`, `godot_run.py`, `test_generate.py`, `test_goal_agent.py`, `consistency.py`, `links.py` | Whole file is Claude Code schema: `hooks`, `statusLine`, `permissions`, `$CLAUDE_PROJECT_DIR`, matchers `Agent\|Workflow`, `Bash\|PowerShell\|Write\|Edit\|Artifact`, events PreToolUse/SubagentStop/Stop/PostToolUse/UserPromptSubmit | the 8 scripts | template (shape general, command list is this project's) | adapter (Claude Code); the hook rules themselves get floor equivalents |
| `.claude/settings.local.json` | Per-machine: `autoMemoryDirectory` plus broad allow list (read-only git/shell, `python -I _tools/*`, `python -I -`, Read/Grep/Glob) | none | absolute `C:/Users/mtrem/Desktop/MAIGD/_meta/memory`; `Bash(cd /c/Users/mtrem/Desktop/MAIGD)`; `_tools/` | Claude Code permission syntax; `autoMemoryDirectory` | gitignored, per machine | drop (machine-specific; ship a documented example in the adapter) | adapter |
| `~/.claude/settings.json` (user level) | Describe only: `model: opus`, `modelSettings` effort for `claude-opus-5-5` = medium, `autoUpdatesChannel: latest`, `tui: default`, `theme: auto`, `autoCompactEnabled: false`, push/input notifications on. No hooks, no permissions. | n/a | none | all Claude Code user prefs | n/a | drop (user prefs, not project; do not copy) | n/a |
| `~/.claude/skills/synced/` | Not user-authored. One account-sync bucket folder (uuid_uuid) with `manifest.json` (+ a Syncthing-style `sync-conflict` copy) and Anthropic's built-in skills: built-in-browser, chrome-browser, computer-use, deep-research, docs, docx, google-workspace, import-memory, morning, pdf, pptx, skill-creator, xlsx. Surfaces as `anthropic-skills:*`. | n/a | none | Claude account skill sync | n/a | drop | n/a |
| `CLAUDE.md` | One line `@AGENTS.md` (import) | reads AGENTS.md | none | `@file` import syntax | AGENTS.md | port (it is already the adapter: a pointer file; clone as `.cursorrules`/etc pointer if needed) | adapter |
| `AGENTS.md` | Workspace map, route-by-task table, the one rule, Session flow | read by agents | game name, GDD/STYLE_GUIDE/UI_DESIGN etc, all agent names (Gerard, Terry, Connie, William, Clara, Andrew, Ruth, Patricia, Bob, Quinn, Milo, Rex, Martin, Doris, Vera), `proposals/ content/ audio/ research/ game/`, skills `next/planner/end-of-day`, `.claude/agents/`, `/next`, `/clear` | Session flow: "Opus main session", `AskUserQuestion`, `/next`, `/clear`, background notices re-invoke session, `.claude/agents/`, `.claude/skills/`, "cheap-model subagent" | many project files | template (map + routing shape general; session flow general with Claude names to neutralise: "Opus main session", AskUserQuestion = "the question tool", /clear = "start a fresh session") | core (body) + adapter (tool names) |
| `_tools/guard_shell.py` | PreToolUse hook, 8 refusal rules (section 1); also `--allow-quinn-probes N` CLI | reads hook JSON on stdin, repo files (`_meta/usage/goal-run.lock`, `quinn-probes.allow`); writes `_meta/usage/quinn-probes.allow` via CLI | `DESIGN_VOTES` artifact URL, `game/reports/votes/design-votes.html`, `votes_server.py`, `compare_page.py`, `game/scripts|scenes|materials|tests|specs`, `goal-run.lock`, `CHILLBEE_HEADLESS`, `_meta/memory/`, `_meta/drafts/<version>/`, `game/reports/_runs/`, scripts `godot_run build mutate ui_shots model_shots model_snap`, agent types `script-runner`, `qa-build-engineer`, `.claude/worktrees/`, `.claude/plans/`, `team.md rule 5`, L21/L45 refs, Godot junction | stdin JSON `tool_name`, `tool_input`, `agent_type`; output `hookSpecificOutput.permissionDecision=deny`; tool names Bash/PowerShell/Write/Edit/Artifact; `EnterWorktree`; Agent tool `subagent_type` in messages | none external | port + config (generic engine: regex rules 1,2,3,4,8; rules 5,6,7 and constants move to `_tools/project.json`: protected_paths, run_lock, restricted_scripts+allowed_agent, votes_page) | core (`decide(tool, inp, repo, agent)`) + adapter shim (`main()` stdin/stdout JSON) + floor (rules 2 partially, 6, see below) |
| `_tools/context_guard.py` | Warns main session at 50% and 75% context use once each, via additionalContext telling it to rewrite handoff and /clear | reads hook JSON, transcript JSONL (via runlog.calls); r/w `_meta/usage/context-guard.json` | `_meta/memory/session-handoff.md`, `CHILLBEE_HEADLESS`, `--window 1000000` (wired value), "designer" | stdin JSON `session_id`, `transcript_path`, `hook_event_name`, `agent_id`; transcript JSONL `type=assistant`, `message.usage`; output `hookSpecificOutput.additionalContext` for PostToolUse and UserPromptSubmit; /clear | runlog.py | port + config (handoff path, thresholds, window) | core (threshold logic `decide`) + adapter (transcript parse + hook JSON). Other tools: no equivalent, drop or manual |
| `_tools/budget_guard.py` | PreToolUse on Agent/Workflow: denies launches when 5h/weekly plan usage plus agent's avg cost exceeds caps or week pace; `--allow-for`, `--pace`, `--costs` CLI | reads `_meta/usage/readings.jsonl`, `override.json`, `pace.json`, `_meta/agent-runs.csv`; writes override.json, pace.json | agent type cost table (qa-build-engineer, programmer, builder, modeler, style-critic, content-critic, writer, doc-auditor, hiring-manager, research-assistant, gameplay-architect, compliance-officer, audiophile, script-runner, Explore, web-fetch, Workflow), `WEEK_RESET` date (Toronto), `agent-runs.csv` "Patricia (programmer)" naming, `BUDGET_GUARD_*` env | hook JSON `tool_name`, `tool_input.subagent_type`; tool names Agent/Workflow; readings come from statusline `rate_limits.five_hour/seven_day` (Claude plan only); permissionDecision deny + systemMessage | statusline.py readings; runlog csv (written by log_subagent) | port + config (cost table, caps, reset date to project.json; whole file is Claude-plan-specific in input) | adapter (needs Claude `rate_limits`); pure `decide()` = core but useless elsewhere |
| `_tools/log_subagent.py` | SubagentStop hook: upserts a subagent run row (tokens, tools, duration, orchestrator tokens, usage %) | reads hook JSON, subagent transcript JSONL + `.meta.json`, main session transcript, `.claude/agents/<type>.md`, readings.jsonl; writes agent-runs.csv (+ agent-runs.md through sync_docs) | `Subagent runs` table, `.claude/agents/`, description regex `^description: Name,`, `post-ICM` phase, CHILLBEE naming | SubagentStop stdin `agent_type`, `agent_transcript_path`; transcript JSONL layout, `subagents/agent-*.jsonl` folder layout, `.meta.json` | runlog.py, sync_docs.py | port + config (agents dir, table/phase names) but Claude-transcript-only | adapter |
| `_tools/log_session.py` | Stop hook: one Orchestrator row per session with tokens and usage % | reads hook JSON, transcript; writes agent-runs.csv | `Orchestrator` table, "main session", `CHILLBEE_HEADLESS`, `post-ICM` | Stop stdin `transcript_path`, `agent_id`; transcript JSONL | runlog.py | port + config; Claude-transcript-only | adapter |
| `_tools/runlog.py` | Library + CLI for the run log CSV (`upsert`, `usage_at`, `calls`, `orchestrator`, `calibrate`) | r/w `_meta/agent-runs.csv`; reads `_meta/usage/readings.jsonl`, `~/.claude/projects/*/<id>.jsonl` | `_meta/agent-runs.csv`, `_meta/usage/`, columns (five_hour, seven_day, orch_*), calls `sync_docs.sync` to `_meta/agent-runs.md`, "generate.py, critic_check.py, doc_audit.py" | transcript JSONL (`message.usage`, `timestamp`), `~/.claude/projects` layout, subagents folder layout, plan-usage % | sync_docs.py | port + config (paths); parser = adapter | core (CSV upsert/calibrate) + adapter (transcript parser) |
| `_tools/statusline.py` | Status line: prints model, 5h/week usage and running agents; appends readings to readings.jsonl | reads status JSON; writes `_meta/usage/readings.jsonl`; reads live.json via `live.py` | `_meta/usage/`, `live.py` "goal 0.1.4 C5 Patricia Bob unit" strings | statusLine stdin JSON: `rate_limits.five_hour/seven_day.used_percentage/resets_at`, `model.display_name`, `session_id` | live.py, readings consumers (budget_guard, runlog) | port + config; Claude-only | adapter |
| `_tools/status.py` | Prints workspace status (branch/sync, uncommitted by folder, last commits, goal runs, newest test run, STOPs, next decision ID, usage, running) ; `--markdown` | reads git, `game/reports/goal/*/blackboard.md`, `game/reports/_runs/`, `_meta/memory/session-handoff.md`, `_meta/sessions/*/decisions.md`, readings.jsonl, live.py | `game/reports/goal`, `game/reports/_runs`, `session-handoff.md`, `**STOP` lines, `D<n>` decision IDs, folder names game/_meta/_tools/content/proposals | none directly (usage reading is Claude-sourced; used by /status skill) | live.py, git | port + config (the git/branch/uncommitted/commits part is general; goal runs, tests, STOP, decisions parts = config of paths or drop) | core |

## 1. Rules per guard/hook

### guard_shell.py (PreToolUse; fails open on any exception in `main()`, including unreadable stdin)
1. no-inline-python: `python -c`, `node -e`, code heredoc/pipe into interpreter. Pre-action only (command text).
2. edit-lines-only: `sed -i`/`perl -i`, `>`/`>>`/`tee`/`Set-Content`/`Add-Content`/`Out-File` onto an existing repo file; Write over an existing file except `_meta/memory/`. Pre-action only for the intent, but floor can approximate: a staged diff that rewrites most of a file (e.g. large rewrite ratio) is the observable effect. Weak.
3. repo-only (Bash part): no leading `cd` into repo, no absolute repo paths. Pre-action only (a permission-prompt ergonomic rule; nothing to check in a diff).
4. drafts-folder: Write/Edit outside the repo refused, except `.claude/plans/`. Pre-action only (outside repo is invisible to git). Floor: none; can check that new untracked files are not in `temp/`.
5. one Design Votes page: Artifact publish of `game/reports/(votes|variants)/` refused unless asset. Pre-action only (publishing is not in the diff). Floor: none.
6. goal-run-owns-game: while `_meta/usage/goal-run.lock` is fresh (<12h) no Write/Edit in `game/scripts|scenes|materials|tests|specs` unless `CHILLBEE_HEADLESS=1`. Floor-checkable: pre-commit refuses staged changes under those paths while the lock exists and env not set (and commit author/trailer check). Best floor candidate.
7. rex-runs-scripts: restricted scripts run only when `agent_type == script-runner` (Quinn exception via fresh `quinn-probes.allow` with `--only`, no `all`). Pre-action only; depends on `agent_type` which only Claude Code supplies. Generic form: "restricted scripts only via a given wrapper/env var".
8. link-delete: recursive delete (`git worktree remove`, `rm -r`, `Remove-Item -Recurse`, `rmdir /s`) of a folder holding a junction/symlink. Pre-action only (the damage is a delete; floor can only check later that tracked files did not vanish: a pre-commit "mass deletion" check).

### context_guard.py (PostToolUse, UserPromptSubmit)
Rules: warn once at 50% and at 75% of window (skip subagents, headless). Fails open (exits 0, stderr). Advisory only, not a gate; no floor form (no transcript elsewhere).

### budget_guard.py (PreToolUse Agent|Workflow)
1. Deny if 5h usage + avg agent cost > 95.
2. Deny every agent if weekly >= 95.
3. Deny heavy agents (cost >= 10) if weekly > pace + slack (10), unless `pace off`.
4. Warn at 5h >= 65.
5. Allow if no reading or reading older than 60 min; override file lets all through.
Fails open: no reading, unreadable stdin, no override parse. Pre-action only (Claude plan data; no floor form).

### log_subagent.py (SubagentStop), log_session.py (Stop)
No rules, logging only. Fail open (exit 0, stderr warning). No floor form.

## 2. Wiring and permissions

### settings.json hooks
| event | matcher | command | timeout |
|---|---|---|---|
| PreToolUse | `Agent\|Workflow` | `python -I "$CLAUDE_PROJECT_DIR/_tools/budget_guard.py"` | 15 |
| PreToolUse | `Bash\|PowerShell\|Write\|Edit\|Artifact` | `python -I "$CLAUDE_PROJECT_DIR/_tools/guard_shell.py"` | 10 |
| SubagentStop | (none) | `.../log_subagent.py` | 30 |
| Stop | (none) | `.../log_session.py` | 30 |
| PostToolUse | `*` | `.../context_guard.py --window 1000000` | 10 |
| UserPromptSubmit | (none) | `.../context_guard.py --window 1000000` | 10 |
Also `statusLine`: `python -I "${CLAUDE_PROJECT_DIR:-.}/_tools/statusline.py"`. Window 1000000 is model-specific (machine/model choice).

### Permissions (settings.json, shared)
- Allow, repo check scripts (Bash): `python -I _tools/links.py`, `test_generate.py`, `consistency.py`, `test_goal_agent.py`, each bare and with ` *`.
- Allow, Godot runner: `Bash(python -I _tools/godot_run.py *)`.
- Allow, Godot path helper: `Bash(python -I _tools/godot_path.py --path game*)` and the PowerShell twin.
- No deny entries, no ask entries.

### Permissions (settings.local.json, machine-specific)
- `autoMemoryDirectory` absolute Windows path (machine-specific).
- Allow, shell read-only: `ls *`, `grep *`, `cat *`, `sed -n *`, `awk *`, `head *`, `tail *`, `wc *`, `echo *`.
- Allow, git read-only: `git status*`, `git log*`, `git diff*`, `git show*`.
- Allow, scripts: `python -I _tools/*`, `python -I -`, `python -I - *` (stdin python; conflicts with guard rule 1 in spirit).
- Allow, `cd` absolute repo path (machine-specific; also now refused by guard rule 3).
- Allow, tools: `Read`, `Grep`, `Glob`.
- No deny entries.
Machine-specific: whole `settings.local.json`, the Windows/Git-Bash paths, PowerShell entry, `WEEK_RESET` time zone in budget_guard, `--window 1000000`.

## 3. Uncertain rows
- guard_shell.py: port + config vs split. Rules 1-4,8 are universal; 5-7 are game/process rules. Judgement: ship the engine with rules 1-4,8 default-on and 5-7 data-driven from project.json.
- guard_shell.py rule 7 depends on `agent_type` (Claude Code only); generic form needs an env var wrapper.
- budget_guard.py / log_subagent.py / log_session.py / statusline.py: Claude-plan and transcript-only. Marked adapter, could just be dropped from the generic package (cost tracking is optional extra).
- runlog.py: CSV upsert/calibrate generic, transcript parser Claude-only; split judgement.
- context_guard.py: logic generic, but only Claude can give a context figure; port as adapter-optional.
- status.py: mixed; git facts general, goal/test/STOP/decision parts project conventions.
- AGENTS.md: template vs port; map is project-specific but the format is the cross-tool standard.
- settings.local.json: drop vs adapter example (contains the useful allow list shape).
- settings.json: template; the allow list is project-specific, hook wiring shape is the adapter.
