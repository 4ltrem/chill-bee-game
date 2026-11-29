---
id: L28
title: "L28 · A variant's large preview ignored the sliders its pill followed"
description: "A preview ignored the sliders its pill followed"
date: 2026-11-09
cause: "Design canvas work"
noticed: designer
prevention: open
status: "Open"
---

# L28 · 2026-11-09 · A variant's large preview ignored the sliders its pill followed

- **What broke:** on the Royal Jelly variants board, K's pill moved with the Tweaks sliders but the 120 px preview did not, though both used the same markup.
- **How noticed:** the designer: "the tweaks work to the pill but not the big icon".
- **Cause:** not confirmed; most likely the canvas dropped `{{hole}}` values interpolated inside an SVG `transform` string.
- **How fixed:** both previews now bind the whole `transform` value, computed in `renderVals()` (`kRotT`, `kCrownT`, `kLiftT`). Not yet confirmed by the designer.
- **Prevention:** `UI_DESIGN.md` canvas rule: bind whole attribute values from `renderVals()`, never interpolate inside SVG attribute strings (Still open until confirmed).
