---
id: L33
title: "L33 · Bob's 0.2 C3 fork step rebuilt the honey cell and broke two frame tests"
description: "Bob rebuilt the honey cell and broke two tests"
date: 2026-11-09
cause: "Agents working outside their brief"
noticed: designer
prevention: code
status: "Code: item parsing, scoped rows, build cap"
---

# L33 · 2026-11-09 · Bob's 0.2 C3 fork step rebuilt the honey cell and broke two frame tests

- **What broke:** in C3 (Heated Fork) Bob built the truck groups too, ran 47 turns / 1.09M tokens, then swapped `hex_cell_mesh.gd` for a CylinderMesh in a fix round; `t_raised_frame_cells_aligned` and `t_hive_frames_cells_aligned` failed and the run stopped.
- **How noticed:** the designer read the blackboard ("bob's prompt slice is too vast?"); the orchestrator diffed the fix-round edits.
- **Cause:** `item_numbers` read "Items 3–5" as item 3 and dropped the indented sub-bullets; fix briefs carried every open style row of the whole game (an old V4 row on `honey_cell.tscn`, truck, zoom, jars); build calls had no turn cap; V4 flagged the deliberate 0.1.4 scripted hex mesh.
- **How fixed:** ranges and sub-bullets go to their item (`parse_contract` "sub"); `rows_in_scope` keeps only style rows about files the step changed (none left = style PASS); `BUILD_MAX_TURNS` 30; `style_check.py` `PROCEDURAL_PRIMITIVES`; the honey cell and glass edits reverted, C3 accepted by hand.
- **Prevention:** `test_goal_agent`: item ranges and sub-bullets, style rows in scope, build-call cap.
