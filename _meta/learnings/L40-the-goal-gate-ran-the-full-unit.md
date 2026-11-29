---
id: L40
title: "L40 · The goal gate ran the full unit suite every round"
description: "The goal gate ran the full unit suite every round"
date: 2026-11-21
cause: "Tests: slow, stale, weak or skipped"
noticed: orchestrator
prevention: code
status: "Code: own tests only, one gate"
---

# L40 · 2026-11-21 · The goal gate ran the full unit suite every round

- **What broke:** T12.1 took 46 min of wall time for about 2 min of agent time; T13.1 took 17.5 min for 95 s. Two flaky timing tests (`t_camera_pan_seconds`, `t_barrel_eases_to_stop`) cost T11.1 two fix rounds, and run 0.2 ended `failed` on one ENOTFOUND network error (`240952d`).
- **How noticed:** the operator's 0.2.1 session (`_meta/drafts/operator/obstacles-2026-11-21.md` items 11 and 18).
- **Cause:** each round's `tests` check ran `godot_run.py unit start`, all ~200 tests (~12.5 min at x6): T12.1 ran it three times (`_runs/20261121-125612`, `-130850`, `-132430`). L39's windowing only added suites to a change's check; it never narrowed `unit`, and test goals had none. Any red test, flaky or not, started a fix round; any agent error crashed the run.
- **How fixed (2026-11-21, Opus session, the designer: "implement the faster tests"):** `goal_agent.py` `step()` runs `--only` the goal's own tests (`own_tests()`: a test goal's marked tests; a change's item tests and unit impact list) plus the last check's failures; once a round is green, the full unit run is the gate, once, before the checkpoint, or is reused when the newest full log is green and began after every build-file change (`fresh_green_unit()`). A failing test that is not the goal's own is rerun alone once (`rerun_flaky()`): passing, it is logged `Flaky:` and gets no fix round. `agent_once_more()` retries a transient API or network error once, then the run pauses. Also: `--goal` takes a list and skips done goals (exit 0), a fix round changing a visual number stops for a vote (item 12), `godot_run.py --set` (item 7).
- **Prevention:** `test_goal_agent.py` 52/52 (9 new): the `--only` lists per round and one gate run, the reuse and its two refusals, the flaky rerun, the network retry and pause. Still open: no real Godot run of the new gate yet; `run_tests.gd` and the windowed suites do not yet read `--set` overrides (a Patricia/Quinn change in `game/tests/`).
