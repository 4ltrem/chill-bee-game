# Plan: merge the desktop's origin/main into 0.4 main

status: done 12/13 (merge 4a95e8a, pushed; full suite `_runs/20261213-192818` unit 441/449 = 6 crate red by design + 2 journal fixed `-194137`; build 0.4.0 Windows; shots `game/reports/builds/merge-0.4/ui/`)

## Goal and done
Bring the desktop's 65 commits (`HEAD..origin/main`, tip 2578b67, merge base f9fc03c = the 12/11 merge) into this machine's main (05f1a20 and later) with one implementation of every 0.3.6 item, 0.4 intact. Done = merge commit, `contract_check` + `links.py` pass, Rex `godot_run.py all --time-scale 6 --shards 4` green except the known x6 flakes (crate flight, toast, gear, patch timing; flake-diagnosis.md), then push.

## What the desktop has that this machine lacks (none of these commit messages are in HEAD)
- Its own 0.3.6 goal run (12/8, T.1, T3.1, T9.1, T10.1, T11.1 ...): the same spec items this machine built separately, so several tests exist twice (add/add: `test_fork_icon.gd`, `test_helpers_20.gd`, `test_helpers_21.gd`).
- Spigot Flow multi-jar (Gerard 6910793 decided, GDD apply 28606a1, design + balance proposals): **pour rounds** in `centrifuge.gd` (`_begin_round`, `_round_jars`; this machine's HEAD has none), `test_spigot_levels.gd`, `spigot_levels.tscn`.
- 0.3.6 nozzle depth pick b (e946998: SpigotJar z 1.9, SpigotLevel1..3 z 0.9), lid tween fix (4a62a41, `lid_motion.gd`), T6 unique PourStream names (4b01b2a, `jar_flight.gd`, `test_pour.gd`).
- 0.3.7 picks promoted by Bob (27ebbf7: jar_crate = t1-r2-c, jar_crate_t2/t3, truck windshield) + variant folders; spec 0.3.7.
- Desktop sync 5987846: votes (bee legs r1-r3, truck level5 r1-r2, windshield r3, previews), memory, agent-runs; 0.3.6 C11 style runs; 12/13 agent-runs row.
- 0.3.6 play-test notes (4e2177c), draft reviews (3384f35), generalize session 3 (68f3b9a).

## The 26 conflicts (first attempt 12/13, aborted)
| File | Decision found so far |
|---|---|
| game/scripts/centrifuge.gd | keep both: 0.4 `_advance_motor` + desktop's pour-rounds doc comment above `_advance_bottling` (the pour-rounds body auto-merged: check it runs with the 0.4 motor and Overflow buffer) |
| game/scripts/uncap_fork.gd | take 0.4 (HEAD): its `_collect_head` already loops every mesh, first material wins (the desktop fix) |
| game/tests/run_tests.gd (3 hunks), test_delivery.gd (2), test_helpers_12.gd, test_helpers_21.gd, test_helpers_20.gd (add/add, 4), test_fork_icon.gd (add/add), mutations.json | same 0.3.6 tests written twice: keep one name set per spec item (prefer the one whose tests pass on the merged code; keep every 0.4 test); `extends` chain: HEAD ends at test_devbuttons.gd, desktop at test_spigot_levels.gd, so chain both |
| game/specs/0.3.6-after-final-polish.md (2) | union: desktop's added items (pour rounds) + this machine's closed-run lines |
| game/reports/goal/0.3.6/* (blackboard 18 hunks, gaps 33, briefs, factcheck, calls/pass json), game/reports/goal/ledger.json | history of two runs: keep HEAD (the run the designer closed 12/12, e7c21d8) and save origin's copies as `game/reports/goal/0.3.6-desktop/` |
| _tools/guard_shell.py (1) | union of rules (desktop e946998 allows `>>` onto blackboards; HEAD has rule 9 from L75) |
| game/reports/votes/design-votes.html (2) | regenerate: take HEAD, then `compare_page.py add` the desktop's missing sections, or take origin and re-add Long Fork r1 + Deep Frame zoom size; the votes db merges cleanly |
| _meta/memory/session-handoff.md (3), proposals/design/_index.md (1) | handoff: HEAD then append the desktop's NEXT items; _index: union rows |

72 incoming game files in all (scripts: centrifuge, default_config.tres, game_config.gd, jar_flight, lid_motion, main.gd, shop_ui, uncap_fork; scenes: centrifuge.tscn, jar_crate*.tscn, spigot_levels.tscn, truck.tscn; ~15 test files; variant folders). Auto-merged files still need a read: `main.gd`, `game_config.gd`/`default_config.tres` (new keys on both sides), `centrifuge.tscn` and `truck.tscn` (0.4 node audit rows 7, 10-12 touch them).

## How it runs
1. Fresh session; `git stash` the local CRLF noise (agent-runs, project.godot version "0.4.0" from the play-test build, 0.4 gaps.json); `git merge origin/main`.
2. Resolve per the table, game code first; for each twice-built 0.3.6 item, read both tests and the spec line ([[source-before-spec-item]]).
3. `python -I _tools/links.py`, pre-commit checks; Rex: `start`, then `all --time-scale 6 --shards 4`; failures to their owner (two rounds max, [[diagnose-before-third-round]]).
4. Fresh shots (`ui_shots.py`) of the spigot/pour and crate after the merge ([[look-before-done]]); rebuild 0.4.0 Windows for the play-test.
5. Commit the merge, push (this machine was 103+ ahead).
