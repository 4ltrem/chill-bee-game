Goal agent run `0.4`, spec `game/specs/0.4-full-automation.md`, goal C13. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia, Bob). These existing tests read names it touches:
- `tests/test_autosell.gd` [unit]: `_autosell_level` (faster_delivery)
- `tests/test_carried_a.gd` [unit]: `t_phase2_toast_shows_and_reset_habitat_empties_queue` (faster_delivery)
- `tests/test_carried_b.gd` [unit]: `t_shop_sheet_rows_header_tabs_on_screen_no_overlap_every_tab` (faster_delivery), `t_shop_compact_layout_lists_all_eight_rows_no_tabs` (faster_delivery)
- `tests/test_delivery.gd` [unit]: `_delivery_level` (faster_delivery), `t_delivery_look_groups_by_level` (faster_delivery), `t_delivery_trip_time_by_level` (faster_delivery), `t_delivery5_economy_max_level_is_config_and_five` (faster_delivery), `t_delivery5_groups_shown_level5_only_at_max_and_levels_below_unchanged` (faster_delivery), `t_delivery5_trip_seconds_at_max_level_follows_the_rule` (faster_delivery)
- `tests/test_fork.gd` [unit]: `_fork_setup` (heated_fork), `t_fork_reach_by_level` (heated_fork), `t_fork_post_auto_yield_bonus` (heated_fork)
- `tests/test_fork_icon.gd` [unit]: `t_fork_icon_ring_centre_on_tines_footprint_at_levels_1_mid_max_twice` (heated_fork)
- `tests/test_helpers_12.gd` [unit]: `_rd_distinct_cfg` (deep_frame), `_rd_number` (deep_frame)
- `tests/test_helpers_20.gd` [unit]: `_ic_px` (heated_fork)
- `tests/test_helpers_5.gd` [unit]: `_tl_want_ids` (heated_fork, spigot_flow)
- `tests/test_helpers_7.gd` [unit]: `_cb_victory_waits` (deep_frame, faster_delivery, heated_fork, shop_ui, spigot_flow)
- `tests/test_helpers_8.gd` [unit]: `_qb_open` (faster_delivery), `_qb_quick_note` (shop_ui)
- `tests/test_phase.gd` [unit]: `_rich_with_delivery` (faster_delivery), `t_phase2_auto_sell_sets_once_toast_once` (faster_delivery)
- `tests/test_pour.gd` [unit]: `t_pour_stream_follows_spigot_flow_gone_after_fill_and_landing_jar_squashes_twice` (spigot_flow)
- `tests/test_quickbuy.gd` [unit]: `t_quickbuy_title_reads_the_row_name_en_fr_above_the_preview` (shop_ui), `t_quickbuy_name_label_is_row_note_not_row_name_en_fr_after_buy_twice` (shop_ui)
- `tests/test_reach.gd` [unit]: `t_spigot_widens_per_level_and_jar_lands_under_tip_twice` (spigot_flow), `t_upgrade_rows_show_next_level_icon_plant_patch_single_twice` (spigot_flow), `t_reach_ring_size_equals_uncap_footprint_and_grows_with_level_twice` (heated_fork), `t_uncap_reach_is_an_ellipse_and_ring_semi_axes_equal_it_twice` (heated_fork)
- `tests/test_rowdesc.gd` [unit]: `t_rowdesc_tools_rows_have_desc_and_note_en_fr_twice` (tools_rows)
- `tests/test_sfx.gd` [unit]: `t_sfx_real_drag_over_three_cells_uncap_pops_gapped_and_cells_land_twice` (over_three)
- `tests/test_shop.gd` [unit]: `_reach_thriving` (deep_frame, faster_delivery, heated_fork, spigot_flow), `t_shop_buy_deducts_and_levels` (faster_delivery), `t_shop_buttons_disabled_unaffordable_maxed_locked` (faster_delivery), `t_shop_rows_order_and_level_text` (faster_delivery), `t_shop_auto_sell_locked_until_delivery_1` (faster_delivery), `t_shop_no_row_overlaps_other_controls` (faster_delivery), `t_shop_seven_rows_on_screen_no_scroll` (faster_delivery)
- `tests/test_spigot.gd` [unit]: `_spigot_level` (spigot_flow)
- and 8 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
13. **The Shop's Tree B rows split over three tabs** (designer 12/12, AskUserQuestion during the 0.4 run: "split the tab", then "3 tabs, 5/3/3"; the 0.4 rows no longer fit one tab at 720×1280, and on 12/6 the designer moved the sheet top to 120 so a tab fits without scrolling). Today `shop_ui.gd` `TAB_IDS` (:92) is bees, hive, habitat, research, refinery, and `TAB_OF` (:93-97) puts heated_fork, gearing, spigot_flow, faster_delivery, deep_frame and auto_sell in hive. After this change the tabs are, in order, Bees, Hive, Machines, Sales, Habitat, Research, Refinery. Hive holds Heated Fork, Long Fork, Deep Frame, Overflow Storage and Centrifuge Gearing; Machines holds the motor, the auto-scraper and Spigot Flow; Sales holds Faster Delivery, Auto-Sell and Artisanal Branding. No tab holds more than 5 rows, so every row of every tab is whole on screen at 720×1280 without scrolling. The tab row keeps its ScrollContainer (12/6), so seven tab names may scroll sideways; the tab names (EN and FR) are placeholders the designer confirms at play-test. The Tools rows in the zooms are unchanged by this item.

Reply in at most 150 words: files changed, node names used, open questions.