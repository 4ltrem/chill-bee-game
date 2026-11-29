---
id: L25
title: "L25 · The first UI mockups redrew the harvest loop instead of using the game's shots"
description: "UI mockups redrew screens the game already had"
date: 2026-11-09
cause: "Design canvas work"
noticed: designer
prevention: rule
status: "Rule: start from real shots"
---

# L25 · 2026-11-09 · The first UI mockups redrew the harvest loop instead of using the game's shots

- **What broke:** the first boards were drawn from scratch, including the harvest screens the game already has, with a bottom navigation bar.
- **How noticed:** the designer: "screens were being invented for the harvest loop which we already know, use the screenshots we already have and build the UI on top, icons over the screen are preferred over a navigation bar". The designer also said "stop" mid-run.
- **Cause:** the brief started from the GDD's screen list, not from what the build already shows.
- **How fixed:** the canvas was rebuilt on `game/reports/votes/spin/round-1/c/` shots with floating icons; the invented boards were deleted.
- **Prevention:** `UI_DESIGN.md` rule 1: start every UI design from the latest scripted shots (`_tools/ui_shots.py`) and draw only the new UI on top.
