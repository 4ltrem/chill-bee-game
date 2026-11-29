---
id: L43
title: "L43 · The style loop's refiner broke more than it fixed: truck motion and size, jars, the Spin icon"
description: "The style refiner broke more than it fixed"
date: 2026-11-20
cause: "Agents working outside their brief"
noticed: designer
prevention: code
status: "Code: sandbox, motion guard, gate"
---

# L43 · 2026-11-20 · The style loop's refiner broke more than it fixed: truck motion and size, jars, the Spin icon

- **What broke:** in the first 0.2 style runs (`game/reports/style/0.2.0-farm/run-1`, `run-2`), Bob, fixing Vera's rows, shrank and moved the truck (0.93 to 0.7) and gave it a diagonal exit, enlarged the 7 crate jars until they overhung the crate, and moved the Spin icon. All of it was in `game/scenes/main.tscn` and two materials of the live game.
- **How noticed:** the designer, watching the renders ("Bob is breaking more than he's fixing"); then the unit suite caught the truck off its cell and the overhanging jars.
- **Cause:** the loop let Bob edit the live game with no check between rounds. Nothing kept motion, the size and place of props the designer had picked, or the UI (not Bob's folder) out of his reach, and Vera's rows invited shape and layout changes.
- **How fixed:** all of Bob's edits restored to HEAD (designer). `style_loop.py` now works on a sandbox copy (`_meta/sessions/runs/style-<slug>-run-N-sandbox/`) and ends with `sandbox.patch` for the designer. After each Bob turn, `guard_motion` puts back motion, picked-prop size and place, added parts on picked props and any UI change, and the unit suite runs on the copy, compared with a baseline run (a turn that fails is undone). UI rows go to Patricia (`UI_FIXER`).
- **Prevention:** `test_generate.py` StyleLoop cases (sandbox, guard, gate and undo; 79/79 when built, 91/91 now). The A6 demo run `0.2.0-farm/run-5` passed every gate and changed nothing in the game. Still open: the gate undoes a turn on a flaky timing test too (STYLE_LOOP.md, "limits").
