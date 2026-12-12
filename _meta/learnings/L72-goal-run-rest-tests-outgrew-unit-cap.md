---
id: L72
title: "L72 · 0.4 C11: a goal round's rest-of-suite run outgrew godot_run's unit cap"
description: "goal_agent's unsharded rest run (~380 tests) timed out twice"
date: 2026-12-12
cause: "Tooling"
noticed: orchestrator
prevention: code
status: "Fixed: goal_agent shards a rest run of 60+ tests over 4 processes (REST_SHARD_MIN)"
---

# L72 · 2026-12-12 · 0.4 C11: a goal round's rest-of-suite run outgrew godot_run's unit cap

- **How noticed:** the 0.4 goal run paused on C11: `tests` TIMEOUT twice with no failing test (blackboard `game/reports/goal/0.4/blackboard.md`, step C11). Both unit logs stop near test 315 of ~400 (`_runs/20261212-032411`, `-035529`), the last tests passing normally.
- **Cause:** after a goal's own tests pass, `run_tests_first_then_rest` (`_tools/goal_agent.py`) ran the other ~380 tests in one Godot process at x6. The suite grew to 428 tests; one process needs more than `UNIT_CAP_S` (1800 s, `godot_run.py:105`). The checkpoint command already shards (`--shards 4`); the rest run did not.
- **How fixed:** the rest run gets `--shards 4` when it holds `REST_SHARD_MIN` (60) tests or more.
- **Prevention:** code (the shard flag). Seen alongside, not explained yet: `SCRIPT ERROR: Bad address index` at `main.gd:428` (a CellFlight lambda) in the second timed-out log (35 lines; 0 in the 4.2.1 baseline `_runs/20261212-014155`). Watch it in the resumed run.
