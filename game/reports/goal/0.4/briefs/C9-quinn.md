Goal agent run `0.4`, spec `game/specs/0.4-full-automation.md`, goal C9. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_harvest_and_back_same_frame_and_two_frames_hint_off_on_twice` (full_hive), `t_adv_tap_back_or_app_pause_while_camera_moves_ends_in_a_legal_pose_hint_off_on_twice` (full_hive)
- `tests/test_carried_a.gd` [unit]: `t_journal_icon_clears_shop_button_skip_icon_hive_count_and_anchors` (full_hive)
- `tests/test_carried_c.gd` [unit]: `t_fork_icon_has_fork_shape_and_no_harvest_text` (full_hive), `t_harvest_fill_rises_with_hive_and_stays_behind_fork` (full_hive)
- `tests/test_carried_d.gd` [unit]: `t_check_panel_settings_and_journal_toast_waits_hint_hides_close_reopen` (full_hive)
- `tests/test_dev.gd` [unit]: `t_dev_save_reset_roundtrip` (game_config), `t_dev_save_only_edited_values` (game_config), `t_dev_user_file_ignored_when_off` (game_config), `t_dev_ui_bounds_collects_controls` (full_hive)
- `tests/test_economy.gd` [unit]: `t_config_values` (overflow_hives), `t_config_placeholders_marked` (game_config, overflow_hives), `t_config_011` (game_config), `t_config_012` (game_config)
- `tests/test_fork.gd` [unit]: `_fork_setup` (full_hive)
- `tests/test_fork_return.gd` [unit]: `t_fork_returns_to_icon_twice` (full_hive)
- `tests/test_helpers_1.gd` [unit]: `_full_hive_frozen` (full_hive), `_scrape_back_in_pop` (full_hive)
- `tests/test_helpers_12.gd` [unit]: `_rd_distinct_cfg` (deep_frame), `_rd_number` (deep_frame)
- `tests/test_helpers_13.gd` [unit]: `_jc_harvest_to_sale` (full_hive), `_jc_uncap_pass` (full_hive)
- `tests/test_helpers_14.gd` [unit]: `_u3_open` (full_hive)
- `tests/test_helpers_3.gd` [unit]: `_zoom_open_main` (full_hive)
- `tests/test_helpers_5.gd` [unit]: `_tl_want_ids` (deep_frame)
- `tests/test_helpers_7.gd` [unit]: `_cb_victory_waits` (deep_frame)
- `tests/test_helpers_8.gd` [unit]: `_qb_all_anchors` (full_hive)
- `tests/test_hint.gd` [unit]: `t_hint_skip_ends_for_good_twice` (full_hive), `t_hint_shop_only_plant_above_sheet_ends_on_patch` (full_hive), `t_hint_hidden_under_journal_and_victory_twice` (full_hive)
- `tests/test_hive.gd` [unit]: `t_overflow_one_hive_then_pause` (overflow_hives), `t_lowered_frame_comes_back_empty_then_fills` (overflow_hives)
- `tests/test_playtest_a.gd` [unit]: `t_fork_fill_covers_whole_circle_at_full_hive` (full_hive)
- `tests/test_quickbuy.gd` [unit]: `t_quickbuy_patch_from_bar_ends_hint` (full_hive)
- `tests/test_second_stop.gd` [unit]: `t_icons_never_overlap` (full_hive), `t_icons_above_props` (full_hive)
- `tests/test_seeds.gd` [unit]: `_seed_second_stop` (full_hive), `_seed_bottling` (full_hive)
- `tests/test_shop.gd` [unit]: `_reach_thriving` (deep_frame)
- `tests/test_ui_placement.gd` [unit]: `_walk_views` (full_hive)
- and 11 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
9. **Overflow Storage** (roadmap row 8; GDD §3 Tree B: "Enlarges the free overflow buffer, so returning players have extra frames waiting to harvest", capacity and costs left open there and set below as placeholders; §2: "The free buffer holds one extra full hive (10 jars at base, growing with Deep Frame)"). Today the buffer holds `overflow_hives` 1 full hive (`game_config.gd`:11; `hive.gd` `overflow_capacity`, :52) and nothing enlarges it. After this change an `overflow_storage` row (placeholders erring slow: `overflow_storage_base_cost` $120, `overflow_storage_cost_growth` 1.40, `overflow_storage_max_level` 3) sits in the Hive tab (Shop only). The buffer holds `capacity × (overflow_hives + overflow_storage_hives_per_level × level)` jars (`overflow_storage_hives_per_level` 0.5: 1, 1.5, 2, 2.5 hives), so it grows with Deep Frame too. Honey already in the buffer is kept on a purchase.

Reply in at most 150 words: files changed, node names used, open questions.