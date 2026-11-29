---
id: L39
title: "L39 · Tests break whenever a feature changes or is added"
description: "Tests broke whenever a feature changed"
date: 2026-11-21
cause: "Tests: slow, stale, weak or skipped"
noticed: check
prevention: code
status: "Code: test-impact briefs, windowed suites"
---

# L39 · 2026-11-21 · Tests break whenever a feature changes or is added

- **What broke:** 0.2.1 item 9 (Spin alone pans to the second stop, C9) left about 9 unit tests red, plus `t_replay_fill_and_back`; item 14 (the shop layout, C14) turned 6-11 red. The play suite had been red since 0.1.4 (54 failures) unseen; `play_loop.gd` was last green at 0.1.2. Most were stale tests, not game bugs.
- **How noticed:** only when the full suite ran (`all --time-scale 6 --skip-x1`). `goal_agent.py`'s check runs the unit suite only, so play, measure and snapshot drifted unseen for two versions.
- **Cause:** many tests copy the flow inline instead of sharing it (the old full-bucket pan, "Spin starts the crank", the shop panel always visible, cell indexes such as cell 17), so one behaviour change breaks every copy, each needing its own fix. Tests also hard-coded the window size, which the laptop screen clamped to 1175 px.
- **How fixed:** the stale tests were updated one by one in the 0.2.1 fix rounds (`game/reports/goal/0.2/briefs/C9-fix*`, `C12-fix1-*`).
- **Prevention (2026-11-21, Opus session, the designer: "fix it"):** (b) `goal_agent.py` `test_impact()` greps `game/tests/` for each change's nodes, keys, backticked code names and two-word phrases of its text (`second_stop`, `ShopPanel`), and briefs Quinn in parallel with Patricia and Bob to update the tests the spec makes stale; `--impact GOAL` prints the list (on the 0.2 spec, C9's list names the tests that went red). (c) The windowed suites on that list (play, measure, snapshot, ui, touch) run with `unit` in the step's check, and a finished run runs the full suite (`final_suite()`): red gets one Quinn round, then a designer stop. (a) and (d) are rules in Quinn's briefs (`TEST_RULES`) and `qa-build-engineer.md`: one shared helper per flow step (`tests/flow.gd` for the windowed suites), no literal cell index or screen size. Tests: `test_goal_agent.py` 41/41 (4 new). Still open: moving the existing copied flows onto helpers (Quinn applies the rule to each old test he touches; a one-off pass is [future-tbd](../memory/future-tbd.md) item 12), and no script check for (d).
