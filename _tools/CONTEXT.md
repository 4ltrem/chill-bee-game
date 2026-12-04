# _tools - the workspace scripts

Run them with `python -I _tools/<name>.py` (except `contact_sheet.py`, which needs Pillow: run without `-I`).

| Area | Script | What it does |
|---|---|---|
| Docs | `links.py` | checks every link and input path |
| Docs | `index.py` | rebuilds `_index.md` (`--decisions` prints the ledger) |
| Docs | `sync_docs.py` | writes the docs' generated sections |
| Docs | `consistency.py` | checks docs against code, and that README.md and AGENTS.md map every top-level tracked file and folder (run by the `.githooks/pre-commit` gate) |
| Docs | `doc_audit.py` | runs Doris on the day's changes |
| Content loop | `generate.py` | runs the content loop |
| Content loop | `voice_check.py` | checks the mechanical voice rules (T5 cited GDD sections, T2 Glossary terms from the GDD and `voice_terms.json`) before Clara; `generate.py` runs it each round |
| Content loop | `critic_check.py` | checks Clara against the known-bad drafts in `fixtures/` |
| Content loop | `test_generate.py` | tests the tools with fake agents |
| Style loop | `style_check.py` | measures the script rules of `STYLE_GUIDE.md` |
| Style loop | `style_loop.py` | runs the visual style loop (Bob → `style_check.py` + Vera → Bob) |
| Style loop | `style_critic_check.py` | checks both evaluators against `fixtures/style/` |
| Votes | `compare_page.py` | builds the A/B comparison and vote pages: `add game/reports/votes/design-votes.html game/reports/votes/design-votes.html ...` adds a section to the one local Design Votes page, shots and audio linked as `/f/<repo path>` (`--inline` keeps the old artifact output; `--relink-audio` relinks old audio sources) (`add --versions` for a versions vote; `add --audio` for a sound vote: a player per file; `--audio-images` puts each file's waveform SVG above its player); tests in `test_compare_page.py` |
| Votes | `votes_server.py` | serves the local Design Votes page at http://127.0.0.1:8765/ (this machine only; `--port`; run in the background) with repo files under `/f/`, and saves each vote as the designer clicks into `game/reports/votes/design-votes-db/votes/<id>.json` (`:` stored as `%3A`); "read my votes" reads those mirror files by the section's prefix; tests in `test_votes_server.py` |
| Audio | `sfx_cuts.py` | measures sound files with ffmpeg (`analyze`: loudness envelope, onsets, silences, loop seams, waveform SVGs, `report.md`) and renders the audition cuts of a recipe file (`render _tools/sfx_recipes.json`: trims, slices, tempo, rate, gain, fades, loops, as lettered OGGs with `notes.json` for `compare_page.py add --audio`); tests in `test_sfx_cuts.py` |
| Votes | `model_shots.py` | renders a prop's variants and builds their vote page |
| Votes | `model_snap.py` | shoots any scene in a dummy scene (farm camera angle and light, fitted, transparent or flat background) to a square PNG, with `--set`/`--call` for an upgrade's state and `--fit` for a part; `--recipe upgrades` writes the upgrade icons to `game/assets/icons/upgrades/` (Rex runs it) |
| Votes | `gear_train.py` | generates the Centrifuge Gearing gear train (Gear1 under the crank, the rest on a ring concentric with the lid, unique tooth counts) into a centrifuge variant; refuses overhangs and overlaps |
| Votes | `compose_variant.py` | builds a new round's variant from seen ones (graft, drop, material, move on node paths), no agent; Milo only for new shapes |
| Votes | `pick_match.py` | renders a live prop beside the designer's picked variant (one load, `model_shots.gd --scenes`) and has Vera judge only the match; goal_agent runs it on every spec item naming a pick (`--no-agent` renders only) |
| Votes | `ui_shots.py` | shoots the same UI moments (`game/tests/ui_compare_shots.gd`) in several worktrees for a versions vote |
| Shots | `window_shot.ps1` | screenshots one running window (default the Windows build) into `game/reports/playtest-0.3.2/` for play-test notes |
| Godot | `godot_run.py` | runs the Godot test suites and prints a short summary (`--set KEY=VALUE` passes config overrides after `--`, as `ui_shots.py` does; only unit reads them, so `--set` with another suite is refused); `--time-scale 6` on every suite and shot run but snapshot; `--shards N` runs unit in N processes plus one `--fixed-fps 60` shard for `FIXED_FPS_TESTS`, and merges one log; `--changed [REF]` runs only the tests the changed files impact; `--fixed-fps N`; prints the 10 slowest tests and SLOW warnings, writes `test-times.json`; the `style` suite shoots `style_shots.gd`, and shot folders take `x<scale>` |
| Godot | `test_registry.py` | checks every `func t_` in the test files is in `run_tests.gd`'s list and every listed name has a function (L59; pre-commit gate) |
| Godot | `shot_diff.py` | compares two shot folders (mean pixel difference per PNG, `--limit 2`); proves an x6 shot run matches x1 |
| Tests | `py_tests.py` | runs every `_tools/test_*.py` in parallel, one process each (`--only a,b`, `--selftest`); use it instead of running test files one by one |
| Godot | `build.py` | exports and zips a version |
| Godot | `mutate.py` | proves tests catch named mutations; a catch by a test already red unmutated (one baseline run) or by a script error is BROKEN; `--tests A,B` keeps only mutations expecting those tests, `--budget S` marks the ones not started in S seconds SKIPPED (exit 0) |
| Godot | `godot_path.py` | finds the Godot binary for the scripts: `GODOT` env var, else the copy unpacked in the repo folder (gitignored), else the desktop's `C:\Users\mtrem\Desktop\` copy; alone it prints the path in use, with arguments it runs Godot with them (Bob's renders, so no agent or permission rule names a machine's path) |
| Godot | `checkpoint.py` | commits work in progress on `main` with the last unit run's counts in the message; refused on a detached HEAD or during a goal run |
| Git | `rename_paths.py` | moves folders by a `old<TAB>new` map (`git mv`), then rewrites only the old-path strings in text files (dry run first); the naming review's tool, 2026-11-21 |
| Godot | `code_map.py` | prints what each script offers (signals, public functions, config read, nodes found or created, tr() keys) and where each scene node sits; `--for A,B` slices it to those names; flags node names used twice that a script looks up. Read-only, for briefs |
| Godot | `contract_check.py` | checks that every node a script looks up exists in the scenes, and that every signal a script emits is connected somewhere (scripts, scenes or tests; L52) (pre-commit gate) |
| Godot | `contact_sheet.py` | tiles a shot set into one image |
| Goal agent | `goal_agent.py` | M3: finds a spec's missing goals, scores and orders them (`priority_score()`), and builds them with Patricia, Bob and Quinn (`--plan`, `--dry-run`); fix rounds go to one code owner each and a `scope` check lists files changed outside that owner's folder; each change's test-impact list (`--impact GOAL`) briefs Quinn beside the build and adds the windowed suites it reaches to that step's check, and a finished run runs the full suite (L39); a round runs `--only` the goal's own and last-failed tests (L40) plus the tests its changed files impact (L42: cached test index, logged per round, `--changed` prints it), with no full unit gate per step: the run's end runs every suite once (or reuses a fresh green `all` run); a failing test the step wrote, or a code owner blaming tests/, sends the next round to Quinn; a `(designer)` row with no visual value stops as a plain question (L42); a red test not the goal's own is rerun once before a fix round (flaky), a fix round's unvoted visual number stops for a vote, a network error is retried once then pauses (L40); `--goal A,B` builds a list and skips done goals; blackboard in `game/reports/goal/`; a mutation check with `SKIPPED (budget)` reruns only those names in the same step, up to 3 tries (L69); a step held only because nothing moved is committed as `- Resumed:` when its saved `pending-work.json` entry still matches on disk (L69) |
| A7 | `md_to_pdf.py` | turns a Markdown document into a print-ready A4 PDF with headless Edge and counts its pages (`--min-pages 20` for the audit); writes the `.html` and `.pdf` beside the source |
| A7 | `audit_data.py` | computes the A7 audit's numbers (per version, per day, per week, goal runs, mutation catch rate) from git, the run log, learnings and goal boards, and draws its SVG charts into `_meta/drafts/a7/` (`data.md`, `data/`, `charts/`) |
| A7 | `run_cost.py` | prices transcripts (a run folder, a session's `.jsonl`, or a Claude Code project folder) in US dollars at API list prices per model and token type; `--csv` writes the rows (`_meta/drafts/a7/data/run-cost.csv`, `session-cost.csv`) |
| Goal agent | `spec_lint.py` | lints a spec: FAIL on a Quinn line naming several items, WARN on keyword ties, REVIEW pairs where one item restricts a view another asserts, or covers the screen while another shows something timed (L52) (`--item N` after a play-test edit; `--staged` in the pre-commit gate; goal_agent refuses a build on FAIL) |
| Records | `session_digest.py` | prints an exported session's designer messages and quiz answers, each after the question it answers, for logging decisions after the fact (`--out` writes a gitignored `digest.txt` beside the transcript) |
| Goal agent | `spec_factcheck.py` | fact-checks a spec's sentences about how the game behaves today (one Doris call) into `game/reports/goal/<version>/factcheck.md`; goal_agent refuses a build run unless it matches the spec's text and every row is TRUE or NEW (L52; `--no-agent` prints the claims only) |
| Goal agent | `test_goal_agent.py` | tests the reasoning layer on `fixtures/goal/` and the loop with fake agents |
| Usage | `runlog.py` | keeps the run log (`_meta/agent-runs.csv`) and calibrates usage |
| Usage | `log_subagent.py`, `log_session.py` | SubagentStop and Stop hooks that log subagents and the orchestrator |
| Usage | `context_guard.py` | PostToolUse and UserPromptSubmit hook: warns once per threshold (50%, 75% of the window) as the context fills, so the main session rewrites the handoff and the designer runs /clear |
| Usage | `statusline.py` | saves plan-usage readings and shows what runs now (from `live.py`) |
| Live view | `live.py` | records what runs now (agents and the scripts' own steps: suites with pass/fail counts, checks, commits, renders) in `_meta/usage/live.json`, each start, end, note and tool call in `live.log`, and each agent's stream in `live/` (all local); a loop's tag passes to child scripts by `CHILLBEE_LIVE_TAG` |
| Live view | `watch.py` | follows `live.log` in a terminal split, one line per event (`--once` prints and exits) |
| Live view | `live-pane/` | the Claude Code side pane (a mod) on the same files; load with `claude --plugin-dir _tools/live-pane`, reopen with `/live` |
| Status | `status.py` | branch and sync, uncommitted work, last commits, goal runs, newest test run, open STOPs, next decision ID, usage, what runs now (`/status`; `--markdown` for the handoff) |
| Usage | `budget_guard.py` | PreToolUse hook on Agent/Workflow: blocks a new agent when its average logged cost (`budget_guard.py --costs` lists them) would take the 5-hour window past 95%, at 95% of the week, or (heavy agents: 10% or more on average, today general-purpose and Workflow) when the week runs 10 points ahead of pace |
| Rules | `guard_shell.py` | PreToolUse hook on Bash/PowerShell/Write/Edit/Artifact: refuses inline interpreter code, in-place and whole-file rewrites, `cd`/absolute repo paths, writes outside the repo, any votes page published as an artifact (the one Design Votes page is local), and the Godot test/build/mutation/shot scripts outside Rex's shell (L21) |
| End of day | `export_session.py`, `decision_page.py` | serve the end-of-day routine |
| End of day | `end_of_day.py` | the routine's mechanical steps: `prep` (setup check, export, sync_docs, next decision ID), `checks` (page rebuild, checks, staged-path guard) |
