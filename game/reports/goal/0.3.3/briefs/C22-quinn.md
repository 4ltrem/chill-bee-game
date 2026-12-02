Goal agent run `0.3.3`, spec `game/specs/0.3.3-playtest-fixes.md`, goal C22. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (). These existing tests read names it touches:
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_tools_back_spin_at_second_stop_same_frame_and_two_frames_hint_off_on_twice` (ShopCloseButton)
- `tests/test_helpers_5.gd` [unit]: `_tl_open_check` (ShopCloseButton), `_tl_close_check` (ShopCloseButton)
- `tests/test_helpers_6.gd` [unit]: `_pt_close_shop` (ShopCloseButton)
- `tests/test_helpers_9.gd` [unit]: `_pv_tile` (PreviewTile), `_pv_row_problems` (PreviewTile), `_pv_style_problems` (PreviewTile)
- `tests/test_hint.gd` [unit]: `t_hint_skip_ends_for_good_twice` (ShopCloseButton), `t_hint_shop_only_plant_above_sheet_ends_on_patch` (ShopCloseButton)
- `tests/test_jars.gd` [unit]: `t_jar_fills_then_lid` (run_tests)
- `tests/test_lid_clip.gd` [unit]: `t_lid_close_never_clips_hive` (run_tests)
- `tests/test_previews.gd` [unit]: `t_preview_quickbuy_bar_shows_next_rows_preview_at_bar_height_twice` (PreviewTile)
- `tests/test_replay.gd` [unit]: `t_probe_replay_fill_and_back` (run_tests)
- `tests/test_shop_zoom.gd` [unit]: `_zs_buy` (ShopCloseButton), `t_shop_in_first_zoom_buy_blocks_input_closes_on_exit` (ShopCloseButton)
- `tests/test_tools.gd` [unit]: `t_tools_leaves_shop_tab_alone_twice` (ShopCloseButton)
- `tests/test_zoom2.gd` [unit]: `t_pop_tween_unchanged` (run_tests)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
22. **The 0.3.2 test lines that never got a 0.3.2 test** (designer, 2026-11-29, closing 0.3.2 by hand; learnings L63). 0.3.2's T10.1 (`ShopCloseButton` has no text and its X draws inside it), T11.1 (after bottling with a pile, Spin and crank taps and a hold do nothing until the lid is back) and T14.1 (every row whose PNG exists shows it in its `PreviewTile`) were marked built while Quinn's step was skipped on 0.2's `# goal` marks (fixed by L62). After this change each has its own test with a `# goal 0.3.2 <id>` mark, listed in `run_tests.gd` and green, with a mutation each. Also: the goal scan counts a goal accepted with a ledger note as done, and counts a `# goal <id>` mark wherever its test is registered (the carried T3.x tests sit under a 0.3.1 group comment), so `goal_agent.py 0.3.2-tests-and-quick-buy.md` ends `done`.

Reply in at most 150 words: files changed, node names used, open questions.