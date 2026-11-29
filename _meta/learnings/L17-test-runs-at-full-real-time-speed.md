---
id: L17
title: "L17 · Test runs at full real-time speed, one test cut off by the 15-minute cap"
description: "Tests ran at real-time speed and hit the 15-minute cap"
date: 2026-11-08
cause: "Tests: slow, stale, weak or skipped"
noticed: designer
prevention: rule
status: "Rule: fast flags"
---

# L17 · 2026-11-08 · Test runs at full real-time speed, one test cut off by the 15-minute cap

- **What broke:** three `godot_run.py unit start` runs took 14m52s–15m each; the third hit `godot_run`'s 15-minute timeout and never ran `t_paused_crank_never_finishes_in_farm_view` (177 of 178 reported).
- **How noticed:** Rex reported TIMEOUT; the designer asked "why does it take 15 minutes".
- **Cause:** the orchestrator briefed Rex with the plain command, without the fast settings approved on 2026-11-06 (`CB_TIME_SCALE=6 CB_SKIP_X1=1` for checkpoints, `CB_ONLY` while iterating); the suite has grown to about 15 minutes at real time.
- **How fixed:** the cut-off test re-ran alone with `CB_ONLY` (pass); the rule is now the `test-speed-fixes` memory's index line.
- **Prevention:** a memory rule only, so it can be missed again; a code guard (fast settings as `godot_run.py`'s default, plain speed opt-in) is listed under Still open.
