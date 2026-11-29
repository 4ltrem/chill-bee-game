---
id: L31
title: "L31 · A Milo round came back with parts not touching"
description: "A variant came back with parts not touching"
date: 2026-11-09
cause: "Agents working outside their brief"
noticed: orchestrator
prevention: rule
status: "Rule: parts convention"
---

# L31 · 2026-11-09 · A Milo round came back with parts not touching

- **What broke:** all four `fork-r1` forks had the handle beside the head, not on it; `truck-flames-r1` a, b, e failed V6 (0.02 decals).
- **How noticed:** the orchestrator looked at the shots before publishing ([[look-before-done]]); style_check caught the decals.
- **Cause:** each part was tilted on its own, so their ends drifted apart; the brief allowed decals thinner than V6.
- **How fixed:** Milo rebuilt the fork upright inside one tilted `Pose` node; the decals went to 0.05.
- **Prevention:** the parts convention in `.claude/agents/modeler.md`: a tilt or pose lives on one parent node, parts are built untilted; briefs never relax a V rule.
