---
id: L5
title: "L5 · Test runs looked stalled (D90)"
description: "Test runs looked stalled"
date: 2026-11-05
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: designer
prevention: code
status: "Code: live progress (`live.py`)"
---

# L5 · 2026-11-05 · Test runs looked stalled (D90)

- **What broke / noticed:** 6-7 silent minutes per full run; the designer thought it had hung (again for goal_agent's own `godot_run.py unit` on 11-08).
- **Fix:** progress and per-test times in `godot_run.py`, `mutate.py`, `run_tests.gd`; `live.json` in the status line.
- **Prevention:** `_tools/live.py` (2026-11-21): every suite (with pass/fail counts as they come), check, commit and render is in `live.json`, each agent's tool calls in `live.log`; shown by the status line, `watch.py` and the side pane (`_tools/live-pane/`).
