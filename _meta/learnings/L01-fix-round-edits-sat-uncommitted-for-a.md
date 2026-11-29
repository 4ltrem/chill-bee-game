---
id: L1
title: "L1 · Fix-round edits sat uncommitted for a day"
description: "Fix-round edits sat uncommitted for a day"
date: 2026-11-08
cause: "Process and the human loop"
noticed: unknown
prevention: code
status: "Code: `checkpoint.py`"
---

# L1 · 2026-11-08 · Fix-round edits sat uncommitted for a day

- **What broke:** item 14 fix-round edits and Quinn's tests lived only in the working tree from afternoon to late evening.
- **Cause:** a run that ends `waiting-designer` commits nothing, and a manual WIP commit was left to memory.
- **How fixed:** `_tools/checkpoint.py` commits WIP on the milestone branch with the red test count in the message.
- **Prevention:** [[end-of-day-routine]] allows milestone-branch checkpoints; the goal agent prints the checkpoint command when it stops waiting for the designer.
