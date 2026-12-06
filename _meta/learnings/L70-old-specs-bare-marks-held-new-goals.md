---
id: L70
title: "L70 · 0.3.5 took 0.3.4's T3.1/T4.1/T5.1/T7.1 test marks as its own: two holds, filtered mutations"
description: "Older spec's bare goal marks counted as the new spec's tests"
date: 2026-12-05
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: orchestrator
prevention: code
status: "Code: goal_agent.py other_version() and bare-mark base = the version's first `<v> goal` commit; test test_other_version_subject_hides_an_old_specs_bare_mark (the base change has no test)"
---

# L70 · 2026-12-05 · 0.3.5 took 0.3.4's T3.1/T4.1/T5.1/T7.1 test marks as its own: two holds, filtered mutations

- **What broke:** in the 0.3.5 run, T3.1 and T4.1 were held as "unchanged", T5.1's mutations were all filtered out, and later T7.1 was held too. Goal IDs repeat across specs, and the run had taken 0.3.4's bare `# goal T3.1`/`T4.1`/`T5.1`/`T7.1` test marks as 0.3.5's.
- **How noticed:** orchestrator, from the 12/5 holds on goals whose tests had not been written yet.
- **Cause:** L62's rule counts a bare mark as this spec's when its commit came after the spec arrived. 0.3.5's spec was written ahead, on 12/1, and 0.3.4's tests were committed on 12/3, so they passed the date rule. Checking the subject did not cover everything, because `checkpoint.py` commits always say `0.3 checkpoint` whatever the version (0.3.4's T7.1 audio tests, ba6986e).
- **How fixed:** `bare_mark_is_new()` in `_tools/goal_agent.py` rejects a mark whose commit subject names another version (`other_version()`, cc7888e). The base date for bare marks is now this version's first `<version> goal` commit (the run's start), falling back to the spec's add commit (e3f16f5). The T3.1, T4.1 and T7.1 holds were lifted from `ledger.json`.
- **Prevention:** code. Test `test_other_version_subject_hides_an_old_specs_bare_mark` in `_tools/test_goal_agent.py`. The first-goal-commit base (e3f16f5) has no test yet. The fuller fix, scoping marks by spec version, stays open in the handoff planner job (NEXT item 3). Related: L62, L63.
