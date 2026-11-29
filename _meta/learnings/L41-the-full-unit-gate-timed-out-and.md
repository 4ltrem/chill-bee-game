---
id: L41
title: "L41 · The full unit gate timed out, and each TIMEOUT started a fix round"
description: "The unit gate timed out; each timeout started a fix round"
date: 2026-11-21
cause: "Tests: slow, stale, weak or skipped"
noticed: orchestrator
prevention: code
status: "Code: count-based timeout, retry"
---

# L41 · 2026-11-21 · The full unit gate timed out, and each TIMEOUT started a fix round

- **What broke:** T10.1's L40 gate (`godot_run.py unit --time-scale 6 --skip-x1`) stopped at exactly 15m00s twice, `TIMEOUT unit no total line`, with every test it reached green (198 passed, 0 failed: `game/reports/_runs/20261121-195200/unit.log`, `-200958/unit.log`). Two fix rounds were spent on code that had no bug.
- **How noticed:** the operator's T10.1 run board.
- **Cause:** `godot_run.py` gave every suite a flat 900 s; the unit suite grew to 218 tests (T10-T14, some ~35 s such as `t_spigot_bottling_time_by_level`), past the 9m46s-12m30s it used to take. `goal_agent.py` treated a TIMEOUT like a FAIL. The step's `tests` check also set x6 only through `ENV`, not the flags.
- **How fixed (2026-11-21, Opus session):** `godot_run.py` `suite_timeout()`: unit gets 300 s + 6 s per test it will start (`unit_test_count()`: the CB_ONLY list or every `func t_` in `tests/test_*.gd`), at least 900 s, hard cap `UNIT_CAP_S` = 1800 s (218 tests: 1608 s, 26.8 min); other suites keep 900 s; `--timeout` overrides. `goal_agent.py` `run_tests_once_more()`: a test command that times out with no FAIL line (`timed_out()`) is rerun once; timed out again, the step (or `final_suite()`) pauses with the reason on the board, and no fix round starts. The step's `tests` check now carries `--time-scale 6 --skip-x1`; the x1 bug check keeps `CB_TIME_SCALE=1` on purpose.
- **Prevention:** `test_goal_agent.py` 57/57 (5 new): retry then pause, retry then green, the gate's pause, a TIMEOUT with a FAIL line still a fix round, the count-based timeout with its floor, cap and override. Still open: no real Godot run of the new timeout yet.
