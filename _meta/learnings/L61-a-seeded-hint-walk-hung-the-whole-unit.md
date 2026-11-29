---
id: L61
title: "L61 · A seeded hint walk hung the whole unit run with no output"
description: "One test's endless wait hung the unit run silently"
date: 2026-11-28
cause: "Tests: slow, stale, weak or skipped"
noticed: orchestrator
prevention: open
status: "Open: no per-test watchdog in run_tests.gd; a hang still costs the whole suite timeout"
---

# L61 · 2026-11-28 · A seeded hint walk hung the whole unit run with no output

- **What broke:** after plan-fast-tests Q1 seeded `t_hint_steps_follow_state_in_order_twice`, two `--only` runs of the 7 Q1 tests hit godot_run's 15-minute timeout with no PASS/FAIL/TIME line at all (`game/reports/_runs/20261128-150938`, `-152442`); a third, alone with `--timeout 180`, hung the same way.
- **How noticed:** orchestrator, from Rex's TIMEOUT reports; split runs with short `--timeout` showed the other 6 tests green in 46 s and the hint walk alone hanging.
- **Cause:** `_hi_walk`'s wait bounds came from `_secs_for_jars(_hive_jars())`, which reads `base_seconds_per_jar`; `_full_hive_frozen` sets it to 1e9 to freeze the hive, so the bounds were ~1e10 game seconds. When the seeded run 2 never reached Sell (the seed loaded one bucket, so the truck never filled), the walk waited forever instead of failing.
- **How fixed:** bounds now come from `bottling_seconds_per_jar * jars + cell_fly_seconds + 20`, the crank loop has a game-time deadline with a `ck(false, ...)` naming the state (`game/tests/test_helpers_4.gd`); the seed was then fixed to put the extra cells in the pile, and to tap once before the seeded crank (plan Progress 2026-11-28).
- **Prevention:** open. Rule for Quinn: every await loop has a finite game-time bound that ends in a failing check, never a bound computed from a config value a helper freezes. A per-test watchdog in `run_tests.gd` (fail the test, print its name, move on) would turn a hang into one FAIL line; not built.
