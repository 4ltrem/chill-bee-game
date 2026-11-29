---
id: L29
title: "L29 · Icon geometry took many rounds when described in words"
description: "Icon geometry took many rounds in words"
date: 2026-11-09
cause: "Design canvas work"
noticed: designer
prevention: rule
status: "Rule: lettered variants with sliders"
---

# L29 · 2026-11-09 · Icon geometry took many rounds when described in words

- **What broke:** the Royal Jelly icon went through drop → dipper → dipper rotated → rotated 180° → nine variants → G+H mixes before it settled; the designer also named "H" when meaning "K" once.
- **How noticed:** the designer's comments on the canvas, one geometry change per round.
- **Cause:** angles, positions and "on top of" were guessed from words; each guess cost a full round.
- **How fixed:** a variants board with letters and live sliders (angle, crown drop, lift) on the candidate; the designer set the numbers by hand (K: 60°, 1.8, −2.6).
- **Prevention:** `UI_DESIGN.md` working rules: for any shape, angle, offset or size, show 3+ lettered variants and expose sliders; restate the chosen letter and values before applying it everywhere.
