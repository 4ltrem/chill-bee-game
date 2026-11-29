---
id: L53
title: "L53 · 0.3.1 goal steps took 30-60 min, about 10% of it agent work"
description: "0.3.1 goal steps took 30–60 min, about 10% agent work"
date: 2026-11-23
cause: "Tests: slow, stale, weak or skipped"
noticed: designer
prevention: code
status: "Code: own tests first, parse error skips the rest"
---

# L53 · 2026-11-23 · 0.3.1 goal steps took 30-60 min, about 10% of it agent work

- **What broke:** each 0.3.1 step took 30-60 min of wall time (C4 59 min, C3 41, C6 36, C8 30), of which the agent calls took 2.5-5 min. The first big calls were mostly searching: Patricia's C4 was 1.8M tokens and 58 turns, much of it `signal |^func |^var` greps; Bob read `main.tscn` 13 times in C6.
- **How noticed:** the designer ("the last few goal runs are too slow ... some of the things left to add are already existing systems"); the blackboard timestamps against `game/reports/_runs/20261123-*` and the transcripts' tool calls.
- **Cause:** (1) C4's duplicate `at_second_stop()` left `main.gd` unparsable, and every suite still ran to its timeout (13:23-13:53, one round). (2) A change to `main.gd` widens the impact list to every unit test (223 run for 13-57 own) plus the windowed suites, about 9 min a round, for two or three rounds per step. (3) Briefs gave no API map, so each agent rediscovered the scripts. (4) A second node named `HintLabel` silently retargeted three tests' `find_child` (C4 fix 2). (5) "Is a panel open?" lives in four places that disagree.
- **How fixed:** (1) `godot_run.py` runs `start` first, and a `Parse Error` / `Failed to load script` there SKIPS the other suites. (2) goal_agent's `own_first()` / `run_tests_first_then_rest()`: a round runs the own, written and last-failed tests alone first, and the widened list and windowed suites only once those pass (when splitting saves at least `FIRST_MIN_SAVED` tests). (3) `_tools/code_map.py` (each script's signals, public functions, config read, nodes found or created, tr() keys, and the node paths); goal_agent pastes the slice for the goal's names into each build brief (`code_help()`), with a pointer to `game/RECIPES.md` (panel, corner icon, translated label, config value, Dev button, toast, tests). (4) `contract_check.py` `check_duplicates()`: a name searched from above two nodes that carry it (a script's own subtree, its parent, or the whole scene from tests' `m.` / `main.`) fails, with `KNOWN_DUPLICATES` for named exceptions. (5) 0.3.1 item 7 now builds a `ModalPanel` base and `main.any_panel_open()` (designer; `_meta/drafts/0.3.1/shared-panel-check.md`). `spec_factcheck.py` keeps the verdicts of unchanged sentences, so a spec edited mid-build sends only its new sentences to Doris (4 of 55 for item 7).
- **Prevention:** `test_generate.py` (`test_start_runs_first_and_a_parse_error_skips_the_rest`, `test_contract_flags_a_name_two_nodes_share_under_one_search`) and `test_goal_agent.py` (`OwnTestsFirst`, `test_a_reworded_spec_rechecks_only_its_new_claims`).
