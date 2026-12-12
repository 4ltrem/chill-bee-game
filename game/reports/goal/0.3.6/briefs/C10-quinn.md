Goal agent run `0.3.6`, spec `game/specs/0.3.6-after-final-polish.md`, goal C10. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/test_autosell.gd` [unit]: `_autosell_level` (faster_delivery)
- `tests/test_carried_a.gd` [unit]: `t_phase2_toast_shows_and_reset_habitat_empties_queue` (faster_delivery)
- `tests/test_carried_b.gd` [unit]: `t_shop_sheet_rows_header_tabs_on_screen_no_overlap_every_tab` (faster_delivery), `t_shop_compact_layout_lists_all_eight_rows_no_tabs` (faster_delivery)
- `tests/test_delivery.gd` [unit]: `_delivery_level` (faster_delivery), `_expected_groups` (DecalsBold, DecalsSmall, FlamesTop), `t_delivery_look_groups_by_level` (faster_delivery_max_level), `t_delivery_trip_time_by_level` (faster_delivery, faster_delivery_max_level)
- `tests/test_dev.gd` [unit]: `t_dev_save_reset_roundtrip` (game_config), `t_dev_save_only_edited_values` (game_config), `t_dev_user_file_ignored_when_off` (game_config)
- `tests/test_economy.gd` [unit]: `t_config_placeholders_marked` (game_config), `t_config_011` (game_config), `t_config_012` (game_config)
- `tests/test_helpers_7.gd` [unit]: `_cb_victory_waits` (faster_delivery)
- `tests/test_helpers_8.gd` [unit]: `_qb_open` (faster_delivery)
- `tests/test_phase.gd` [unit]: `_rich_with_delivery` (faster_delivery), `t_phase2_auto_sell_sets_once_toast_once` (faster_delivery)
- `tests/test_shop.gd` [unit]: `_reach_thriving` (faster_delivery), `t_shop_buy_deducts_and_levels` (faster_delivery), `t_shop_buttons_disabled_unaffordable_maxed_locked` (faster_delivery), `t_shop_rows_order_and_level_text` (faster_delivery), `t_shop_auto_sell_locked_until_delivery_1` (faster_delivery), `t_shop_no_row_overlaps_other_controls` (faster_delivery), `t_shop_seven_rows_on_screen_no_scroll` (faster_delivery)
- `tests/test_truck_wait.gd` [unit]: `t_truck_autosell_waits_for_jar_in_flight` (faster_delivery)
- `tests/touch_windowed.gd` [touch]: `_run` (game_config)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
10. **Faster Delivery gets a fifth level: spoiler and ram bar** (truck r2-a). Today `faster_delivery_max_level` is 4 (`game_config.gd:107`), `truck.gd` `groups_shown` (:294) knows `Stacks`, `DecalsSmall`, `DecalsBold` and `FlamesTop`, and the `Level5` group in `truck.tscn` is always hidden. After this change `faster_delivery_max_level` is 5, and `groups_shown(5)` shows everything level 4 shows plus `Level5`. Levels 0-4 look as today (`Level5` hidden). The trip time follows the existing rule: `30 x (1 - 0.15 x 5)` = 7.5 s at level 5. A new icon `faster_delivery_5.png` is shot at level 5. The shop's cost for level 5 follows the existing growth (`faster_delivery_base_cost` 60 x 1.30^4 = 171 coins), a placeholder Terry rechecks in 0.4.

Reply in at most 150 words: files changed, node names used, open questions.