---
id: L67
title: "L67 · C23 (popups to PopupLayer) accepted by hand on 8 tests; its tap-order bug failed C24"
description: "A structural hand-accept skipped the full suite; next goal inherited the bug"
date: 2026-12-02
cause: "Tests: slow, stale, weak or skipped"
noticed: orchestrator
prevention: open
status: "Open: a structural --accept needs the whole unit suite green first (planner job); `_tap_receivers()` test helper added"
---

# L67 · 2026-12-02 · C23 (popups to PopupLayer) accepted by hand on 8 tests; its tap-order bug failed C24

- **What broke:** C23 moved every popup onto a new CanvasLayer `PopupLayer` (60). I fixed its last failure by hand and ran `--accept` after `start` plus 8 named tests. C24 then failed two fix rounds on `t_hint_steps_follow_state_in_order_twice`: a real tap on the Shop's plant row did nothing. Patricia and Quinn guessed (bubble covering the row) and were wrong.
- **How noticed:** orchestrator: a temporary diag in the test listed the controls that received the press; it was `SummaryModal`, still open on `PopupLayer`.
- **Cause:** two Godot ordering rules the move changed, neither in any spec or test: (1) `_process` runs in tree order, and Bob put `PopupLayer` before `FarmUIRoot`, so the reparented hint bubble placed itself a frame before `farm_ui.gd` showed a toast (C23's own failure); (2) GUI input picking within one CanvasLayer follows tree order and ignores `z_index`, so a later-sibling `SummaryModal` took taps meant for the Shop sheet (z 51), which still drew on top. The [[test-speed-fixes]] rule (after a hand fix, run only the named tests) was right for a small fix but wrong for a structural one.
- **How fixed:** `hint.gd` sets `process_priority = 1` after the reparent; `shop_ui.gd` `_to_front()` moves the opened sheet, its dim and then the hint bubble last on `PopupLayer`; `ShopPanel`'s stretch anchors removed (they made `start` fail on Godot's anchor-size warning). New test helper `_tap_receivers(c)` in `test_helpers_4.gd`: a real tap that returns which controls received it, now in the failing test's diag.
- **Prevention:** open. Before `--accept` on a goal that moves nodes, adds a layer or reparents, the whole unit suite runs (`unit --time-scale 6 --shards 4`); a small fix keeps the named-tests rule. Any test of "a real tap did X" should put `_tap_receivers()` in its FAIL diag. A contract test that a popup opened last receives taps over other open popups.
