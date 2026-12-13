---
id: L77
title: "L77 · deep frames moved down, their cells stayed at the old height"
description: "Moved FrameBarDeep nodes; cells placed from Slots stayed behind"
date: 2026-12-13
cause: "Process and the human loop"
noticed: designer
prevention: rule
status: "Rule: moving a node moves everything that belongs to it (children and anything placed from it); grep for followers before the brief ([[move-with-children]]); the remaining 14 follower risks are listed in _meta/drafts/0.4/node-follow-audit.md"
---

# L77 · 2026-12-13 · deep frames moved down, their cells stayed at the old height

- **What broke:** the designer asked for the deep frames to "go down into the ground". Bob moved only `FrameBarDeep1..5` in `hive.tscn` (y 0.348 -> 0.0347). The cells (the raised frame's `Honeycomb` and the resting `FrameCellsN` holders) are placed by code from `SlotN`, which stayed at 0.348, so the cells sat ~0.31 above their frames.
- **How noticed:** the designer, on the Deep Frame zoom shot: "the cells are offset too high and not fully in the frame"; then "it should be infered moving anything move also the child items from it's hirarchy".
- **Cause:** the cells are not children of the bar; code copies the Slot's transform onto them. The lead's brief to Bob named the bars only, and the check shots were the prop alone, without the cells.
- **How fixed:** 0b54b8e (bar keeps its scene home on raise), 5f1ee96 (raised cells take the bar's home), then `hive_comb_view.gd` places resting cells from the shown bar (`hive.gd` `frame_bar()`); tests `t_deep_bar_keeps_scene_origin_after_raise_and_lower`, `t_combs_holders_follow_shown_bar`.
- **Prevention:** rule [[move-with-children]]. The audit found 14 more follower-by-copy structures (bucket mouth, spigot jar, lid lean spots, truck bed jars, icon anchors, ZoomFraming); they wait in `_meta/drafts/0.4/node-follow-audit.md` for a later spec.
