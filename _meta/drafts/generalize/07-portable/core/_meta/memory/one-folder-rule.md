---
name: one-folder-rule
description: "Work in the main folder on the main branch; tags mark shipped states"
metadata:
  type: feedback
---

Work in the main folder on the main branch (project.main_branch). Use a separate worktree or copy only for parallel work on the same files, and remove it the day it merges. Tags mark shipped states. Never edit files a live run owns.

**Why:** Navigating a workspace with several worktrees was hard, a half-done step hid in one, and a hand edit made while a run was live got credited to the run.

**How to apply:** Before editing, check whether a run lock is live (guard.run_lock in _tools/project.json). If it is, make the edit in a separate worktree and merge after the run. Guard: _tools/check.py rule 6 (run-owns-paths), and rule 8 (no recursive delete across a link, so removing a worktree cannot empty a linked folder).
