---
name: bee-model
description: "Picked bee model (12/4, r12-c, 3/4/5 bands = props/bee*.tscn); farm bees use it since 0.3.5 with flapping wings; dancing legs and the 3 band counts per upgrade still to do"
metadata:
  node_type: memory
  type: project
  originSessionId: 6a467179-ed35-488f-b353-42b054a799c9
  modified: 2026-12-08T06:29:35.685Z
---

The bee model was picked on 2026-12-04 after 12 vote rounds: r12-c (decisions in `game/reports/variants/bee/round-12/decisions.json`). It comes in three band counts (3/4/5, `bee-r13` a/b/c), and the designer wants all three used, one per upgrade (r9 note). r5-b's four wings are kept for a gene upgrade.

The designer's requirements, 12/4:
- the wings must flap, so each wing hangs from a pivot at its root (done: since 0.3.5 the farm bees are the picked model, `game/scripts/bees.gd:3`);
- later the bees need legs that can dance (still open).

**Why:** a model with legs and flapping wings has to be designed with animation in mind.

**How to apply:** legs: ask Milo for named groups with pivots on `game/scenes/props/bee*.tscn`; keep the 60 FPS capped crowd. Still open: the 3/4/5-band bees per upgrade. Related: [[session-handoff]], [[compose-variants]], [[course-milestones]].
