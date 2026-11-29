---
id: L58
title: "L58 · model_snap.py's import pass hung on Godot 4.2.1"
description: "`model_snap.py`'s import pass hung on Godot 4.2.1"
date: 2026-11-26
cause: "Environment and platform"
noticed: designer
prevention: rule
status: "Rule: check flags against `godot --help`"
---

# L58 · 2026-11-26 · model_snap.py's import pass hung on Godot 4.2.1

- **What broke:** the first `model_snap.py` run (truck) wrote its PNG in seconds, then sat for 5 minutes on the import pass `godot --headless --path game --import` until the 300 s timeout.
- **How noticed:** the designer asked why the snap was so slow; the main session found the PNG written at 17:27 and two headless Godot processes started at 17:27:42 with `--import`.
- **Cause:** `--import` exists only from Godot 4.3. 4.2.1 (`--help` lists no such flag) ignores it and runs the main scene headless, which never quits. The plan's review had stated 4.2.1 had the flag, without running `--help`.
- **How fixed:** the import pass is `--headless --editor --quit-after 1500`, the pattern `godot_run.py:208` already used.
- **Prevention:** a plan that names a CLI flag checks it against `godot --help` for the version in `godot_path.py` before the build.
