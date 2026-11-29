---
id: L47
title: "L47 · Two goal_agent fix rounds guessed at T15.1's failures; the bugs were in the new tests"
description: "Two fix rounds guessed; the bugs were in the tests"
date: 2026-11-22
cause: "Tests: slow, stale, weak or skipped"
noticed: orchestrator
prevention: code
status: "Code: diag rule, label counts"
---

# L47 · 2026-11-22 · Two goal_agent fix rounds guessed at T15.1's failures; the bugs were in the new tests

- **What broke:** item 15's run stopped `waiting-designer` with 2 of 3 new tests red after Quinn's and Patricia's fix rounds. Both replies said "I'm guessing" and ran nothing; Patricia's `back()` fix was real, the rest missed. Separately, `checkpoint.py` labelled both WIP commits "(unit green)" from the last full run while 3 tests were red.
- **How noticed:** the blackboard's fix-round replies (D259).
- **Cause:** three test bugs, none in the game: a stray `_mk_main()` left two overlapping farms (the Harvest tap missed); the zoom-end exit waited for `LOWERING`, after which a refilled frame can rise again (only `CLOSE_DELAY` means the zoom ends on its own); and the test's 120 s cap counts game time (about 20 s real at `--time-scale 6`) with 40 Capped cells left in other frames. A one-line `diag:` failure message (zoom state, hive vs honeycomb cell counts, departures) showed the last cause in one run.
- **How fixed:** `7616d20` (test_shop_zoom.gd); C15 and T15.1 accepted after a green full suite (`_runs/20261122-011146/`).
- **Prevention:** `goal_agent.DIAG_RULE` in every fix-round brief: Quinn adds a one-line `diag:` to an unexplained FAIL message instead of guessing; a code owner writes `diag needed` (now a `QUINN_FAULT` match), which sends the next round to Quinn. `checkpoint.unit_counts()` lays newer `--only` logs over the newest full log, so the label says "WIP, N unit fails" while any test is red. Tests: `test_checkpoint_label_counts_newer_only_runs`, the diag asserts in `test_a_code_owner_blaming_the_test_sends_the_next_round_to_quinn` (66/66).
