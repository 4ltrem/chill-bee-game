---
id: L64
title: "L64 · C15 failed two fix rounds: a vague spec quantity, a drifting test read, an implicit sheet block"
description: "Fork footprint goal failed twice on spec, test and input gaps"
date: 2026-12-01
cause: "Tests: slow, stale, weak or skipped"
noticed: check
prevention: code
status: "Code: spec_lint.py vague_changes() WARNs on a size/speed change with no named quantity"
---

# L64 · 2026-12-01 · C15 failed two fix rounds: a vague spec quantity, a drifting test read, an implicit sheet block

- **What broke:** the 0.3.3 goal run stopped at C15 (item 15, the fork uncaps under its tines) after two fix rounds: `t_fork_reach_by_level` and `t_tools_first_zoom_sheet_fork_only_buy_blocks_exits_twice` kept failing.
- **How noticed:** goal_agent's `tests` check; waiting-designer.
- **Cause:** three gaps. (1) The spec said "Heated Fork reach widens that footprint" without naming which width; Quinn tested the drawn head (fixed size), the code grew the uncap box. (2) The test read the fork head's position two frames after the uncap, when the head had moved on, so its expected cells drifted from the ones the code used. (3) With a sheet open, fork input was blocked only because the sheet's dim happened to swallow the press; the new footprint code also uncaps from `_follow_over_emptied`, so presses that reached the honeycomb now uncapped cells.
- **How fixed:** by hand (2e452f1, accepted as C15): `honeycomb.gd` ignores input while `main.any_panel_open()`; it records `last_footprint`, the head rect each uncap used, and the test reads that; the width check compares the reach-grown width. Spec item 15 now names the quantity.
- **Prevention:** `spec_lint.py` `vague_changes()` WARNs on a Changes sentence that says something widens, grows, speeds up and so on with no `key`, node or number; on 0.3.3 it flagged only item 15's sentence. Gaps (2) and (3) have no check: a test should read the value the code acted on, not re-measure a moving node.
