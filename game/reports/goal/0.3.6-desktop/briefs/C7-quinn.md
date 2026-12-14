Goal agent run `0.3.6`, spec `game/specs/0.3.6-after-final-polish.md`, goal C7. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/test_flight_icons.gd` [unit]: `t_flight_icon_path_is_flight_n_for_each_level_buy_gives_and_file_exists_twice` (buy_gives)
- `tests/test_fork_icon.gd` [unit]: `t_fork_icon_ring_centre_on_tines_footprint_levels_one_three_five_twice` (snap_recipes, upgrade_levels)
- `tests/test_helpers_12.gd` [unit]: `_rd_distinct_cfg` (spigot_flow), `_rd_number` (spigot_flow)
- `tests/test_helpers_20.gd` [unit]: `_fi_px` (snap_recipes, upgrade_levels)
- `tests/test_helpers_5.gd` [unit]: `_tl_want_ids` (spigot_flow)
- `tests/test_helpers_7.gd` [unit]: `_cb_victory_waits` (shop_row, spigot_flow)
- `tests/test_lidlock.gd` [unit]: `t_every_shop_row_with_a_png_shows_it_in_its_preview_tile_twice` (shop_row)
- `tests/test_patch_number.gd` [unit]: `t_patch_number_shop_row_is_owned_plus_one_and_max_at_max_after_a_buy_twice` (shop_row), `t_patch_number_quickbuy_bar_is_owned_plus_one_and_follows_each_buy_twice` (quickbuy_bar)
- `tests/test_pour.gd` [unit]: `t_pour_stream_follows_spigot_flow_gone_after_fill_and_landing_jar_squashes_twice` (spigot_flow)
- `tests/test_previews.gd` [unit]: `t_preview_every_shop_row_has_tile_at_left_in_build_style_twice` (shop_row), `t_preview_quickbuy_bar_shows_next_rows_preview_at_bar_height_twice` (quickbuy_bar)
- `tests/test_reach.gd` [unit]: `t_spigot_widens_per_level_and_jar_lands_under_tip_twice` (spigot_flow), `t_upgrade_rows_show_next_level_icon_plant_patch_single_twice` (spigot_flow), `t_quickbuy_preview_shows_icon_of_level_buy_gives_twice` (buy_gives)
- `tests/test_rowdesc.gd` [unit]: `t_rowdesc_every_shop_row_has_desc_and_note_en_fr_twice` (shop_row)
- `tests/test_shop.gd` [unit]: `_reach_thriving` (spigot_flow)
- `tests/test_spigot.gd` [unit]: `_spigot_level` (spigot_flow), `t_spigot_cost_floor_levels` (spigot_flow), `t_spigot_bottling_time_by_level` (spigot_flow), `t_spigot_jar_flight_unchanged` (spigot_flow)
- `tests/test_swarm_icons.gd` [unit]: `t_swarm_icon_path_is_swarm_n_for_each_level_buy_gives_and_file_exists_twice` (buy_gives)
- `tests/test_tools.gd` [unit]: `t_tools_second_stop_sheet_gearing_spigot_buy_blocks_exits_twice` (spigot_flow)
- `tests/test_ui_press.gd` [unit]: `t_shop_row_tap_in_first_visible_frame_of_the_slide_buys_twice` (shop_row)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
7. **Spigot Flow icons for the three levels.** `spigot_flow_1..3.png` were reshot before the run from `props/spigot_levels.tscn`, standalone at one scale (main session, `ac36805`; recipe `upgrade_levels` in `_tools/snap_recipes.json`). The Shop row and the QuickBuy bar show `spigot_flow_<n>` for the level Buy gives (1-3), as the other per-level rows do. `spigot_flow_4.png` and `spigot_flow_5.png` (the retired widening) are deleted with their `.import` files once nothing refers to them. The level-0 icon `spigot_flow.png` stays.

Reply in at most 150 words: files changed, node names used, open questions.