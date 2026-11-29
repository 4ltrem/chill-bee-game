---
id: L37
title: "L37 · No test or build could run on the laptop: Godot's path was the desktop's"
description: "Godot's path was the desktop's"
date: 2026-11-17
cause: "Environment and platform"
noticed: designer
prevention: open
status: "Open (`godot_path.py`, unchecked)"
---

# L37 · 2026-11-17 · No test or build could run on the laptop: Godot's path was the desktop's

- **What broke:** `godot_run.py`, `build.py` and the other scripts, Bob's render command and the settings rules all named `C:\Users\mtrem\Desktop\Godot_v4.2.1-stable_win64_console.exe`, which exists only on the desktop.
- **How noticed:** the laptop handoff (D220, Still open) and the designer: "make it computer agnostic".
- **Cause:** the path was written by hand into each tool when there was one machine.
- **How fixed:** `_tools/godot_path.py` (the `GODOT` env var, then the repo-folder copy, then the desktop path); everything calls it (`8011388`, D225).
- **Prevention:** no tracked file names a machine's Godot path; not yet checked by script, and the branch is unmerged (Still open).
