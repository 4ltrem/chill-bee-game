Goal agent run `0.3.5`, spec `game/specs/0.3.5-juice-pass.md`, goal C7. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/play_loop.gd` [play]: `_run` (MoneyLabel)
- `tests/r4_measure.gd` [measure]: `_run` (cell_scraped)
- `tests/snapshot_pop.gd` [snapshot]: `_process` (cell_scraped)
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_skip_and_buy_exact_price_and_one_less_hint_off_on_twice` (patch_slots), `t_adv_victory_with_shop_open_waits_then_shows_hint_off_on_twice` (ShopPanel)
- `tests/test_audio.gd` [unit]: `_au_open` (SettingsPanel), `_au_row_label` (SettingsPanel), `t_settings_sound_music_switches_mute_own_bus_only_twice` (SettingsPanel)
- `tests/test_bottling.gd` [unit]: `t_bottling_timing` (jar_bottled), `t_bottling_time_is_live` (jar_bottled), `t_bottling_floor_and_leftover_carry` (jar_bottled), `t_bottling_starts_by_itself` (jar_bottled), `t_no_continue_button` (farm_ui)
- `tests/test_camera.gd` [unit]: `_icon_target` (floating_icon), `t_camera_harvest_zoom_offset_moves_fork` (floating_icon), `t_camera_second_stop_hud_clear` (floating_icon), `t_camera_back_from_second_stop` (MoneyLabel, farm_ui)
- `tests/test_carried_a.gd` [unit]: `t_pill_no_button_farm_view_only_money_stays_only_shop_button_opens_shop_twice` (MoneyLabel), `t_journal_icon_hidden_before_thriving_opens_entry_not_shop_hidden_in_zooms_twice` (JournalPanel), `t_journal_icon_clears_shop_button_skip_icon_hive_count_and_anchors` (floating_icon)
- `tests/test_carried_c.gd` [unit]: `t_harvest_fill_rises_with_hive_and_stays_behind_fork` (floating_icon)
- `tests/test_carried_d.gd` [unit]: `t_gear_top_right_at_least_120_clear_of_skip_pill_and_money` (MoneyLabel), `t_check_panel_settings_and_journal_toast_waits_hint_hides_close_reopen` (JournalPanel, SettingsPanel), `t_victory_waits_for_journal_and_settings_panel_then_shows_twice` (JournalPanel, SettingsPanel)
- `tests/test_dev.gd` [unit]: `t_dev_bottling_seconds` (jar_bottled), `t_dev_ui_bounds_collects_controls` (MoneyLabel)
- `tests/test_fork.gd` [unit]: `_fork_setup` (cell_scraped)
- `tests/test_fork_return.gd` [unit]: `t_fork_icon_first_zoom_fork_out_of_circle_and_back_press_during_return_restarts_twice` (floating_icon)
- `tests/test_gearing.gd` [unit]: `t_gearing_second_crank_late_clock_turns_gears_and_pours` (jar_bottled), `t_gearing_bottling_time_unchanged` (jar_bottled)
- `tests/test_habitat.gd` [unit]: `t_habitat_pill_order_plus_opens_shop_twice` (ShopPanel), `t_bumble_visitor_toast_journal_unlock_twice` (JournalPanel, ShopPanel), `t_patch_plant_steps_group_health_twice` (patch_slots), `t_skip_icon_reaches_thriving_free_twice` (patch_slots)
- `tests/test_habitat_bar.gd` [unit]: `t_habitat_bar_pill_clears_gear_skip_icon_and_money_at_720_twice` (MoneyLabel)
- `tests/test_helpers_1.gd` [unit]: `_bottle_out` (jar_bottled), `_mk_icon_rig` (floating_icon), `_scrape_back_in_pop` (MoneyLabel)
- `tests/test_helpers_4.gd` [unit]: `_hi_sheet_open` (ShopPanel)
- `tests/test_helpers_5.gd` [unit]: `_tl_sheet_open` (ShopPanel)
- and 44 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
7. **UI press, icon pop-in, bob and sheet slide** (rank 5; rows 11-12; `UI_DESIGN.md` rule 11). Today buttons don't move on press, floating icons appear at once, and sheets appear at once. After this change:
   - a pressed button's drawn part squashes to `button_press_scale` (0.95) and back over `button_press_seconds` (0.08); **its touch rect never shrinks** (V11);
   - a floating icon (Harvest, Spin, Sell, the fork from 0.3.3 item 13) pops in with an overshoot over `icon_pop_in_seconds` (0.18; info cue) and then bobs `icon_bob_amplitude_px` (4 px, period `icon_bob_seconds` 2.0); the bob moves the drawn part only, the touch rect and the hint bubble's tail anchor stay at the rest position, and two icons' drawn circles never meet during a bob (V13); the full Harvest circle keeps its existing pulse;
   - a sheet (`ShopPanel`, `JournalPanel`, `SettingsPanel`) slides up over the dimmed farm over `sheet_slide_seconds` (0.2; info cue) and takes input from its first frame; item 23's draw order holds throughout the slide.

Reply in at most 150 words: files changed, node names used, open questions.