---
id: L38
title: "L38 · The style loop's first render failed on the laptop: no Godot import cache"
description: "The first render failed: no import cache"
date: 2026-11-20
cause: "Environment and platform"
noticed: check
prevention: open
status: "Open"
---

# L38 · 2026-11-20 · The style loop's first render failed on the laptop: no Godot import cache

- **What broke:** `style_loop.py farm-0-2-0` failed in round 1 (`Identifier "GameConfig" not declared`); two `godot_run.py` runs 4 s apart failed too (`test_journal.gd` unresolved, no journal `.translation`).
- **How noticed:** the loop's console and Rex's reports.
- **Cause:** `game/.godot/` did not exist after the 0.2 merge, and `godot_run.py`'s `refresh()` (`--quit-after 1500`) is too short to build the class cache and imports; `style_loop.py` has no refresh at all.
- **How fixed:** Patricia ran one `--headless --editor --path game --quit-after 3000` pass (no tracked file changed); the unit test then passed.
- **Prevention:** none yet (Still open): `refresh()` with a longer quit, or a full import when `.godot/` is missing, also called by `style_loop.py` before its first render.
