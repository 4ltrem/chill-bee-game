---
id: L71
title: "L71 · C3: a Dictionary default argument with merged() crashed Godot 4.2.1 at start with no log line"
description: "Dictionary default arg plus merged() silently crashed Godot 4.2.1"
date: 2026-12-04
cause: "Environment and platform"
noticed: orchestrator
prevention: code
status: "Code: gd_lint.py (goal_agent step check, pre-commit on staged game/scripts/*.gd) FAILs on Dictionary default arguments and Dictionary.merged() on Godot 4.2.1; a silent 0xC0000005 at start = bisect the uncommitted files with git stash"
---

# L71 · 2026-12-04 · C3: a Dictionary default argument with merged() crashed Godot 4.2.1 at start with no log line

- **What broke:** after C3 (uncapping pop) in the 0.3.5 run, Godot quit at start with exit code 0xC0000005 (access violation), wrote no error line to the log, and every test run failed before its first test.
- **How noticed:** orchestrator, when every suite failed at start after C3's edits.
- **Cause:** `juice.gd` had `burst(id, pos, overrides: Dictionary = {})`, which merged the overrides with `Dictionary.merged()`. Godot 4.2.1 crashes on this at load time, with no parse or script error to point at it.
- **How fixed:** the crash was found by bisecting C3's uncommitted files with `git stash`. The function was split into `burst(id, world_position)` and `burst_with(id, world_position, overrides: Dictionary)`, which merges in a loop instead of calling `merged()` (`game/scripts/juice.gd:69`, `:75`). C3 was accepted in 706b8c4.
- **Prevention:** rule. Game scripts on Godot 4.2.1 use no Dictionary default arguments and no `Dictionary.merged()`. If Godot exits with a silent 0xC0000005 at start, bisect the uncommitted files with `git stash` before any fix round. Check this again after the Godot 4.7.2 upgrade (future TBD). No lint catches it yet.
