Goal agent run `0.3.4`, spec `game/specs/0.3.4-audio.md`, goal C4. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/play_loop.gd` [play]: `_run` (bee_count)
- `tests/test_carried_d.gd` [unit]: `t_french_switch_updates_farm_labels_open_shop_rows_and_showing_toast_at_once_twice` (bee_count)
- `tests/test_economy.gd` [unit]: `t_bee_count` (bee_count), `t_fill_multiplier_is_bees_over_base` (bee_count), `t_drawn_count_capped` (bee_count), `t_config_values` (bee_count)
- `tests/test_ui_placement.gd` [unit]: `t_speed_tag_below_labels` (bee_count)
- `tests/test_zoom.gd` [unit]: `t_zoom_ui_and_camera` (bee_count)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
4. **Variants, not processing** (the cut rounds replaced the Godot slicing, trims and pitch of the first draft: every cut is pre-rendered in item 1's files). The player's only choices are which file and how loud:
   - **Random variant** (`sale_coins` 7, `patch_dig` 8, `patch_thump` 2): one file at random each play, never the same as the last play of that moment ("I just need variation of coins so it's not repetitive", cut r1).
   - **Chosen variant**: `hint_appear` by hint step (item 3), `crank_loop` by Gearing level and `bee_hum` by bee count (item 5), through `play_variant(id, index)`; the index is clamped to the folder's file count, files sorted by name.
   - `honey_pour` plays once per jar fill and fades out at `JarFill.set_full` (7.5 s file, longer than any placeholder fill; no loop).

Reply in at most 150 words: files changed, node names used, open questions.