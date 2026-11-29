---
id: L59
title: "L59 · New 0.3.2 test files never ran, so their goals \"passed\""
description: "New 0.3.2 test files never ran, so their goals \"passed\""
date: 2026-11-26
cause: "Green checks, wrong result"
noticed: orchestrator
prevention: code
status: "Code: test_registry.py in pre-commit, strict CB_ONLY"
---

# L59 · 2026-11-26 · New 0.3.2 test files never ran, so their goals "passed"

- **What broke:** Quinn's new T2.x and T3.x tests were written into new files but never added to `run_tests.gd`'s list, so the runs reported green and every mutation MISSed in about a second. Batched T-lines also hit Quinn's 30-turn cap, and the checkpoints were committed as "(WIP, 2 unit fails)" without the failing source checked.
- **How noticed:** the main session saw mutations missing in 1 s during the T2.x round; adding the 10 item-2 tests to the list showed 7 pass and 3 fail (`c437cf4`).
- **Cause:** `run_tests.gd` holds a hand-kept list of test names; neither Quinn's brief nor goal_agent checks that a new test name is registered.
- **How fixed:** hand fixes registered the T2.x (`c437cf4`) and T3.1/T3.2 (`6c8a6b1`) tests.
- **Prevention:** code (2026-11-28, plan-fast-tests CP1-CP2): `_tools/test_registry.py` fails when a `func t_` is missing from `run_tests.gd`'s list or a listed name has no function, and runs in the pre-commit gate; `--only` with an unknown name prints `UNKNOWN` and exits 1; goal_agent briefs Quinn at most 3 T-lines per batch (`QUINN_BATCH_MAX`).
