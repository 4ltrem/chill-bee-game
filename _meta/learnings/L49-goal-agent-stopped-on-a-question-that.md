---
id: L49
title: "L49 · goal_agent stopped on a \"question\" that said there was none"
description: "A stop on a \"question\" that said there was none"
date: 2026-11-22
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: orchestrator
prevention: code
status: "Code: tag in backticks ignored"
---

# L49 · 2026-11-22 · goal_agent stopped on a "question" that said there was none

- **What broke:** the 0.3 run stopped `waiting-designer` on T1.1/T1.2 with the "question" "I found no game bug and no open spec question, so nothing is marked `(designer)`." (Quinn), before his fix (`Flow.no_welcome` in `ui_bounds_pixels.gd`) was ever run.
- **How noticed:** the blackboard's question table.
- **Cause:** the fix-round check took any reply line containing `(designer)` as a designer row, including a line that only mentions the tag in backticks.
- **How fixed / prevention:** `goal_agent.DESIGNER_ROW` matches `(designer)` only when it is not wrapped in backticks. Test: the `DESIGNER_ROW` asserts beside the L42 visual-row checks in `test_goal_agent.py`.
