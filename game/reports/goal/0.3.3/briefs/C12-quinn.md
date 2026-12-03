Goal agent run `0.3.3`, spec `game/specs/0.3.3-playtest-fixes.md`, goal C12. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia, Bob). These existing tests read names it touches:
- `tests/play_loop.gd` [play]: `_run` (truck_trip)
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_skip_and_buy_exact_price_and_one_less_hint_off_on_twice` (habitat_health)
- `tests/test_autosell.gd` [unit]: `_autosell_level` (faster_delivery), `t_autosell_twice_matches` (truck_trip)
- `tests/test_carried_a.gd` [unit]: `t_journal_icon_hidden_before_thriving_opens_entry_not_shop_hidden_in_zooms_twice` (habitat_health), `t_last_patch_shows_only_bumble_toast_after_close_victory_after_it` (habitat_health, habitat_health_per_patch), `t_phase2_toast_shows_and_reset_habitat_empties_queue` (faster_delivery)
- `tests/test_carried_b.gd` [unit]: `t_shop_sheet_rows_header_tabs_on_screen_no_overlap_every_tab` (faster_delivery), `t_shop_compact_layout_lists_all_eight_rows_no_tabs` (faster_delivery)
- `tests/test_carried_c.gd` [unit]: `t_dev_plus_one_patch_free_and_health_almost_thriving_buttons_twice` (habitat_health, habitat_health_per_patch), `t_dev_reset_habitat_and_unlock_journal_buttons_twice` (habitat_health)
- `tests/test_carried_d.gd` [unit]: `t_french_switch_updates_farm_labels_open_shop_rows_and_showing_toast_at_once_twice` (switch_updates)
- `tests/test_delivery.gd` [unit]: `_delivery_level` (faster_delivery), `t_delivery_look_groups_by_level` (faster_delivery), `t_delivery_trip_time_by_level` (faster_delivery, faster_delivery_trip_cut_per_level, truck_trip)
- `tests/test_economy.gd` [unit]: `t_fill_multiplier` (swarm_fill_bonus_per_level), `t_config_values` (swarm_fill_bonus_per_level, truck_trip), `t_config_placeholders_marked` (truck_trip)
- `tests/test_flight.gd` [unit]: `t_flight_fill_rate_level3` (flight_speed_bonus_per_level)
- `tests/test_fork.gd` [unit]: `t_fork_reach_by_level` (fork_reach)
- `tests/test_gearing.gd` [unit]: `_expect_turns` (gearing_cut_per_level), `t_gearing_turns_by_level` (gearing_cut_per_level)
- `tests/test_habitat.gd` [unit]: `t_habitat_start_cap_thriving_once` (habitat_health), `t_habitat_pill_order_plus_opens_shop_twice` (habitat_health), `t_bumble_visitor_toast_journal_unlock_twice` (habitat_health), `t_patch_plant_steps_group_health_twice` (habitat_health, habitat_health_per_patch), `t_skip_icon_reaches_thriving_free_twice` (habitat_health)
- `tests/test_habitat_bar.gd` [unit]: `_hb_check` (habitat_health), `t_habitat_bar_label_and_fill_follow_health_at_start_patch_thriving_twice` (habitat_health, habitat_health_per_patch)
- `tests/test_helpers_5.gd` [unit]: `_tl_want_ids` (spigot_flow)
- `tests/test_helpers_7.gd` [unit]: `_cb_victory_waits` (faster_delivery, habitat_health, spigot_flow)
- `tests/test_helpers_8.gd` [unit]: `_qb_open` (faster_delivery)
- `tests/test_hint.gd` [unit]: `t_hint_hidden_under_journal_and_victory_twice` (habitat_health)
- `tests/test_jars.gd` [unit]: `t_jar_lands_in_crate_when_truck_away` (truck_trip), `t_crate_fulls_fly_to_truck_on_return` (truck_trip)
- `tests/test_phase.gd` [unit]: `_rich_with_delivery` (faster_delivery), `t_phase2_auto_sell_sets_once_toast_once` (faster_delivery)
- `tests/test_previews.gd` [unit]: `t_preview_every_shop_row_has_tile_at_left_in_build_style_twice` (row_has), `t_preview_tools_first_zoom_row_has_tile_twice` (row_has)
- `tests/test_quickbuy.gd` [unit]: `t_quickbuy_patch_from_bar_health_toast_at_once_seen_twice` (habitat_health, habitat_health_per_patch)
- and 23 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
12. **What each upgrade does, on its row** (designer, 2026-11-26, play-test: "the benefits of the upgrades aren't listed anywhere on the shop screen so would need a description section and also a little note exemple +15% hive filling speed"; picked: in each row). Today a Shop or Tools row has no description or note line (its text is the name, `LevelLabel` and Buy). After this change each row also shows, under its name, a one-line description (`RowDesc`, key `shop_desc_<id>`) and a small note (`RowNote`, key `shop_note_<id>`) giving what the next level adds, with its number read from config, not written into the text:
   - Worker Swarm Count: "+%d%% hive filling speed" (`swarm_fill_bonus_per_level`);
   - Flight Endurance: "+%d%% bee speed" (`flight_speed_bonus_per_level`);
   - Heated Uncapping Fork: "+%d%% fork reach" (`heated_fork_radius_bonus_per_level`);
   - Centrifuge Gearing: "−%d%% crank turns" (`gearing_cut_per_level`);
   - Spigot Flow: "−%d%% bottling time" (`spigot_flow_cut_per_level`);
   - Faster Delivery: "−%d%% truck trip time" (`faster_delivery_trip_cut_per_level`);
   - Auto-Sell: "Sells full crates by itself" (one-time, no number);
   - Plant wildflower patch: "+%d Habitat Health" (`habitat_health_per_patch`).
   At max level the note hides. Both lines go through `tr()` (French in `translations/`, "vous", prices "%d $"), so a language switch updates them; the quick-buy bar's label shows the same note (item 18). Note text 22 px, description 24 px, both ink on the sheet. Rows still don't overlap, and every row of the selected tab, with item 7's preview tiles, stays on screen at 720 × 1280 (the Hive tab's five rows the most). **Text and sizes are placeholders** (designer, 2026-11-26: "add to play-test notes"): the description wording, the note wording and the French are written as placeholders in the build and settled by the designer at the 0.3.3 play-test. Patricia also adds each new `shop_desc_<id>` and `shop_note_<id>` row to `content/ui-labels.md` (its tables and CSV block), marked placeholder: the designer pre-approved this on 2026-12-01 (L64/L65 follow-up; C16 stopped when the approved hint file lacked a new key).

Reply in at most 150 words: files changed, node names used, open questions.