Goal agent run `0.4`, spec `game/specs/0.4-full-automation.md`, goal C11. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/play_loop.gd` [play]: `_run` (base_seconds_per_jar)
- `tests/r4_measure.gd` [measure]: `_run` (base_seconds_per_jar)
- `tests/snapshot_pop.gd` [snapshot]: `_run` (base_seconds_per_jar)
- `tests/test_bottling.gd` [unit]: `t_bottling_starts_by_itself` (base_seconds_per_jar)
- `tests/test_camera.gd` [unit]: `t_camera_lid_lean_matches_hive` (base_seconds_per_jar)
- `tests/test_carried_c.gd` [unit]: `t_harvest_fill_rises_with_hive_and_stays_behind_fork` (base_seconds_per_jar)
- `tests/test_combs.gd` [unit]: `t_combs_visible_in_hive` (base_seconds_per_jar), `t_combs_fill_frame_and_hive_whole` (base_seconds_per_jar)
- `tests/test_economy.gd` [unit]: `t_fill_multiplier` (fill_multiplier), `t_fill_multiplier_is_bees_over_base` (fill_multiplier), `t_config_values` (base_seconds_per_jar)
- `tests/test_flight.gd` [unit]: `_flight_secs_to_full` (fill_multiplier)
- `tests/test_helpers_1.gd` [unit]: `_secs_for_jars` (base_seconds_per_jar), `_cell_secs` (base_seconds_per_jar), `_full_hive_frozen` (base_seconds_per_jar)
- `tests/test_helpers_2.gd` [unit]: `_hive_setup` (base_seconds_per_jar)
- `tests/test_helpers_3.gd` [unit]: `_bottling_rig` (base_seconds_per_jar)
- `tests/test_hive.gd` [unit]: `t_fill_time_with_levels` (fill_multiplier), `t_hive_rate_is_live` (base_seconds_per_jar)
- `tests/test_hive_model.gd` [unit]: `t_hive_five_upright_frames_four_walls` (base_seconds_per_jar), `t_hive_frames_cells_aligned` (base_seconds_per_jar)
- `tests/test_jars.gd` [unit]: `t_jar_fills_then_lid` (base_seconds_per_jar), `t_crate_shows_empties` (base_seconds_per_jar)
- `tests/test_layout.gd` [unit]: `t_layout_no_jar_outside_crate` (base_seconds_per_jar)
- `tests/test_lids.gd` [unit]: `t_centrifuge_lid_paths` (base_seconds_per_jar), `t_centrifuge_lid_rests_clear` (base_seconds_per_jar), `t_barrel_eases_to_stop` (base_seconds_per_jar)
- `tests/test_playtest_b.gd` [unit]: `t_lid_opens_fully_before_first_pile_cell_lands_then_closes_twice` (base_seconds_per_jar)
- `tests/test_speed.gd` [unit]: `_measure` (base_seconds_per_jar)
- `tests/test_truck.gd` [unit]: `t_truck_crate_while_away` (while_away), `t_truck_and_crate_jars_full_with_lids` (base_seconds_per_jar), `t_summary_after_sell` (base_seconds_per_jar)
- `tests/test_zoom.gd` [unit]: `t_zoom_fill_and_bottling_keep_running` (base_seconds_per_jar), `t_heap_shows_every_cell` (base_seconds_per_jar), `t_pile_shows_every_cell` (base_seconds_per_jar)
- `tests/test_zoom2.gd` [unit]: `t_fork_rules` (base_seconds_per_jar)
- `tests/ui_bounds_pixels.gd` [ui]: `_run` (base_seconds_per_jar)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
11. **Offline earnings at the free 4 h cap** (roadmap row 9; GDD §6: "Players earn offline up to a cap: 4 hours for free players"; §2: "production continues past capacity (including while offline) until the buffer is full"). Today no time stamp is kept, so time away earns nothing. After this change, when a save loads, time away is `now − saved stamp` on the device clock, capped at `offline_cap_seconds` 14400 (4 h), and 0 if the clock went backwards. Without the motor, the auto-scraper and Auto-Sell all owned, the hive advances by that time at today's fill rate (`Economy.fill_multiplier()`): it fills its frames, then its overflow buffer, and stops when both are full; no money is earned. With all three owned, the farm sells while away: money rises by `floor(away × fill_multiplier / base_seconds_per_jar × jar value × offline_efficiency)` (`offline_efficiency` placeholder 0.5, erring slow) and the hive stays as saved. The result (seconds counted, jars added, money earned, capped or not) is kept for item 12.

Reply in at most 150 words: files changed, node names used, open questions.