---
id: L44
title: "L44 · After an `--only` step the scan read an older full unit log and held a green goal"
description: "The scan read an older log and held a green goal"
date: 2026-11-21
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: orchestrator
prevention: code
status: "Code: newest result per test"
---

# L44 · 2026-11-21 · After an `--only` step the scan read an older full unit log and held a green goal

- **What broke:** T9.1's step passed on its own tests (21:47-21:55), but the next scan pass read the 21:08 full `unit.log`, where T9.1 still failed. It marked T9.1 "partial AMBIGUOUS", made no goal commit and skipped the end-of-run suite (obstacles item 23).
- **How noticed:** Oscar, reading the run's board after the stop.
- **Cause:** `scan()` took results only from the newest full unit log; L42 made steps run `--only`, so a step's own results were never in a full log until the run's end.
- **How fixed (2026-11-21, Opus session):** `goal_agent.unit_results()`: the newest full log, then every newer `--only` log laid over it, so each test has its newest result; older partial logs are not read.
- **Prevention:** `test_goal_agent.py` `test_the_scan_takes_each_tests_newest_result_across_only_logs` (64/64). Still open from item 23: the plan count no longer lists C14 (`--accept`ed), CFG or T.1.
