---
id: L48
title: "L48 · goal_agent stopped twice on code that was fine: Godot's class cache was stale"
description: "Stops on fine code: stale class cache"
date: 2026-11-22
cause: "Environment and platform"
noticed: check
prevention: code
status: "Code: refresh every step"
---

# L48 · 2026-11-22 · goal_agent stopped twice on code that was fine: Godot's class cache was stale

- **What broke:** the 0.3 run stopped `waiting-designer` on C1 and again on C3 after 2 fix rounds each: "Could not find type WelcomeOverlay" (then "PatchSlots"), `main.gd` / `flower_patch.gd` failing to load, and `tr(welcome_play)` returning the key. The fix rounds changed code that had no bug.
- **How noticed:** the blackboard's test output; Quinn's C1 fix-round reply named the stale global class cache.
- **Cause:** a step that adds a script with a new `class_name`, or a translation CSV row, needs Godot's import and class cache rebuilt; the step's `tests` check ran `godot_run.py unit start` without `--refresh`, so Godot never saw the new class or key.
- **How fixed:** C1 accepted with no code change after Rex ran `start --refresh` and the 7 tests went green (`_runs/20261122-132648/`, `04f72f9`).
- **Prevention:** `goal_agent.checks()` runs `godot_run.py --refresh unit start ...` every step (about 30 s). Test: the `--refresh` assert in `test_the_impact_list_briefs_quinn_beside_the_build` (66/66).
