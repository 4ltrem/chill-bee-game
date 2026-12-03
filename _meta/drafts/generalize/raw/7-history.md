# 7 - Git history: when process ideas arrived and were replaced

Source: `git log` on `main`, 582 commits, 2026-10-14 to 2026-12-02. Game content, GDD prose, game code and audio commits were skipped unless they carried a process change.

## Timeline

| date | commit | process idea | added/changed/retired | replaced by (if any) |
|---|---|---|---|---|
| 2026-10-14 | d59e10f | GDD first draft and a multi-agent design review | added | - |
| 2026-10-20 | 9a44fe1 | QA/Build agent and agent role fixes in the GDD | changed | - |
| 2026-10-26 | ad152f7 | Second multi-agent design review of the GDD | added | - |
| 2026-10-26 | 8c25351 | Suggested model per agent (Opus/Sonnet/Haiku by task type) | added | - |
| 2026-10-26 | 66b756a | Per-agent token estimates from measured runs | added | - |
| 2026-10-26 | 4af8e88 | ICM restructure: `proposals/`, AGENTS.md entry file, CONTEXT.md contracts, `links.py` | added | - |
| 2026-10-26 | 44d6344 | Agent roster and token budget moved out of the GDD; Gerard and Terry added | changed | - |
| 2026-10-26 | 616c0c0 | Agent run log: runs tagged pre-ICM / post-ICM | added | - |
| 2026-11-01 | 7ebb922 | Content crew (`generate.py`: Ruth, William, Clara), end-of-day routine, run logging, Martin hires Clara and Ruth | added | - |
| 2026-11-01 | 7139f12 | Docs gate: generated sections, commit gate (`consistency.py`), Doris the doc auditor | added | - |
| 2026-11-03 | 13d1c26 | Lessons from Prototype 0: Patricia runs Quinn's tests before handing back; Bob renders; owners fix, orchestrator only small fixes; Rework tally | added | Fixes rule changed again 11-23 (L54) |
| 2026-11-03 | d42874d | Run log moves to `agent-runs.csv`; orchestrator and plan usage logged per run | changed | - |
| 2026-11-04 | 5070503 | Build process on milestone branches (`milestone/<version>`), contract check in the gate, parallel start, snapshot checks | added | Dropped 11-21 (d3b3b5c) |
| 2026-11-04 | cec51db | Pipeline cost cuts: godot_run, build, mutate, contact_sheet tools | added | - |
| 2026-11-05 | a1df106 | Budget guard: PreToolUse hook blocks new agents at 80% of 5-hour window / 90% of week | added | Same day, c9a3667 (see below) |
| 2026-11-05 | c9a3667 | `budget_guard.py` per agent and week pace (deny at 95%); Rex the Script Runner (Haiku) hired | changed / added | Average-cost basis d8cefc8 (11-08) |
| 2026-11-05 | 897daa3 | Style loop: `style_check.py`, `style_loop.py`, Vera the style critic, `compare_page.py` | added | - |
| 2026-11-05 | ad2d4c5 | Design Votes page: comparisons merged into one page (from `_templates/ab-compare`) | added | - |
| 2026-11-05 | 877baf2 | Learnings file put on the backlog (D92-D93) | added | Learnings file seeded 11-08 (3bb2012) |
| 2026-11-05 | 61d6b45 | Decision page "Still open" taken from highest decision ID, not last folder | changed | - |
| 2026-11-05 | 6fec9b2 | Unit suite at raised game speed (CB_TIME_SCALE) | added | Fast-tests checkpoints 11-28 |
| 2026-11-06 | 7c29298 | Faster QA: mutate --since, Quinn/Rex split, edit-lines rule for every agent | changed | - |
| 2026-11-06 | 57fc3c4 | One-folder rule: worktrees only for parallel work | added | Replaced by one branch 11-21 |
| 2026-11-07 | e5a2a0b | M3 goal agent: `goal_agent.py` (scan, gaps, priority_score, loop) | added | - |
| 2026-11-07 | 111062a | goal_agent crash recorded as failed; `--accept GOAL --note` for manual fixes | changed | - |
| 2026-11-08 | 3bb2012 | Loop fixes: one code owner per fix round, scope check, mutation baseline, `checkpoint.py` (WIP commit on milestone/*), learnings file L1-L14 | added / changed | Fix owner rule rewritten 11-23 (7d78a1b, L54) |
| 2026-11-08 | b9f9347 | Quinn's briefs no longer run tests; goal_agent's own checks do | changed | - |
| 2026-11-08 | 6959925 | GOAL_AGENT.md compares goal_agent.py with Claude Code's /goal | added | - |
| 2026-11-08 | 00d0c83 | Critic check on main: Clara catches three known errors (critic_check) | added | - |
| 2026-11-08 | fe23e98 | Learnings L17-L24 recorded | added | - |
| 2026-11-09 | 756ab90 | goal_agent: style rows only for files the step changed; build calls capped at 30 turns | changed | - |
| 2026-11-10 | f34430e | mutate.py copies `_tools/` and `content/` beside the game copy (L35) | changed | - |
| 2026-11-17 | 51b775d | Test and render settings passed as CLI flags, not `VAR=` prefixes (L25) | changed | - |
| 2026-11-17 | 8011388 | Godot path found per machine (`godot_path.py`, L26) | added | - |
| 2026-11-17 | ff131dc | `voice_check.py` runs T5/T2 by script before Clara each round | added | - |
| 2026-11-18 | 221e34c | Oscar the operator (Sonnet main session via `claude --agent operator`); dream skill; operator analysis (main session ~83% of logged tokens) | added | Retired 11-23 (667ed4b) |
| 2026-11-21 | adc0cc0 | Live view (`live.py`, `watch.py`, side pane); status and end_of_day tools; Rex-only hook | added | - |
| 2026-11-21 | d3b3b5c | One branch: work on main, milestone branches dropped; `commit_main.py` retired | retired | - |
| 2026-11-21 | aa5618e | goal_agent scan reads each test's newest result across `--only` logs (L43, L44) | changed | - |
| 2026-11-22 | 5ce4cc6 | guard_shell rule 8: refuse recursive delete of folders holding junctions/symlinks (L45) | added | - |
| 2026-11-22 | 16e131a | Gate catches a top-level file missing from README or AGENTS.md maps (L46) | changed | - |
| 2026-11-22 | 5fdec1b | Game programming patterns guide (`game/PATTERNS.md`) for Patricia, Bob, Quinn, Gerard | added | - |
| 2026-11-23 | f9695e0 | Context guard hook warns main session at 50% and 75% of the window | added | - |
| 2026-11-23 | 667ed4b | Oscar retired; `/next` skill; Session flow rules in AGENTS.md (L55) | retired / added | `/next` skill (Session flow) |
| 2026-11-23 | 13a3135 | Goal runs faster: parse gate, own tests first, code map and recipes in briefs (L53) | changed | - |
| 2026-11-23 | 7d78a1b | Fix rounds follow the owner the replies name (L54) | changed | - |
| 2026-11-23 | 504c1d6 | A change with no agent to brief is recorded as built, not crashed (L56) | changed | - |
| 2026-11-24 | 01f617e | Planner skill route in AGENTS.md (from 11-23 commits) | added | - |
| 2026-11-26 | 9547163 | `model_snap.py`: shoot a scene to a square PNG for upgrade icons (L58) | added | - |
| 2026-11-28 | 92dc0e0 | Fast tests CP1: test_registry check and pre-commit (L59), mutate --tests/--budget | added | - |
| 2026-11-28 | 2a790b9 | Fast tests CP2: godot_run timing, shards, `--changed`, time scale on every suite | added | - |
| 2026-11-28 | 691cf97 | Fast tests CP4: windowed suites and shots at x6 (play 142 s to 29 s) | changed | - |
| 2026-11-28 | cc77630 | Learnings shelf (`_meta/learnings/`, L01-L61) and skills/AGENTS.md wired to it | added | Learnings file (3bb2012) superseded |
| 2026-11-29 | c2287d4 | goal_agent L62: bare `# goal` mark counts only if git blame dates it after the spec's first commit | changed | - |
| 2026-11-29 | 51d169c | Goal scan can't close a run with set-asides (L63) | changed | - |
| 2026-12-01 | a2f4a15 | spec_lint WARNs on size/speed change with no named quantity (L64) | added | - |
| 2026-12-01 | b08aaf6 | goal_agent drops set-aside `t_probe_` tests a goal doesn't name (L65) | changed | - |
| 2026-12-01 | 515712e | `sfx_cuts.py`: audio cut rounds with Design Votes (SFX rounds 1-7) | added | - |
| 2026-12-02 | 694fb0e | Generalize extract-prompt draft (this work) | added | - |

## Superseded ideas

| idea | lived from-to | replaced by | why (commit message, plus learning ID) |
|---|---|---|---|
| Milestone branches (`milestone/<version>`, checkpoint commits, merge on designer play-test) | 2026-11-04 to 2026-11-21 | One branch on main; tags mark shipped states | d3b3b5c: "One branch: work on main, drop milestone branches (designer, branch review A)". Commit 57fc3c4 (one-folder rule) had already moved worktrees to parallel work only. |
| One-folder rule (worktrees only for parallel work) | 2026-11-06 to 2026-11-21 | One branch on main | Superseded in the same change as the branch drop (d3b3b5c). |
| Operator "Oscar" (Sonnet main session started with `claude --agent operator`) | 2026-11-18 to 2026-11-23 | `/next` skill plus Session flow rules in AGENTS.md; context guard hook | 667ed4b: "Session flow C2: Oscar retired, /next skill, Session flow rules in AGENTS.md (L55)". The operator analysis (221e34c) had found the main session at about 83% of logged tokens. |
| `commit_main.py` and its memory | 2026-11-21 (added in adc0cc0) to 2026-11-21 | Commit on the current branch via checkpoint.py | d3b3b5c: "commit_main.py and its memory retired (nothing left to commit around)". |
| Budget guard PreToolUse hook (block at 80% of 5-hour window or 90% of week) | 2026-11-05 (a1df106) to 2026-11-05 | budget_guard.py: per agent, week pace, deny at 95% | c9a3667 same day; a1df106 message: "After an agent run hit the 5-hour limit mid-task". Average-cost basis added d8cefc8 (2026-11-08). |
| Learnings file `_meta/learnings.md` (L1-L14, seeded 11-08) | 2026-11-08 to 2026-11-28 | Learnings shelf `_meta/learnings/` (one record per break, L01-L61) | cc77630 "learnings shelf (L01-L61)". Earliest records at 11-08 (3bb2012 "learnings file"). Exact move commit not checked. |
| Patricia runs Quinn's tests before handing back (goal and fix loop) | 2026-11-03 to 2026-11-08 | goal_agent's own checks run tests; Quinn's briefs no longer run tests | b9f9347: "goal_agent: Quinn's briefs no longer run tests; the goal agent's checks do". 13d1c26 had introduced the Patricia step. |
| Fix rounds to alternate Patricia/Bob | 2026-11-08 (3bb2012) to 2026-11-23 | Fix rounds follow the owner the replies name | 7d78a1b: "L54: fix rounds follow the owner the replies name". 3bb2012 introduced one owner per round. |
| Checkpoint commits as WIP on milestone/* | 2026-11-08 to 2026-11-21 | Checkpoint on main | d3b3b5c (checkpoint.py commits on the current branch). |
| Agent run log `agent-runs.md` (table) | 2026-10-26 to 2026-11-03 | `agent-runs.csv` with orchestrator and plan usage per run | d42874d: "Run log moves to agent-runs.csv; the orchestrator and plan usage are logged with every run". |
| `_templates/ab-compare` page template | 2026-11-05 (until 897daa3) | `_tools/compare_page.py` (byte-identical output) | 897daa3: "_templates/ab-compare moved into _tools/compare_page.py". |
| Env-var prefixes (`VAR=x cmd`) for test and render settings | to 2026-11-17 | CLI flags | 51b775d: "Pass test/render settings as CLI flags, not VAR= shell prefixes" (L25 per 221e34c). |
| Steps built on milestone branches with a contract-first Patricia step | 2026-11-04 (5070503) to 2026-11-21 | goal_agent item-by-item build on main | Dropped with the branch change above; the contract check stayed in the gate. |
| Goal marks trusted as written | to 2026-11-29 | Marks counted only if git blame dates them after the spec's first commit | c2287d4 "goal_agent L62" (old specs' test lines skipped). |
| Full-suite re-run per fix round (slow QA) | 2026-11-05 to 2026-11-28 | Fast tests: shards, `--changed`, time scale x6, test registry | 92dc0e0 and 2a790b9 (fast tests CP1-CP2). |

## Skipped

- Game content, GDD prose, balance and progression commits (2026-10-14 to 2026-11-03 and later): only process-relevant ones kept.
- Goal item commits (`0.1.4 goal C1...`, `0.2 goal H...`, `0.3.x goal ...`, `T.x` fix commits): they show the goal loop running, not a process change. Counted only the state commits and the L-numbered fixes.
- Milestone-branch merges (f426b6c, 88e65cd, 82c900d, 6e22681, 1f07c88) and version tags: kept as one-line notes, not timeline rows.
- Decision-log and decision-page commits (D-numbering, page layout): only the "Decision IDs follow time" renumber (fd153fa) and the "Still open" fix (61d6b45) kept.
- SFX / audio round commits (2026-12-01 and 2026-12-02): kept one row for the audio cut loop; the individual rounds and Design Votes versions (v33-v42) skipped.
- Doc-audit tuning and end-of-day session commits, unless they named a learning or a new tool.
- Exact commit for the learnings-file-to-shelf move was not traced (no separate commit found); the row uses cc77630.
- Arrival dates from `git log --diff-filter=A` for `_tools/operator` (no file at that path; operator lived under `operator/`), `_tools/ui_shots.py` and `_tools/godot_run.py` were not checked (the Bash hook blocked those paths in this session).
