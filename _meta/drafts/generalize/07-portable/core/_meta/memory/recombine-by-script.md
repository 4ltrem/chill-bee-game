---
name: recombine-by-script
description: "Build recombinations of approved parts with a scripted recipe, not a new agent run"
metadata:
  type: feedback
---

Build recombinations of already-approved parts with a scripted recipe; use a maker agent only for new shapes. Name each feature as a group so recipes can mix them.

**Why:** Recombining parts already seen cost a full agent run each time.

**How to apply:** Write the recipe as data (which parts, which variants), run the script, and shoot the result.
