Goal agent run `0.4`, spec `game/specs/0.4-full-automation.md`, goal C3. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia, Bob). These existing tests read names it touches:
- `tests/test_camera.gd` [unit]: `_first_zoom_setup` (first_zoom), `t_camera_first_zoom_cells` (first_zoom), `t_camera_harvest_zoom_offset_moves_fork` (first_zoom), `t_camera_first_zoom_in_frame` (first_zoom), `t_camera_first_zoom_v7` (first_zoom)
- `tests/test_carried_c.gd` [unit]: `t_back_button_leaves_first_zoom_and_second_stop_twice` (first_zoom)
- `tests/test_centrifuge.gd` [unit]: `t_scrape_overflow_fills_bucket_then_pile_gets_the_rest_twice` (accepts_cells), `t_fork_follows_finger_while_comb_inactive_and_release_returns_it_twice` (_unhandled_input)
- `tests/test_dev.gd` [unit]: `t_dev_save_reset_roundtrip` (game_config), `t_dev_save_only_edited_values` (game_config), `t_dev_user_file_ignored_when_off` (game_config), `t_dev_button_clear_of_hud` (first_zoom)
- `tests/test_economy.gd` [unit]: `t_config_placeholders_marked` (game_config), `t_config_011` (game_config), `t_config_012` (game_config)
- `tests/test_fork.gd` [unit]: `t_fork_post_auto_yield_bonus` (dev_own_auto_scraper), `t_fork_head_colour_by_level` (fork_head)
- `tests/test_fork_return.gd` [unit]: `t_fork_icon_first_zoom_fork_out_of_circle_and_back_press_during_return_restarts_twice` (first_zoom)
- `tests/test_habitat.gd` [unit]: `t_skip_icon_farm_view_only` (first_zoom)
- `tests/test_helpers_5.gd` [unit]: `_tl_want_ids` (long_fork)
- `tests/test_helpers_7.gd` [unit]: `_cb_victory_waits` (long_fork)
- `tests/test_helpers_8.gd` [unit]: `_qb_open` (long_fork)
- `tests/test_motor.gd` [unit]: `t_no_spin_first_zoom_without_motor` (first_zoom)
- `tests/test_playtest_b.gd` [unit]: `t_spin_circle_equals_fork_in_farm_view_and_first_zoom_glyph_inside` (first_zoom), `t_paused_crank_spin_in_first_zoom_reaches_second_stop_and_resumes_twice` (first_zoom)
- `tests/test_previews.gd` [unit]: `t_preview_tools_first_zoom_row_has_tile_twice` (first_zoom)
- `tests/test_rowdesc.gd` [unit]: `t_rowdesc_tools_rows_have_desc_and_note_en_fr_twice` (tools_rows)
- `tests/test_second_stop.gd` [unit]: `t_spin_icon_in_first_zoom` (first_zoom), `t_spin_from_first_zoom_goes_to_second_stop` (first_zoom)
- `tests/test_shop.gd` [unit]: `_shop_expect_cost` (long_fork), `_shop_one_time` (long_fork), `_shop_open_long_fork` (long_fork), `_reach_thriving` (long_fork), `t_shop_buy_deducts_and_levels` (long_fork), `t_shop_buttons_disabled_unaffordable_maxed_locked` (long_fork), `t_shop_auto_sell_locked_until_delivery_1` (locked_until, long_fork)
- `tests/test_shop_zoom.gd` [unit]: `t_shop_in_first_zoom_buy_blocks_input_closes_on_exit` (first_zoom)
- `tests/test_tools.gd` [unit]: `t_tools_icon_first_zoom_place_and_farm_view_twice` (first_zoom), `t_tools_first_zoom_sheet_fork_only_buy_blocks_exits_twice` (first_zoom)
- `tests/touch_windowed.gd` [touch]: `_run` (game_config)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
3. **The auto-scraper** (roadmap row 3; GDD §3 Automation: "the **auto-scraper** (the Long Fork mounted on a moving gantry, which uncaps frames by itself; unlocked after the Long Fork)"; "auto-scraper $400 (needs the Long Fork)"). Today no auto-scraper exists: `dev_own_auto_scraper` (`game_config.gd`:109) is read only by `honeycomb.gd` `post_auto_yield_multiplier` (:593), and cells are uncapped only by the player's drag in the first zoom (`honeycomb.gd` `_unhandled_input`, :394). After this change a one-time `auto_scraper` row (cost `auto_scraper_cost` $400, locked until the Long Fork is owned, gate line "Needs Long Fork") sits in the Shop's Machines tab (item 13) and among the first zoom's Tools rows. With it owned (bought, or the Dev toggle), whenever no zoom is open and a frame is completely Capped, the auto-scraper uncaps that whole frame once per `auto_scraper_seconds_per_frame` (placeholder 10.0 s, a little slower than a player's sweep): each cell is scraped through `Hive.scrape` and goes to the bucket while it accepts cells, else to the pile, as a scraped cell does today (`main.gd` `_on_cell_scraped`, :720). Opening the zoom pauses it; the player can still harvest by hand. Buying it sets phase 2 as item 2 does. The look: Bob's new `scenes/props/auto_scraper.tscn` (a colorbox gantry over the hive carrying a Long Fork head), placed on the hive, shown only while owned, its head moving across the hive once per frame it scrapes.

Reply in at most 150 words: files changed, node names used, open questions.