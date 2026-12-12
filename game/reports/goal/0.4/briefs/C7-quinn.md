Goal agent run `0.4`, spec `game/specs/0.4-full-automation.md`, goal C7. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/play_loop.gd` [play]: `_run` (jar_value)
- `tests/test_autosell.gd` [unit]: `t_autosell_full_bed_leaves_by_itself` (jar_value, sale_value_per_jar), `t_autosell_part_load_sells_by_sell` (jar_value), `t_autosell_twice_matches` (jar_value)
- `tests/test_dev.gd` [unit]: `t_dev_save_reset_roundtrip` (game_config), `t_dev_save_only_edited_values` (game_config), `t_dev_user_file_ignored_when_off` (game_config)
- `tests/test_economy.gd` [unit]: `t_economy_removed_jars` (jar_value), `t_earn_and_jar_value` (jar_value, sale_value_per_jar), `t_config_values` (sale_value_per_jar), `t_config_placeholders_marked` (game_config), `t_config_011` (game_config), `t_config_012` (game_config)
- `tests/test_sfx.gd` [unit]: `t_truck_sale_money_waits_for_return_with_coin_stack_on_bed_twice` (coin_stack)
- `tests/test_truck.gd` [unit]: `t_truck_full_and_can_sell` (load_value, sale_value_per_jar), `t_truck_sell_credits_at_once` (sale_value_per_jar), `t_summary_after_sell` (sale_value_per_jar)
- `tests/test_truck_wait.gd` [unit]: `t_truck_sell_with_jar_in_flight_twice_matches` (jar_value)
- `tests/test_zoom.gd` [unit]: `t_zoom_bucket_lid_pile_flow` (sale_value_per_jar)
- `tests/test_zoom2.gd` [unit]: `t_pop_tween_unchanged` (jar_value)
- `tests/touch_windowed.gd` [touch]: `_run` (game_config)

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
7. **Artisanal Branding: a higher jar price** (roadmap row 6; GDD §3 Tree B: "Increases base sale value per jar by +$2.50 (base cost $60, 1.25x growth, max level 10)"). Today a jar sells for `sale_value_per_jar` $3 (`game_config.gd`:23), read by `Economy.jar_value()` (`economy.gd`:171) and by `truck.gd` `load_value` (:83), which a sale pays. After this change an `artisanal` row (`artisanal_base_cost` $60, `artisanal_cost_growth` 1.25, `artisanal_max_level` 10) sits in the Sales tab (item 13) after Auto-Sell (Shop only, not a Tools row). A jar's value is `sale_value_per_jar + artisanal_value_per_level × level` (`artisanal_value_per_level` 2.5), and a load pays `floor(jars × value)`; the Sell icon's price, Auto-Sell and the summary all use that value, and the truck's coin stack follows the paid amount.

Reply in at most 150 words: files changed, node names used, open questions.