---
id: L2
title: "L2 · 0.1.3 step b left red mid-build in a worktree"
description: "A build step left red mid-build in a hidden worktree"
date: 2026-11-05
cause: "Process and the human loop"
noticed: unknown
prevention: rule
status: "Rule: one working folder"
---

# L2 · 2026-11-05 · 0.1.3 step b left red mid-build in a worktree

- **What broke:** Bob and Quinn stopped part-way at the day's end; unit run 107/117 in `.claude/worktrees/0.1.3`.
- **Cause:** a big step started late in the window, in a worktree that hid it.
- **Fix / prevention:** [[one-folder-rule]]; WIP is checkpointed on the milestone branch with `_tools/checkpoint.py` (L1).
