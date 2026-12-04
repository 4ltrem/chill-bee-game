Goal agent run `0.3.5`, spec `game/specs/0.3.5-juice-pass.md`, goal C8. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/play_loop.gd` [play]: `_run` (MoneyLabel)
- `tests/r4_measure.gd` [measure]: `_run` (cell_scraped)
- `tests/snapshot_pop.gd` [snapshot]: `_process` (cell_scraped)
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_skip_and_buy_exact_price_and_one_less_hint_off_on_twice` (patch_slots, skip_icon)
- `tests/test_bottling.gd` [unit]: `t_bottling_timing` (jar_bottled), `t_bottling_time_is_live` (jar_bottled), `t_bottling_floor_and_leftover_carry` (jar_bottled), `t_bottling_starts_by_itself` (jar_bottled), `t_no_continue_button` (farm_ui)
- `tests/test_camera.gd` [unit]: `t_camera_back_from_second_stop` (MoneyLabel, farm_ui)
- `tests/test_carried_a.gd` [unit]: `t_pill_no_button_farm_view_only_money_stays_only_shop_button_opens_shop_twice` (MoneyLabel), `t_journal_icon_clears_shop_button_skip_icon_hive_count_and_anchors` (skip_icon)
- `tests/test_carried_d.gd` [unit]: `t_gear_top_right_at_least_120_clear_of_skip_pill_and_money` (MoneyLabel, skip_icon)
- `tests/test_dev.gd` [unit]: `t_dev_bottling_seconds` (jar_bottled), `t_dev_ui_bounds_collects_controls` (MoneyLabel)
- `tests/test_fork.gd` [unit]: `_fork_setup` (cell_scraped)
- `tests/test_gearing.gd` [unit]: `t_gearing_second_crank_late_clock_turns_gears_and_pours` (jar_bottled), `t_gearing_bottling_time_unchanged` (jar_bottled)
- `tests/test_habitat.gd` [unit]: `t_patch_plant_steps_group_health_twice` (patch_slots), `t_skip_icon_reaches_thriving_free_twice` (patch_slots, skip_icon), `t_skip_icon_farm_view_only` (skip_icon)
- `tests/test_habitat_bar.gd` [unit]: `t_habitat_bar_label_and_fill_follow_health_at_start_patch_thriving_twice` (habitat_bar), `t_habitat_bar_pill_clears_gear_skip_icon_and_money_at_720_twice` (MoneyLabel, habitat_bar, skip_icon)
- `tests/test_helpers_1.gd` [unit]: `_bottle_out` (jar_bottled), `_scrape_back_in_pop` (MoneyLabel)
- `tests/test_helpers_4.gd` [unit]: `_hi_dismiss_habitat` (hint_habitat), `_hi_wait_key` (hint_habitat)
- `tests/test_helpers_8.gd` [unit]: `_qb_max` (patch_slots)
- `tests/test_hint.gd` [unit]: `t_hint_waits_for_play_then_starts_twice` (hint_habitat), `t_hint_steps_follow_state_in_order_twice` (hint_habitat), `_hi_glow_shows` (glow_shows), `t_hint_habitat_step_glow_tap_timeout_shop_skip_off_twice` (glow_shows, hint_habitat)
- `tests/test_lidlock.gd` [unit]: `t_after_bottling_with_pile_spin_crank_tap_and_hold_do_nothing_until_lid_is_on_twice` (spin_speed)
- `tests/test_lids.gd` [unit]: `t_barrel_eases_to_stop` (spin_speed)
- `tests/test_loops.gd` [unit]: `t_sfx_crank_loop_plays_gearing_level_file_and_follows_spin_twice` (spin_speed)
- `tests/test_playtest_a.gd` [unit]: `t_gear_clears_pill_and_skip_hidden_in_both_zooms` (skip_icon)
- `tests/test_second_stop.gd` [unit]: `_icons_state` (skip_icon)
- `tests/test_sfx.gd` [unit]: `t_sfx_real_drag_over_three_cells_uncap_pops_gapped_and_cells_land_twice` (cell_scraped), `t_sfx_bottling_plays_lid_pop_then_jar_clink_on_landing_twice` (jar_bottled), `t_sfx_hint_appear_plays_once_per_new_step_twice` (hint_habitat)
- and 9 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
8. **Patch petals and the Habitat bar tween** (rank 6; rows 7-8). Today a patch grows in over `patch_grow_seconds` (`patch_slots.gd`) and the Habitat bar jumps to its new value. After this change a planted patch bursts `patch_petal_count` (6) petals (small `PlaneMesh`, one of the three petal materials at random) as it grows in, and the Habitat bar tweens to its new value over `habitat_bar_tween_seconds` (0.4; info cue) while its blossom icon bounces once. While 0.3.3 item 16's `hint_habitat` glow shows, the bar adds no second pulse. Health is read from Economy, never from the bar's drawn width. The toast's timing is unchanged; the skip icon and Dev plant also trigger the petals.

Reply in at most 150 words: files changed, node names used, open questions.