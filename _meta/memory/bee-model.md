---
name: bee-model
description: "Picked bee model (12/4, r12-c, three band counts) and its later needs: flapping wings, dancing legs; farm bees stay spheres for the 12/6 final"
metadata:
  node_type: memory
  type: project
  originSessionId: 6a467179-ed35-488f-b353-42b054a799c9
  modified: 2026-12-04T07:28:55.658Z
---

The bee model was picked on 2026-12-04 after 12 vote rounds: r12-c (decisions in `game/reports/variants/bee/round-12/decisions.json`). It comes in three band counts (3/4/5, `bee-r13` a/b/c), and the designer wants all three used, one per upgrade (r9 note). r5-b's four wings are kept for a gene upgrade.

The designer's requirements, 12/4:
- the wings must flap, so each wing hangs from a pivot at its root;
- later the bees need legs that can dance (not needed for the 12/6 final).

**Scope for the final (designer quiz):** props only, then 0.3.5 juice. The farm's flying bees (`game/scripts/bees.gd`, MultiMesh spheres) stay spheres until after the final, and the Swarm r2 and Flight r2 preview rounds wait until then too.

**Why:** a model with legs and flapping wings has to be designed with animation in mind. The final deadline comes first.

**How to apply:** when bees come back after 12/6, write a spec (goal_agent) for animated in-game bees using `game/scenes/props/bee*.tscn`, with a wing-flap that respects the 60 FPS target and the capped crowd. Ask Milo for legs as named groups with pivots. Related: [[session-handoff]], [[compose-variants]], [[course-milestones]].
