Goal agent run `0.3.6`, spec `game/specs/0.3.6-after-final-polish.md`, goal C8. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (). These existing tests read names it touches:
- `tests/test_helpers_7.gd` [unit]: `_cb_victory_waits` (shop_row)
- `tests/test_lidlock.gd` [unit]: `t_every_shop_row_with_a_png_shows_it_in_its_preview_tile_twice` (shop_row)
- `tests/test_previews.gd` [unit]: `t_preview_every_shop_row_has_tile_at_left_in_build_style_twice` (shop_row), `t_preview_quickbuy_bar_shows_next_rows_preview_at_bar_height_twice` (quickbuy_bar)
- `tests/test_reach.gd` [unit]: `t_quickbuy_preview_shows_icon_of_level_buy_gives_twice` (buy_gives)
- `tests/test_rowdesc.gd` [unit]: `t_rowdesc_every_shop_row_has_desc_and_note_en_fr_twice` (shop_row)
- `tests/test_ui_press.gd` [unit]: `t_shop_row_tap_in_first_visible_frame_of_the_slide_buys_twice` (shop_row)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
8. **Per-level Swarm icons** (swarm r1-b, the tightening ring; the designer: "I find it funny they are flying in a circle"). `swarm_1.png`..`swarm_10.png` were shot before the run (main session, 46fa91e, matched to the pick) from `props/previews/swarm_levels.tscn` with one group shown: levels 1-3 show `Level1`, 4-6 `Level4`, 7-9 `Level7`, 10 `Level10` (designer, 12/8: "step at each group"). The Shop row and the QuickBuy bar then show the icon of the level Buy gives, as the other per-level rows do.

Reply in at most 150 words: files changed, node names used, open questions.