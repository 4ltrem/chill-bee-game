---
id: L32
title: "L32 · Recombination rounds cost a full Milo run each"
description: "Recombination rounds cost a full agent run each"
date: 2026-11-09
cause: "Cost blowups"
noticed: designer
prevention: code
status: "Code: `compose_variant.py`"
---

# L32 · 2026-11-09 · Recombination rounds cost a full Milo run each

- **What broke:** 0.2 models rounds 2 and 3 were mostly "take A's part, add it to B, drop C, swap a material", yet each was a Milo run (34k–112k tokens) that re-read and rewrote whole centrifuge and truck copies.
- **How noticed:** the designer asked how to cut tokens on permutation runs.
- **Cause:** the only way to change a variant was an agent writing `.tscn` text.
- **How fixed:** `_tools/compose_variant.py` (graft, drop, material, move on node paths; prunes resources, recounts `load_steps`, writes only a new round file); Milo's parts convention (one named group per feature).
- **Prevention:** `game/scenes/variants/CONTEXT.md` Process: a round that only recombines seen parts is a recipe, not a Milo run; tested by an exact round-trip of three variants and a byte-identical rebuild of Milo's `truck-flames-r3-l4`.
