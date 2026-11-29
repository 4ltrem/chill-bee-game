---
id: L16
title: "L16 · A mutation passed because button placement depends on order"
description: "A mutation survived because placement depended on order"
date: 2026-11-08
cause: "Tests: slow, stale, weak or skipped"
noticed: check
prevention: code
status: "Code: both orders tested"
---

# L16 · 2026-11-08 · A mutation passed because button placement depends on order

- **What broke:** the item 20 mutation (Harvest treats Spin as a blocker again) survived `t_harvest_holds_anchor_spin_below`.
- **How noticed:** Rex's `mutate.py` run reported MISSED.
- **Cause:** `floating_icon.gd` nudges each icon against the others' current rects, so the result depends on which icon updates first. The test placed Spin first, where the old and new rules agree; in play Harvest went first and moved up.
- **How fixed:** the test places the icons in both orders (Harvest first included).
- **Prevention:** the mutation itself: it is caught only when the Harvest-first order is tested. Rule for Quinn's placement tests: any nudge between two controls is tested in both update orders.
