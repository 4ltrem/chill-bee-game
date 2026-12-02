Goal agent run `0.3.3`, spec `game/specs/0.3.3-playtest-fixes.md`, goal C21. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/play_loop.gd` [play]: `_open_zoom` (fork_icon), `_run` (fork_icon)
- `tests/r4_measure.gd` [measure]: `_run` (fork_icon)
- `tests/snapshot_pop.gd` [snapshot]: `_run` (fork_icon)
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_sell_and_summary_ok_pays_once_hint_off_on_twice` (show_hint), `t_adv_double_tap_harvest_and_back_same_frame_and_two_frames_hint_off_on_twice` (fork_icon, show_hint), `t_adv_double_tap_tools_back_spin_at_second_stop_same_frame_and_two_frames_hint_off_on_twice` (show_hint), `t_adv_tap_back_or_app_pause_while_camera_moves_ends_in_a_legal_pose_hint_off_on_twice` (fork_icon, show_hint), `t_adv_back_at_uncapping_crank_and_bottling_hint_off_on_twice` (show_hint), `t_adv_app_pause_at_uncapping_crank_and_bottling_hint_off_on_twice` (show_hint)
- `tests/test_base.gd` [unit]: `_mk_main` (show_hint)
- `tests/test_camera.gd` [unit]: `_first_zoom_setup` (first_zoom), `t_camera_first_zoom_cells` (first_zoom), `t_camera_first_zoom_in_frame` (first_zoom), `t_camera_first_zoom_v7` (first_zoom)
- `tests/test_carried_a.gd` [unit]: `t_journal_icon_clears_shop_button_skip_icon_hive_count_and_anchors` (fork_icon)
- `tests/test_carried_c.gd` [unit]: `t_fork_icon_has_fork_shape_and_no_harvest_text` (fork_icon), `t_harvest_fill_rises_with_hive_and_stays_behind_fork` (fork_icon), `t_probe_back_button_leaves_first_zoom_and_second_stop_twice` (first_zoom, fork_icon)
- `tests/test_dev.gd` [unit]: `t_dev_button_clear_of_hud` (first_zoom), `t_dev_ui_bounds_collects_controls` (fork_icon)
- `tests/test_economy.gd` [unit]: `t_node_contract` (fork_icon)
- `tests/test_fork_return.gd` [unit]: `_fork_return_run` (fork_icon)
- `tests/test_habitat.gd` [unit]: `t_habitat_pill_order_plus_opens_shop_twice` (fork_icon), `t_skip_icon_farm_view_only` (first_zoom)
- `tests/test_helpers_1.gd` [unit]: `_open_zoom` (anchor_ok, fork_icon), `_scrape_back_in_pop` (fork_icon)
- `tests/test_helpers_10.gd` [unit]: `_adv_farm` (show_hint)
- `tests/test_helpers_4.gd` [unit]: `_hi_setup` (show_hint), `_hi_key` (HintBubble), `_hi_tip` (HintBubble), `_hi_problems` (HintBubble), `_hi_covers` (HintBubble), `_hi_walk` (HintBubble, hint_crank)
- `tests/test_helpers_5.gd` [unit]: `_tl_place_problems` (HintBubble, hint_crank, hint_uncap)
- `tests/test_helpers_7.gd` [unit]: `_check_panel` (show_hint)
- `tests/test_hint.gd` [unit]: `t_hint_skip_ends_for_good_twice` (fork_icon), `t_hint_steps_follow_state_in_order_twice` (hint_crank), `t_hint_shop_only_plant_above_sheet_ends_on_patch` (HintBubble, fork_icon), `t_hint_leaving_shows_step_that_fits_twice` (hint_crank, hint_uncap)
- and 44 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
21. **The zoom-hint tests set aside from 0.3.2** (designer, 2026-11-29, from the 0.3.2 run's T8.1 stop; 0.3.2 item 8's test line). Quinn's two tests in `test_zoom_hint.gd` failed through 2 fix rounds and are set aside as `t_probe_zoom_hintlabel_hidden_while_capped_shows_all_uncapped_twice` and `t_probe_crank_label_reads_only_jar_count_bubble_keeps_hint_uncap_and_hint_crank_twice`, out of `run_tests.gd`. Failures: with `show_hint` true the first zoom shows no bubble (key `''`, so neither `hint_uncap` nor later `hint_crank`); after Back the fork icon is hidden (`visible=false`, `anchor_ok=true`), so the zoom can't reopen; `zoom_all_uncapped` stays 0.00 of 0.50 s. Patricia found `harvest_ui.gd` and `hint.gd` already as item 8 asks; dropping `_portrait()` changed nothing. Next: Quinn prints `HintBubble.state`/`step`/`_covered()`/`welcome_active()`, `ForkIcon.is_wanted()`/`disabled`, `main.zoom`/`resume_pending` after Back, and the cause is named (game or test). After this change both are renamed back with their `# goal T8.1` marks, listed in `run_tests.gd` and green, and the six item 8 mutations taken out with them (in `tests/mutations.json` at commit `e7a08bb`) are restored.

Reply in at most 150 words: files changed, node names used, open questions.