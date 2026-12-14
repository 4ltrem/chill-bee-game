Goal agent run `0.3.6`, spec `game/specs/0.3.6-after-final-polish.md`, goal C2. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/farm_input.gd` [unit]: `aim_offset` (uncap_ellipse)
- `tests/play_loop.gd` [play]: `_open_zoom` (fork_icon), `_run` (fork_icon)
- `tests/r4_measure.gd` [measure]: `_run` (fork_icon)
- `tests/snapshot_pop.gd` [snapshot]: `_run` (fork_icon)
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_harvest_and_back_same_frame_and_two_frames_hint_off_on_twice` (fork_icon), `t_adv_tap_back_or_app_pause_while_camera_moves_ends_in_a_legal_pose_hint_off_on_twice` (fork_icon)
- `tests/test_camera.gd` [unit]: `_icon_target` (fork_icon), `t_camera_harvest_zoom_offset_moves_fork` (fork_icon)
- `tests/test_carried_a.gd` [unit]: `t_journal_icon_clears_shop_button_skip_icon_hive_count_and_anchors` (fork_icon)
- `tests/test_carried_c.gd` [unit]: `t_fork_icon_has_fork_shape_and_no_harvest_text` (fork_icon), `t_harvest_fill_rises_with_hive_and_stays_behind_fork` (fork_icon), `t_back_button_leaves_first_zoom_and_second_stop_twice` (fork_icon)
- `tests/test_dev.gd` [unit]: `t_dev_ui_bounds_collects_controls` (fork_icon)
- `tests/test_economy.gd` [unit]: `t_node_contract` (fork_icon)
- `tests/test_fork.gd` [unit]: `_fork_setup` (heated_fork), `t_fork_reach_by_level` (heated_fork), `t_fork_post_auto_yield_bonus` (heated_fork)
- `tests/test_fork_return.gd` [unit]: `_fork_return_run` (fork_icon), `_fo_placement` (fork_icon), `_fo_run` (fork_icon), `t_fork_icon_first_zoom_fork_out_of_circle_and_back_press_during_return_restarts_twice` (fork_icon)
- `tests/test_habitat.gd` [unit]: `t_habitat_pill_order_plus_opens_shop_twice` (fork_icon)
- `tests/test_helpers_1.gd` [unit]: `_open_zoom` (fork_icon), `_scrape_back_in_pop` (fork_icon)
- `tests/test_helpers_11.gd` [unit]: `_rc_ring` (ReachRing)
- `tests/test_helpers_5.gd` [unit]: `_tl_want_ids` (heated_fork)
- `tests/test_helpers_7.gd` [unit]: `_cb_victory_waits` (heated_fork)
- `tests/test_hint.gd` [unit]: `t_hint_skip_ends_for_good_twice` (fork_icon), `t_hint_shop_only_plant_above_sheet_ends_on_patch` (fork_icon)
- `tests/test_icons.gd` [unit]: `t_icon_touch_area_in_scene` (fork_icon)
- `tests/test_playtest_a.gd` [unit]: `t_fork_fill_covers_whole_circle_at_full_hive` (fork_icon), `t_floating_icon_circles_are_smooth` (fork_icon)
- `tests/test_playtest_b.gd` [unit]: `t_spin_circle_equals_fork_in_farm_view_and_first_zoom_glyph_inside` (fork_icon)
- `tests/test_quickbuy.gd` [unit]: `t_quickbuy_patch_from_bar_ends_hint` (fork_icon)
- `tests/test_reach.gd` [unit]: `t_reach_ring_hidden_in_play_shown_in_ui_bounds_hidden_after_twice` (ReachRing), `t_reach_ring_size_equals_uncap_footprint_and_grows_with_level_twice` (heated_fork), `t_uncap_reach_is_an_ellipse_and_ring_semi_axes_equal_it_twice` (ReachRing, heated_fork, uncap_ellipse)
- `tests/test_second_stop.gd` [unit]: `t_second_stop_fork_icon_tap` (fork_icon), `_icons_state` (fork_icon)
- and 20 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
2. **The Heated Fork icon's ellipse sits on the tines** (after-final list: "Heated Fork icon ellipse a bit left of the tines"; play-test row 15c; the designer called the ellipse itself "good as is" on 12/6). Today, in the per-level icons `heated_fork_<level>.png` (`model_snap.py --recipe upgrades`, shot with no `Honeycomb`), `uncap_fork.gd` `_place_reach_box_alone` (:113) draws the `ReachRing` a little left of the tines' centre. In play, `_place_reach_box` (over `Honeycomb.uncap_ellipse()`) is right. After this change the ring's centre in each icon lies on the tines' footprint centre as the icon camera sees it, within 2 px at the icon's size. The ellipse's size and shape don't change. The main session reruns the icon recipe (through Rex) and compares the new icons with the old ones before calling the item done ([[look-before-done]]).

Reply in at most 150 words: files changed, node names used, open questions.