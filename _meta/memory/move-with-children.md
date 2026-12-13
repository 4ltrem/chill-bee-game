---
name: move-with-children
description: moving any object must move everything attached to it (its hierarchy children and anything placed from it); never brief a move of the parent alone
metadata:
  node_type: memory
  type: feedback
  originSessionId: dd59cd2c-404a-4036-b8a7-99012e70da66
  modified: 2026-12-13T22:29:18.650Z
---

When an object is moved, everything that belongs to it moves too: its children in the scene hierarchy and anything a script places from it (e.g. a frame's honeycomb cells). The designer expects this to be inferred, not asked for.

**Why:** 12/13 the designer asked for deep frames to "go down into the ground"; Bob moved only FrameBarDeep1..5, the Honeycomb cells stayed at the Slot's height and sat 0.31 too high (fixed in 5f1ee96). Designer: "it should be infered moving anything move also the child items from it's hirarchy".

**How to apply:** before briefing Bob/Patricia to move a node, grep for what is parented to it or positioned from it (Slot, anchor, `place()`-style code) and include all of it in the same brief; prefer real parenting so children follow for free. The check shot must show the attached items, not the moved prop alone ([[look-before-done]]).
