---
id: L73
title: "L73 · 0.4 C1: typed arrays kept in a Dictionary and appended through a cast crashed Godot 4.2.1 with no log line"
description: "Typed Array inside a Dictionary, cast back and appended, silently crashed Godot 4.2.1"
date: 2026-12-12
cause: "Environment and platform"
noticed: orchestrator
prevention: code
status: "Code: gd_lint.py (goal_agent step check, pre-commit) FAILs on `as Array[T]` over a Dictionary index or inside a Dictionary literal; build plain local arrays and copy into typed members with assign()"
---

# L73 · 2026-12-12 · 0.4 C1: typed arrays kept in a Dictionary and appended through a cast crashed Godot 4.2.1

- **How noticed:** the 0.4 goal run stopped on C1 (Long Fork) after 2 fix rounds: `unit` ended with godot exit 3221225477 (0xC0000005) and no total line (`_runs/20261212-123924`); the last lines were ordinary PASS lines.
- **Cause:** `uncap_fork.gd` `_collect_head` built `{"meshes": [] as Array[MeshInstance3D], ...}` and appended through `(g["meshes"] as Array[MeshInstance3D]).append(...)`, then assigned the Dictionary values straight into typed members. Same family as L71: a Dictionary-held value pattern that Godot 4.2.1 crashes on with no script error.
- **How fixed:** main session (diagnosis before a third round): plain local arrays, a Dictionary built at the end, and `_head_meshes.assign(...)` / `_tine_meshes.assign(...)`. Rex: `start` PASS (`_runs/20261212-124437`), full sharded unit 426/428 with no crash (`-124459`; the 2 reds were unrelated and fixed in the same accept).
- **Prevention:** rule for game scripts on 4.2.1. Recheck after the Godot 4.7.2 upgrade with L71. Since df514d1 `_tools/gd_lint.py` catches it (goal_agent step check and pre-commit).
