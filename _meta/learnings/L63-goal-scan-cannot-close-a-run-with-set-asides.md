---
id: L63
title: "L63 · The goal scan couldn't close 0.3.2: 18 built goals had no test evidence"
description: "Set-aside, carried and pre-L62 goals stay 'built, waits on tests' forever, so the run never reaches done"
date: 2026-11-29
cause: "Green checks, wrong result"
noticed: orchestrator
prevention: open
status: "Open: 0.3.2 closed by hand (designer); the scan fix is 0.3.3 item 22"
---

# L63 · 2026-11-29 · The goal scan couldn't close 0.3.2

- **What broke:** with every 0.3.2 goal built or accepted and the unit suite green (312/312), `goal_agent.py` stopped at `waiting-tests` with 25/43 done. It never reaches `done`, so the end-of-run suite and mutations never run.
- **How noticed:** the main session read `gaps.json`: the 18 waiting goals had zero test evidence, not failing tests.
- **Cause:** a test goal is `done` only when it has marked tests and all pass. Three ways to have none:
  1. The carried T3.x tests are registered in `run_tests.gd` under a group comment naming 0.3.1. `tests_for()` keeps only groups that name this spec, so their passing `# goal T3.x` marks are dropped.
  2. Goals accepted as set aside (T3.6, T8.1) have no marked test by design.
  3. T10.1, T11.1 and T14.1 were "built" before L62: Quinn's step was skipped on 0.2's bare marks, so the ledger says built but no 0.3.2 test exists.
  Change goals (C3, C8, C10, C11, C14) wait on those test lines; C6, C7 and C14 also have stale node checks (`SubViewport`, removed `FarmUI`/`ShopButton`).
- **How fixed:** not yet. The designer closed 0.3.2 by hand after the full suite. 0.3.3 item 22 holds the three missing tests and the scan fix.
- **Prevention (open):** an accepted goal with a ledger note counts as done; a `# goal <id>` mark counts wherever its test is registered; `--accept` lifts or re-queues a ledger-built test goal that has no marked test.
