Goal agent run `0.3.4`, spec `game/specs/0.3.4-audio.md`, goal C8. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/test_carried_a.gd` [unit]: `t_phase2_toast_shows_and_reset_habitat_empties_queue` (dev_button)
- `tests/test_carried_c.gd` [unit]: `_cc_buttons` (dev_button, dev_panel)
- `tests/test_carried_d.gd` [unit]: `t_no_listed_label_reads_english_in_french_language_names_untranslated_twice` (dev_button), `t_check_panel_settings_and_journal_toast_waits_hint_hides_close_reopen` (dev_button)
- `tests/test_dev.gd` [unit]: `t_dev_show_ui_bounds` (dev_panel), `t_dev_no_panel_when_off` (dev_panel), `t_dev_panel_when_on` (dev_panel), `t_dev_backquote_opens` (dev_panel), `t_dev_physical_key_toggles` (dev_panel), `t_dev_button_opens_panel` (dev_button, dev_panel), `t_dev_button_clear_of_hud` (dev_button), `t_dev_three_finger_opens` (dev_panel), `t_dev_actions` (dev_panel), `t_dev_ui_bounds_collects_controls` (dev_panel), `t_dev_panel_has_lid_values` (dev_panel)
- `tests/test_helpers_1.gd` [unit]: `_find_dev_panel` (dev_panel), `_mk_panel` (dev_panel)
- `tests/test_helpers_7.gd` [unit]: `_cb_dev_button` (dev_button, dev_panel), `_cb_english_in_french` (dev_panel)
- `tests/test_hint.gd` [unit]: `t_hint_skip_ends_for_good_twice` (dev_button, dev_panel)
- `tests/test_quickbuy.gd` [unit]: `t_dev_bottom_slot_button_switches_bar_and_shows_value_twice` (dev_button)
- `tests/test_reach.gd` [unit]: `t_reach_ring_hidden_in_play_shown_in_ui_bounds_hidden_after_twice` (dev_panel)
- `tests/test_speed.gd` [unit]: `_press_speed` (dev_panel), `t_speed_reset` (dev_panel)
- `tests/ui_bounds_pixels.gd` [ui]: `_run` (dev_panel)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
8. **Every sound in Dev, with a play button** (`dev-mode-and-pacing`: all tunables in config; `RECIPES.md`: a config value with its Dev row, a Dev button). The Dev panel gets a "Sounds" section: for each moment id, its `volume_db` and `pitch` as live rows and a ▶ button that plays it once through `SfxPlayer.play(id)` (variant folders play the next variant in name order, so every file can be heard), so the designer can tune by ear without playing the loop to that moment. The flat keys of items 3-6 (`sfx_drive_off_delay`, `sfx_thump_after_dig`, `sfx_crank_spin_db_range`, `sfx_bee_hum_many_bees`, `sfx_bee_hum_db_farm`, `sfx_meadow_gap_min`, `sfx_meadow_gap_max`, `sfx_bee_hum_db_hive`, `sfx_meadow_db`, `music_db`, `sfx_pool_size`) get ordinary Dev rows. A changed value applies to the next play (loops: at once).

Reply in at most 150 words: files changed, node names used, open questions.