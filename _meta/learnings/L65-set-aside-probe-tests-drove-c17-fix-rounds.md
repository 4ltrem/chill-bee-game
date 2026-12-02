---
id: L65
title: "L65 · Set-aside t_probe_ tests drove two off-scope fix rounds on C17, a goal that built nothing"
description: "Old failing probe tests sent Patricia off scope on an unbuildable goal"
date: 2026-12-01
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: orchestrator
prevention: code
status: "Code: goal_agent.py set_aside() drops t_probe_ tests a goal doesn't name; a step that changed no file stops with no fix round"
---

# L65 · 2026-12-01 · Set-aside t_probe_ tests drove two off-scope fix rounds on C17, a goal that built nothing

- **What broke:** 0.3.3 C17 (item 17, profile the web build's FPS in a real browser) can't be built headless. Patricia rightly changed nothing, but the checks failed, so two fix rounds sent her to make French-label tests pass: she edited `shop_ui.gd` and `farm_ui.gd` outside item 17 (reverted; kept as `_meta/drafts/0.3.3/c17-offscope-french-edits.diff`, which is item 20's work).
- **How noticed:** orchestrator, reading the C17 stop: the failing tests had nothing to do with frame rate.
- **Cause:** two gaps in `goal_agent.py`. (1) The test list for a goal comes from keyword and impact matching; it pulled in the designer's set-aside `t_probe_` tests (out of `run_tests.gd`, failing on purpose since 2026-11-29 until items 13, 20 and 21 bring them back). (2) Failures on a step that changed no file were treated as the goal's, so a fix round started; the scope check only checks folders, not relevance.
- **How fixed:** `set_aside(name, text)` drops a `t_probe_` test from a goal's own and focus lists unless the goal's text names it (C13, C20, C21 keep theirs); after the first check, a step whose agents changed no build file and failed only `tests` stops at waiting-designer with no fix round. C17 deferred by the designer (FPS profile by hand after the 12/2 demo).
- **Prevention:** the two code checks above; `test_goal_agent.py` still 92/92. Not covered: a goal that changes files and also trips an old, unrelated failure (rerun_flaky only spares tests that pass on a rerun).
