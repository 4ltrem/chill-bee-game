---
id: L10
title: "L10 · A 90% comb-cover rule the pick itself broke (D169)"
description: "A spec coverage rule the pick itself broke"
date: 2026-11-08
cause: "Green checks, wrong result"
noticed: designer
prevention: rule
status: "Rule: check numbers against the pick"
---

# L10 · 2026-11-08 · A 90% comb-cover rule the pick itself broke (D169)

- **What broke:** agents grew cells past the frame to meet "cover 90%".
- **How noticed:** play-test; the r9-a pick covers only ~77%.
- **Cause:** a spec number never checked against the picked variant.
- **How fixed:** rule dropped; cells must lie inside the frame's inner rect at r9-a's proportion.
- **Prevention:** [[spec-consistency]]: check a spec number against the pick before adding it.
