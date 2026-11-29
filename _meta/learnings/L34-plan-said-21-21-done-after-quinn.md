---
id: L34
title: "L34 · `--plan` said 21/21 done after Quinn wrote only the shop tests"
description: "The plan said 21/21 done after one test line"
date: 2026-11-09
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: orchestrator
prevention: code
status: "Code: marks as evidence"
---

# L34 · 2026-11-09 · `--plan` said 21/21 done after Quinn wrote only the shop tests

- **What broke:** after T1.1 (7 shop tests) the plan marked all 12 test lines done; the `/goal` condition would have passed with 10 lines untested.
- **How noticed:** the orchestrator compared the plan with the `# goal` marks in `game/tests/` (7 × T1.1, nothing else).
- **Cause:** T1.1 was batched with T.1 (mutations, which covers every item), so the brief's group label read "0.2 items 1, …, 8"; `scan()` read only group comments, not the marks. Also the stale 0.1 `t_cost_formula` (roundi) went to Patricia and Bob, not Quinn, because a test goal's fix rounds go to code owners.
- **How fixed:** `scan()` reads the marks; once a spec's tests carry them, a line's evidence is its own marked tests (an unrun x1 test counts only once built); the label leaves out the mutations line's items; `t_cost_formula` floored by hand, quoting item 1.
- **Prevention:** `test_goal_agent` `test_marked_tests_are_a_lines_only_evidence`. Open: a stale older test in a test goal's fix round still goes to the code owners first.
