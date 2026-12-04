Goal agent run `0.3.5`, spec `game/specs/0.3.5-juice-pass.md`, goal C6. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia, Bob). These existing tests read names it touches:
- `tests/play_loop.gd` [play]: `_bottle` (SummaryModal), `_summary_after_sell` (SummaryModal), `_run` (MoneyLabel, SummaryModal, sell_icon)
- `tests/r4_measure.gd` [measure]: `_run` (cell_scraped)
- `tests/snapshot_pop.gd` [snapshot]: `_process` (cell_scraped)
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_skip_and_buy_exact_price_and_one_less_hint_off_on_twice` (patch_slots), `t_adv_double_tap_sell_and_summary_ok_pays_once_hint_off_on_twice` (SummaryModal, sell_icon)
- `tests/test_bottling.gd` [unit]: `t_bottling_timing` (jar_bottled), `t_bottling_time_is_live` (jar_bottled), `t_bottling_floor_and_leftover_carry` (jar_bottled), `t_bottling_starts_by_itself` (jar_bottled), `t_no_continue_button` (farm_ui)
- `tests/test_camera.gd` [unit]: `t_camera_back_from_second_stop` (MoneyLabel, farm_ui)
- `tests/test_carried_a.gd` [unit]: `t_pill_no_button_farm_view_only_money_stays_only_shop_button_opens_shop_twice` (MoneyLabel), `t_journal_icon_clears_shop_button_skip_icon_hive_count_and_anchors` (sell_icon)
- `tests/test_carried_d.gd` [unit]: `t_gear_top_right_at_least_120_clear_of_skip_pill_and_money` (MoneyLabel)
- `tests/test_dev.gd` [unit]: `t_dev_bottling_seconds` (jar_bottled), `t_dev_ui_bounds_collects_controls` (MoneyLabel)
- `tests/test_economy.gd` [unit]: `t_node_contract` (sell_icon), `_fp_main` (flower_default), `t_node_contract_011` (Marker3D), `t_node_contract_012` (SummaryModal)
- `tests/test_fork.gd` [unit]: `_fork_setup` (cell_scraped)
- `tests/test_gearing.gd` [unit]: `t_gearing_second_crank_late_clock_turns_gears_and_pours` (jar_bottled), `t_gearing_bottling_time_unchanged` (jar_bottled)
- `tests/test_habitat.gd` [unit]: `t_habitat_pill_order_plus_opens_shop_twice` (sell_icon), `t_patch_plant_steps_group_health_twice` (patch_slots), `t_skip_icon_reaches_thriving_free_twice` (patch_slots)
- `tests/test_habitat_bar.gd` [unit]: `t_habitat_bar_pill_clears_gear_skip_icon_and_money_at_720_twice` (MoneyLabel)
- `tests/test_helpers_1.gd` [unit]: `_bottle_out` (jar_bottled), `_mk_icon_rig` (Marker3D), `_scrape_back_in_pop` (MoneyLabel)
- `tests/test_helpers_3.gd` [unit]: `_drawn_positions` (Marker3D)
- `tests/test_helpers_4.gd` [unit]: `_hi_walk` (sell_icon)
- `tests/test_helpers_8.gd` [unit]: `_qb_max` (patch_slots)
- `tests/test_icons.gd` [unit]: `t_icon_touch_area_in_scene` (sell_icon), `t_icon_follows_anchor` (Marker3D), `t_icon_hidden_behind_camera` (Marker3D)
- `tests/test_lidlock.gd` [unit]: `t_after_bottling_with_pile_spin_crank_tap_and_hold_do_nothing_until_lid_is_on_twice` (spin_speed)
- `tests/test_lids.gd` [unit]: `t_barrel_eases_to_stop` (spin_speed)
- and 23 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
6. **The sale: coins, count-up, truck bob and exhaust** (rank 4; row 5 as amended 2026-11-30; proposal Decision 3a). Today a sale credits money at once (`truck.gd` `sold`) and `MoneyLabel` jumps to the new value; the truck drives off with no motion of its own. After this change:
   - `sale_coin_count` (5) 2D coin icons (UI tokens **gold** fill, **gold dark** rim, drawn circles) fly from the Sell icon to `MoneyLabel` over `sale_coin_fly_seconds` (0.6 s), staggered; Auto-Sell sales inside one flight merge into one (Event Queue).
   - `MoneyLabel` counts up from the old value to the new over `money_countup_seconds` (0.5 s; info cue), in the house price format ("%d $" in French). **`Economy.money` updates at once, as today**; only the label animates. Purchases stay enabled by the real value.
   - The truck bounces once on leaving (`truck_depart_bounce` 0.08 units), then bobs up and down (`truck_bob_amplitude` 0.04 units, period `truck_bob_seconds` 0.35) while it drives off and back, with exhaust puffs (`SphereMesh`, `particle_wax`, one every `truck_exhaust_puff_seconds` 0.4 s, each growing and fading out over 0.8 s) from the exhaust stack, and `truck_dust_count` (3) dust puffs (`particle_wax`) at the tyres on leaving. The trip's time and path are unchanged; the bob offsets only the truck's mesh, not its node's position the trip reads.
   - `SummaryModal` draws over the coins (0.3.3 item 23).

Reply in at most 150 words: files changed, node names used, open questions.