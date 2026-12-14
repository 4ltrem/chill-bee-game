Goal agent run `0.3.6`, spec `game/specs/0.3.6-after-final-polish.md`, goal C11. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia, Bob). These existing tests read names it touches:
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_skip_and_buy_exact_price_and_one_less_hint_off_on_twice` (patch_slots, plant_patch), `t_adv_toast_queued_with_each_panel_open_waits_or_is_seen_then_shows_full_time_hint_off_on_twice` (plant_patch)
- `tests/test_carried_a.gd` [unit]: `t_phase2_toast_shows_and_reset_habitat_empties_queue` (plant_patch)
- `tests/test_carried_c.gd` [unit]: `t_dev_reset_habitat_and_unlock_journal_buttons_twice` (plant_patch)
- `tests/test_carried_d.gd` [unit]: `t_french_switch_updates_farm_labels_open_shop_rows_and_showing_toast_at_once_twice` (plant_patch)
- `tests/test_habitat.gd` [unit]: `t_patch_plant_steps_group_health_twice` (patch_slots, plant_patch), `t_skip_icon_reaches_thriving_free_twice` (patch_slots)
- `tests/test_helpers_11.gd` [unit]: `_rc_icon` (plant_patch), `_rc_tile_shows` (tile_shows), `_rc_set_levels` (plant_patch), `_rc_shop_problems` (PreviewTile, plant_patch, tile_shows)
- `tests/test_helpers_12.gd` [unit]: `_rd_distinct_cfg` (plant_patch), `_rd_number` (plant_patch)
- `tests/test_helpers_4.gd` [unit]: `_hi_select_habitat` (plant_patch), `_hi_targets` (plant_patch), `_hi_walk` (plant_patch)
- `tests/test_helpers_7.gd` [unit]: `_cb_buy_patch_in_shop` (plant_patch), `_cb_victory_waits` (plant_patch, shop_row)
- `tests/test_helpers_8.gd` [unit]: `_qb_max` (patch_slots, plant_patch), `_qb_cost` (plant_patch), `_qb_quick_note` (shop_ui)
- `tests/test_helpers_9.gd` [unit]: `_pv_tile` (PreviewTile), `_pv_row_problems` (PreviewTile), `_pv_style_problems` (PreviewTile)
- `tests/test_hint.gd` [unit]: `t_hint_shop_only_plant_above_sheet_ends_on_patch` (plant_patch)
- `tests/test_lidlock.gd` [unit]: `t_every_shop_row_with_a_png_shows_it_in_its_preview_tile_twice` (PreviewTile, shop_row, tile_shows)
- `tests/test_previews.gd` [unit]: `t_preview_every_shop_row_has_tile_at_left_in_build_style_twice` (shop_row), `t_preview_quickbuy_bar_shows_next_rows_preview_at_bar_height_twice` (PreviewTile, quickbuy_bar)
- `tests/test_quickbuy.gd` [unit]: `t_quickbuy_patch_from_bar_health_toast_at_once_seen_twice` (plant_patch), `t_quickbuy_patch_from_bar_ends_hint` (plant_patch), `t_quickbuy_clears_shop_journal_sell_hive_count_toast_and_hint_at_720` (plant_patch), `t_quickbuy_title_reads_the_row_name_en_fr_above_the_preview` (PreviewTile, shop_ui), `t_quickbuy_name_label_is_row_note_not_row_name_en_fr_after_buy_twice` (shop_ui)
- `tests/test_reach.gd` [unit]: `t_upgrade_rows_show_next_level_icon_plant_patch_single_twice` (plant_patch), `t_quickbuy_preview_shows_icon_of_level_buy_gives_twice` (plant_patch, tile_shows)
- `tests/test_rowdesc.gd` [unit]: `t_rowdesc_every_shop_row_has_desc_and_note_en_fr_twice` (shop_row)
- `tests/test_shop.gd` [unit]: `_reach_thriving` (plant_patch), `t_shop_rows_order_and_level_text` (plant_patch)
- `tests/test_tools.gd` [unit]: `t_tools_leaves_shop_tab_alone_twice` (plant_patch)
- `tests/test_ui_press.gd` [unit]: `t_shop_row_tap_in_first_visible_frame_of_the_slide_buys_twice` (shop_row)
- and 2 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
11. **The Plant patch tile shows the patch number** (designer, 12/8: "keep the original flower_patch icon and show the patch number in the preview's upper-right corner"). Today the Plant patch row's `PreviewTile` shows `plant_patch.png` and no number. After this change a number sits in the tile's upper-right corner, on the Shop row and on the QuickBuy bar when Plant patch is the next buy. It is the patch Buy would give: owned + 1 (designer, 12/8), and at the max (`patch_slots`) it shows the max. It updates when a patch is bought. Its size and colour are placeholders the designer confirms at play-test; it reads at the 144 px tile size and uses a STYLE_GUIDE palette token.

Reply in at most 150 words: files changed, node names used, open questions.