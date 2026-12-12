Goal agent run `0.4`, spec `game/specs/0.4-full-automation.md`, goal C5. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/play_loop.gd` [play]: `_cpf` (grid_cols, grid_rows), `_jars_of` (frame_jars), `_turns_for` (frame_jars), `_run` (frame_jars)
- `tests/r4_measure.gd` [measure]: `_run` (frame_jars, grid_cols, grid_rows)
- `tests/snapshot_pop.gd` [snapshot]: `_run` (frame_jars)
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_harvest_and_back_same_frame_and_two_frames_hint_off_on_twice` (full_hive), `t_adv_tap_back_or_app_pause_while_camera_moves_ends_in_a_legal_pose_hint_off_on_twice` (full_hive)
- `tests/test_base.gd` [unit]: `_cpf` (grid_cols, grid_rows), `_cell_value` (frame_jars), `_jars_of` (frame_jars), `_hive_jars` (frame_jars), `_turns_for` (frame_jars)
- `tests/test_bottling.gd` [unit]: `t_bottling_35_single_cells_is_2_jars` (frame_jars)
- `tests/test_carried_a.gd` [unit]: `t_journal_icon_clears_shop_button_skip_icon_hive_count_and_anchors` (full_hive)
- `tests/test_carried_c.gd` [unit]: `t_fork_icon_has_fork_shape_and_no_harvest_text` (full_hive), `t_harvest_fill_rises_with_hive_and_stays_behind_fork` (full_hive)
- `tests/test_carried_d.gd` [unit]: `t_check_panel_settings_and_journal_toast_waits_hint_hides_close_reopen` (full_hive)
- `tests/test_centrifuge.gd` [unit]: `t_bucket_capacity_and_states` (cells_per_frame), `t_melt_fill_tracks_held_spin_time_at_every_gearing_level_twice` (turns_needed), `t_heap_volume_falls_in_step_with_melt_fraction_twice` (turns_needed)
- `tests/test_combs.gd` [unit]: `_total_cells` (cells_per_frame), `t_combs_visible_in_hive` (cell_value)
- `tests/test_dev.gd` [unit]: `t_dev_save_reset_roundtrip` (game_config), `t_dev_save_only_edited_values` (game_config), `t_dev_user_file_ignored_when_off` (game_config), `t_dev_ui_bounds_collects_controls` (full_hive)
- `tests/test_economy.gd` [unit]: `t_config_values` (frame_jars, grid_cols, grid_rows), `t_config_placeholders_marked` (frame_jars, game_config), `t_retired_api_gone` (cell_value), `t_config_011` (game_config), `t_config_012` (game_config)
- `tests/test_fork.gd` [unit]: `_fork_setup` (full_hive), `t_fork_post_auto_yield_bonus` (cell_value)
- `tests/test_fork_return.gd` [unit]: `t_fork_returns_to_icon_twice` (full_hive)
- `tests/test_gearing.gd` [unit]: `_base_turns` (frame_jars), `t_gearing_turns_by_level` (turns_needed), `t_gearing_own_motor_cut` (turns_needed)
- `tests/test_helpers_1.gd` [unit]: `_full_hive_frozen` (full_hive), `_scrape_back_in_pop` (full_hive)
- and 43 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
5. **Deep Frame: more jars per frame** (roadmap row 5; GDD §3 Tree B: "Increases frame capacity from 2 jars to 5 jars per frame (10 to 25 jars per full hive) ... (base cost $150, 1.45x growth, max level 3)"). Today every frame holds `frame_jars` 2 jars (`game_config.gd`:10) over `grid_cols` × `grid_rows` cells (:25-26; `cells_per_frame`, :294), so a cell is worth `cell_value()` (:299), a full hive's `capacity` is 10 jars (`hive.gd`:48), and `centrifuge.gd` `turns_needed` (:250) reads `frame_jars` too. The hive allocates its frames once (`hive.gd` `_init` and `_alloc`, :57-70). After this change a `deep_frame` row (`deep_frame_base_cost` $150, `deep_frame_cost_growth` 1.45, `deep_frame_max_level` 3) sits in the Hive tab and among the first zoom's Tools rows. Jars per frame are `frame_jars + deep_frame_jars_per_level × level` (`deep_frame_jars_per_level` 1: 2, 3, 4, 5 jars, so 10 to 25 per full hive), and every reader of the per-frame jars (`cell_value`, `capacity`, `turns_needed`) uses that value. On a purchase the hive rebuilds its frames at the new size keeping its stored jars (within one cell's worth); while a frame is raised in the zoom the rebuild waits until the zoom ends.

Reply in at most 150 words: files changed, node names used, open questions.