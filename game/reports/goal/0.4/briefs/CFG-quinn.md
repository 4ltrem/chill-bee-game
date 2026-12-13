Goal agent run `0.4`, spec `game/specs/0.4-full-automation.md`, goal CFG. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/test_camera.gd` [unit]: `_go_second_stop` (dev_mode)
- `tests/test_carried_a.gd` [unit]: `t_phase2_toast_shows_and_reset_habitat_empties_queue` (dev_mode)
- `tests/test_carried_c.gd` [unit]: `t_dev_show_welcome_and_show_victory_buttons_show_their_overlays_twice` (dev_mode), `t_dev_plus_one_patch_free_and_health_almost_thriving_buttons_twice` (dev_mode), `t_dev_reset_habitat_and_unlock_journal_buttons_twice` (dev_mode)
- `tests/test_carried_d.gd` [unit]: `t_no_listed_label_reads_english_in_french_language_names_untranslated_twice` (dev_mode), `t_check_panel_settings_and_journal_toast_waits_hint_hides_close_reopen` (dev_mode)
- `tests/test_dev.gd` [unit]: `t_dev_show_ui_bounds` (dev_mode), `t_dev_mode_setting` (dev_mode), `t_dev_no_panel_when_off` (dev_mode), `t_dev_panel_when_on` (dev_mode), `t_dev_max_tap_rate` (dev_mode), `t_dev_bottling_seconds` (dev_mode), `t_dev_save_reset_roundtrip` (dev_mode), `t_dev_save_only_edited_values` (dev_mode), `t_dev_user_file_ignored_when_off` (dev_mode), `t_dev_backquote_opens` (dev_mode), `t_dev_physical_key_toggles` (dev_mode), `t_dev_button_opens_panel` (dev_mode), `t_dev_button_clear_of_hud` (dev_mode), `t_dev_three_finger_opens` (dev_mode), `t_dev_actions` (dev_mode), `t_dev_ui_bounds_collects_controls` (dev_mode), `t_dev_panel_has_lid_values` (dev_mode)
- `tests/test_economy.gd` [unit]: `t_config_012` (dev_mode)
- `tests/test_habitat_bar.gd` [unit]: `t_habitat_bar_label_and_fill_follow_health_at_start_patch_thriving_twice` (dev_mode)
- `tests/test_helpers_1.gd` [unit]: `_set_dev_mode` (dev_mode)
- `tests/test_hint.gd` [unit]: `t_hint_skip_ends_for_good_twice` (dev_mode)
- `tests/test_patch.gd` [unit]: `t_patch_dev_plant_adds_petals_health_at_once_and_bar_reaches_new_value_after_tween_twice` (dev_mode), `t_patch_shop_buy_and_skip_icon_also_burst_petals_and_tween_the_bar_twice` (dev_mode), `t_patch_bar_blossom_icon_bounces_once_and_returns_to_rest_twice` (dev_mode)
- `tests/test_quickbuy.gd` [unit]: `t_dev_bottom_slot_button_switches_bar_and_shows_value_twice` (dev_mode)
- `tests/test_reach.gd` [unit]: `t_reach_ring_hidden_in_play_shown_in_ui_bounds_hidden_after_twice` (dev_mode)
- `tests/test_sounds.gd` [unit]: `t_dev_sounds_every_play_button_adds_its_moment_id_to_played_twice` (dev_mode)
- `tests/test_speed.gd` [unit]: `_measure` (dev_mode), `t_speed_hotkeys` (dev_mode), `t_speed_tag` (dev_mode), `t_speed_reset` (dev_mode)
- `tests/ui_bounds_pixels.gd` [ui]: `_run` (dev_mode)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:


Reply in at most 150 words: files changed, node names used, open questions.