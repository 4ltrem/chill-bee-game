Goal agent run `0.4`, spec `game/specs/0.4-full-automation.md`, goal C6. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia, Bob). These existing tests read names it touches:
- `tests/play_loop.gd` [play]: `_cpf` (grid_rows), `_open_zoom` (zoom_size), `_run` (zoom_size)
- `tests/r4_measure.gd` [measure]: `_run` (grid_rows, min_cell_px, zoom_size)
- `tests/test_base.gd` [unit]: `_cpf` (grid_rows), `_cell_value` (cell_value)
- `tests/test_bottling.gd` [unit]: `t_bottling_35_single_cells_is_2_jars` (cell_value)
- `tests/test_camera.gd` [unit]: `_first_zoom_setup` (zoom_size), `t_camera_first_zoom_cells` (min_cell_px, zoom_size), `t_camera_first_zoom_in_frame` (FrameBar, zoom_framing, zoom_size), `t_camera_back_from_second_stop` (zoom_size)
- `tests/test_carried_c.gd` [unit]: `t_back_button_leaves_first_zoom_and_second_stop_twice` (zoom_size)
- `tests/test_combs.gd` [unit]: `t_combs_visible_in_hive` (cell_value), `t_combs_fill_frame_and_hive_whole` (FrameBar)
- `tests/test_dev.gd` [unit]: `t_dev_save_reset_roundtrip` (game_config), `t_dev_save_only_edited_values` (game_config), `t_dev_user_file_ignored_when_off` (game_config), `t_dev_panel_has_lid_values` (frame_rise, zoom_size)
- `tests/test_economy.gd` [unit]: `t_node_contract` (zoom_framing), `t_config_values` (grid_rows, min_cell_px, zoom_size), `t_config_placeholders_marked` (frame_rise, game_config, min_cell_px, zoom_size), `t_retired_api_gone` (cell_value), `t_node_contract_011` (zoom_framing, zoom_size), `t_config_011` (frame_rise, game_config, zoom_size), `t_node_contract_012` (zoom_framing), `t_config_012` (frame_rise, game_config, zoom_size)
- `tests/test_fork.gd` [unit]: `t_fork_post_auto_yield_bonus` (cell_value)
- `tests/test_helpers_1.gd` [unit]: `_cell_secs` (cell_value)
- `tests/test_helpers_10.gd` [unit]: `_adv_pose_problems` (zoom_size)
- `tests/test_helpers_12.gd` [unit]: `_rd_distinct_cfg` (deep_frame), `_rd_number` (deep_frame)
- `tests/test_helpers_5.gd` [unit]: `_tl_want_ids` (deep_frame)
- `tests/test_helpers_7.gd` [unit]: `_cb_victory_waits` (deep_frame)
- `tests/test_hive.gd` [unit]: `t_fill_time_level0` (cell_value), `t_hive_rate_is_live` (cell_value), `t_fill_in_order_slot_by_slot` (cell_value), `t_risen_frame_never_fills` (cell_value, risen_frame), `t_overflow_one_hive_then_pause` (cell_value), `t_scrape_value` (cell_value), `t_scrape_rules` (cell_value)
- and 21 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
6. **Deep Frame: deeper frames and the zoom framing** (roadmap row 5; GDD §3 Tree B: "Deep frames are twice as long as standard frames, so they fill more of the screen while uncapping"). Today a frame is `grid_rows` 2 rows deep (`game_config.gd`:26), it rises `frame_rise` 0.92 (:60), and the first zoom's ortho size is `zoom_size` 9.0 (:66; `main.gd` `zoom_size`, :735). After this change, from Deep Frame level 1 a frame has `grid_rows × deep_frame_rows_factor` rows (`deep_frame_rows_factor` 2, so 4), rises `deep_frame_rise` and is framed at `deep_frame_zoom_size` (placeholders Patricia sets so the whole risen frame and the bucket show at 720 × 1280 and no cell is drawn under `min_cell_px` 20 px). Cell value follows item 5's jars over the new cell count. Bob's `FrameBar` slots in `hive.tscn` get a deep version (`FrameBarDeep1`..`5`, colorbox, twice as long), shown from level 1. Level 0 looks as today.

Reply in at most 150 words: files changed, node names used, open questions.