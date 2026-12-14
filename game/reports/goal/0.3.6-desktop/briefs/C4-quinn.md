Goal agent run `0.3.6`, spec `game/specs/0.3.6-after-final-polish.md`, goal C4. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (). These existing tests read names it touches:
- `tests/farm_input.gd` [unit]: `drag_row` (drag_rows), `drag_rows` (drag_rows), `drag_rows_touch` (drag_rows)
- `tests/play_loop.gd` [play]: `_scrape_risen` (drag_rows)
- `tests/r4_measure.gd` [measure]: `_run` (drag_rows)
- `tests/test_adversarial.gd` [unit]: `t_adv_app_pause_at_uncapping_crank_and_bottling_hint_off_on_twice` (drag_rows)
- `tests/test_fork_return.gd` [unit]: `t_fork_icon_first_zoom_fork_out_of_circle_and_back_press_during_return_restarts_twice` (run_tests)
- `tests/test_helpers_1.gd` [unit]: `_scrape_risen` (drag_rows)
- `tests/test_jars.gd` [unit]: `t_jar_fills_then_lid` (run_tests)
- `tests/test_lid_clip.gd` [unit]: `t_lid_close_never_clips_hive` (run_tests)
- `tests/test_replay.gd` [unit]: `_replay` (replay_core), `t_probe_replay_fill_and_back` (run_tests, t_probe_replay_fill_and_back), `t_probe_replay_without_back_stays_in_zoom` (t_probe_replay_without_back_stays_in_zoom)
- `tests/test_zoom2.gd` [unit]: `t_pop_tween_unchanged` (run_tests)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
4. **The replay drag fixture re-recorded, and its two tests restored** (designer, 2026-12-01: "re-record the replay drag fixture with the tines over the comb"). Today `tests/fixtures/recording_fill_and_back.json` was recorded under the old pointer rule (0.3.3 item 15 moved uncapping under the tines), so `t_probe_replay_fill_and_back` and `t_probe_replay_without_back_stays_in_zoom` (`tests/test_replay.gd:21`, :51) are set aside out of `run_tests.gd`. After this change, `tests/make_recording_fixture.gd` re-records the fixture with the drag placing the fork's tines over the comb rows (the same eased zig-zag stroke as Quinn's `drag_rows`). Both tests are renamed back without `t_probe_`, listed in `run_tests.gd` and green twice in a row, and each gets a CAUGHT mutation. If `replay_core.gd` still can't reproduce scraping (12/4 note in the 0.3.5 spec, item 1), Quinn says why in his report and the item stops for the designer. The tests are not marked green by hand ([[no-hand-marked-done]]).

Reply in at most 150 words: files changed, node names used, open questions.