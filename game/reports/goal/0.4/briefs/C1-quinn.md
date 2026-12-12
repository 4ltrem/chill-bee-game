Goal agent run `0.4`, spec `game/specs/0.4-full-automation.md`, goal C1. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia, Bob). These existing tests read names it touches:
- `tests/farm_input.gd` [unit]: `aim_offset` (uncap_ellipse)
- `tests/play_loop.gd` [play]: `_open_zoom` (fork_icon), `_run` (fork_icon)
- `tests/r4_measure.gd` [measure]: `_run` (fork_icon)
- `tests/snapshot_pop.gd` [snapshot]: `_run` (fork_icon)
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_harvest_and_back_same_frame_and_two_frames_hint_off_on_twice` (fork_icon), `t_adv_tap_back_or_app_pause_while_camera_moves_ends_in_a_legal_pose_hint_off_on_twice` (fork_icon)
- `tests/test_camera.gd` [unit]: `_icon_target` (fork_icon), `t_camera_harvest_zoom_offset_moves_fork` (fork_icon)
- `tests/test_carried_a.gd` [unit]: `t_journal_icon_clears_shop_button_skip_icon_hive_count_and_anchors` (fork_icon)
- `tests/test_carried_b.gd` [unit]: `t_shop_compact_layout_lists_all_eight_rows_no_tabs` (UPGRADE_IDS)
- `tests/test_carried_c.gd` [unit]: `t_fork_icon_has_fork_shape_and_no_harvest_text` (fork_icon), `t_harvest_fill_rises_with_hive_and_stays_behind_fork` (fork_icon), `t_back_button_leaves_first_zoom_and_second_stop_twice` (fork_icon)
- `tests/test_centrifuge.gd` [unit]: `t_fork_follows_finger_while_comb_inactive_and_release_returns_it_twice` (drag_point)
- `tests/test_dev.gd` [unit]: `t_dev_ui_bounds_collects_controls` (fork_icon)
- `tests/test_economy.gd` [unit]: `t_node_contract` (fork_icon), `t_retired_api_gone` (capped_cells)
- `tests/test_fork.gd` [unit]: `_fork_setup` (heated_fork), `t_fork_reach_by_level` (heated_fork), `t_fork_post_auto_yield_bonus` (heated_fork)
- `tests/test_fork_icon.gd` [unit]: `t_fork_icon_ring_centre_on_tines_footprint_at_levels_1_mid_max_twice` (fork_icon, heated_fork)
- `tests/test_fork_return.gd` [unit]: `_fork_return_run` (fork_icon), `_fo_placement` (fork_icon), `_fo_run` (drag_point, fork_icon), `t_fork_icon_first_zoom_fork_out_of_circle_and_back_press_during_return_restarts_twice` (fork_icon)
- `tests/test_habitat.gd` [unit]: `t_habitat_pill_order_plus_opens_shop_twice` (fork_icon)
- `tests/test_helpers_1.gd` [unit]: `_open_zoom` (fork_icon), `_scrape_back_in_pop` (fork_icon)
- `tests/test_helpers_20.gd` [unit]: `_ic_px` (heated_fork), `_ic_stage` (uncapping_fork)
- `tests/test_helpers_5.gd` [unit]: `_tl_want_ids` (heated_fork)
- `tests/test_helpers_7.gd` [unit]: `_cb_victory_waits` (heated_fork, shop_ui)
- `tests/test_helpers_8.gd` [unit]: `_qb_quick_note` (shop_ui)
- `tests/test_hint.gd` [unit]: `t_hint_skip_ends_for_good_twice` (fork_icon), `t_hint_shop_only_plant_above_sheet_ends_on_patch` (fork_icon)
- `tests/test_hive.gd` [unit]: `t_next_frame_to_harvest` (capped_cells)
- `tests/test_icons.gd` [unit]: `t_icon_touch_area_in_scene` (fork_icon)
- `tests/test_playtest_a.gd` [unit]: `t_fork_fill_covers_whole_circle_at_full_hive` (fork_icon), `t_floating_icon_circles_are_smooth` (fork_icon)
- and 33 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
1. **Long Fork: one sweep uncaps the whole frame** (roadmap row 1; GDD §2 Stage 1: "With the Long Fork (Tree B), tapping the fork icon hands the player the Long Fork, which uncaps the entire frame in one sweep."; §3 Tree B: "unlocks at Heated Fork level 3, one-time cost $200, provisional"). Today `Economy.UPGRADE_IDS` (`economy.gd`:61) has no Long Fork, and each drag point uncaps only the Capped cells inside the fork head's ellipse (`honeycomb.gd` `uncap_footprint`, :519, and `uncap_ellipse`, :542), which only Heated Fork's reach grows. After this change a one-time `long_fork` row (cost `long_fork_cost` $200, locked until Heated Fork reaches `long_fork_unlock_heated_level` 3, gate line "Needs Heated Fork 3") sits in the Shop's Hive tab after Heated Fork and among the first zoom's Tools rows (`shop_ui.gd` `_tools_ids`, :226). With it owned, every Capped cell in the same grid column as a cell the footprint covers uncaps too, so one stroke along the frame from its first column to its last uncaps every cell. Heated Fork's reach still applies; without the Long Fork nothing changes. The fork that grows out of the Harvest icon shows Bob's `LongHead` group (a colorbox head whose tines span the frame's rows) in place of `Head`, and the heat pulse tints it as it tints `Head`.

Reply in at most 150 words: files changed, node names used, open questions.