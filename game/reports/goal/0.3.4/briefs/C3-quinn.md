Goal agent run `0.3.4`, spec `game/specs/0.3.4-audio.md`, goal C3. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Patricia and Bob are building this change in parallel (Patricia). These existing tests read names it touches:
- `tests/r4_measure.gd` [measure]: `_run` (cell_scraped)
- `tests/snapshot_pop.gd` [snapshot]: `_process` (cell_scraped)
- `tests/test_adversarial.gd` [unit]: `t_adv_double_tap_skip_and_buy_exact_price_and_one_less_hint_off_on_twice` (patch_slots)
- `tests/test_bottling.gd` [unit]: `t_bottling_timing` (jar_bottled), `t_bottling_time_is_live` (jar_bottled), `t_bottling_floor_and_leftover_carry` (jar_bottled), `t_bottling_starts_by_itself` (jar_bottled)
- `tests/test_carried_a.gd` [unit]: `t_pill_no_button_farm_view_only_money_stays_only_shop_button_opens_shop_twice` (BaseButton)
- `tests/test_carried_c.gd` [unit]: `_cc_buttons` (dev_panel)
- `tests/test_dev.gd` [unit]: `t_dev_show_ui_bounds` (dev_panel), `t_dev_no_panel_when_off` (dev_panel), `t_dev_panel_when_on` (dev_panel), `t_dev_bottling_seconds` (jar_bottled), `t_dev_backquote_opens` (dev_panel), `t_dev_physical_key_toggles` (dev_panel), `t_dev_button_opens_panel` (dev_panel), `t_dev_three_finger_opens` (dev_panel), `t_dev_actions` (dev_panel), `t_dev_ui_bounds_collects_controls` (dev_panel), `t_dev_panel_has_lid_values` (dev_panel)
- `tests/test_fork.gd` [unit]: `_fork_setup` (cell_scraped)
- `tests/test_fork_return.gd` [unit]: `_fo_placement` (hint_bubble)
- `tests/test_gearing.gd` [unit]: `t_gearing_second_crank_late_clock_turns_gears_and_pours` (jar_bottled), `t_gearing_bottling_time_unchanged` (jar_bottled)
- `tests/test_habitat.gd` [unit]: `t_patch_plant_steps_group_health_twice` (patch_slots), `t_skip_icon_reaches_thriving_free_twice` (patch_slots, victory_overlay)
- `tests/test_helpers_1.gd` [unit]: `_bottle_out` (jar_bottled), `_find_dev_panel` (dev_panel), `_mk_panel` (dev_panel)
- `tests/test_helpers_4.gd` [unit]: `_hi_select_habitat` (BaseButton), `_hi_label` (hint_bubble), `_hi_key` (hint_bubble), `_hi_targets` (BaseButton), `_hi_tip` (hint_bubble), `_hi_problems` (hint_bubble), `_hi_covers` (BaseButton, hint_bubble), `_hi_walk` (hint_bubble)
- `tests/test_helpers_5.gd` [unit]: `_tl_place_problems` (hint_bubble)
- `tests/test_helpers_6.gd` [unit]: `_pt_covers` (BaseButton)
- `tests/test_helpers_7.gd` [unit]: `_cb_dev_button` (dev_panel)
- and 25 more functions

For each, compare what it expects with the spec text below. Update only a test whose expectation this change replaces (a flow step it now takes differently, a node it renames or removes, a value it changes), and quote the spec line in a comment beside it; most names on the list are only read, so leave those tests as they are. Change no expectation the spec does not change, and write no new tests (the contract lines do that). Do not run the tests: the goal agent runs them, with the windowed suites this list names, after the build. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

Spec text:
3. **One SFX player, fed by the existing signals** (`PATTERNS.md`: Observer, Type Object, Object Pool). Today no script plays a sound. After this change a new `sfx_player.gd`, a child node `SfxPlayer` of `main` (no autoload, per the Singleton warning), plays each moment by id: `SfxPlayer.play(id)`. Each moment's settings are a **sound preset** in config (`sfx_presets`, one entry per id in item 1's table): `path` (a file, or a folder of variants: every sound file in it), `volume_db`, `pitch` (1.0 for every moment; kept for tuning by ear), `pitch_jitter` (random ± each play, placeholder 0), `min_gap` (s; a second play inside it is dropped) and `loop` (true for `crank_loop` and `bee_hum`, set on the stream in code, so the `.import` files stay as imported). A folder preset plays one variant at random each time, never the same one twice in a row (item 4). One-shots use a small pool of `AudioStreamPlayer`s (`sfx_pool_size`, placeholder 8; when all are busy the oldest stops). For tests, `SfxPlayer.played` lists the ids played, in order, since the last `clear_played()`. The moments and their triggers:
   | Moment id | Plays when | Hooked on |
   |---|---|---|
   | `uncap_pop` | a cell uncaps | `honeycomb.gd` `cell_scraped` (a sweep scrapes many cells in one frame: `min_gap` 0.04 keeps it a patter, not a roar) |
   | `bucket_land` | a scraped cell lands in the bucket | the landing callback in `cell_flight.gd` `launch` (`min_gap` 0.06) |
   | `crank_loop` | the barrel spins | `centrifuge.gd`: starts when `spin_speed` > 0.01, stops when it reaches 0; the file is the one for the Gearing level (item 5) |
   | `honey_pour` | a jar fills under the spigot | the fill tween in `jar_flight.gd` `fetch`: starts with it, stops (fade) at `JarFill.set_full` |
   | `lid_pop` | a jar is bottled | `centrifuge.gd` `jar_bottled` |
   | `jar_clink` | a full jar lands on the truck bed or in the crate | the arrival callback in `jar_flight.gd` `send` (`min_gap` 0.08) |
   | `truck_start`, then `truck_drive_off` | the truck leaves to sell | `truck.gd` `departed`; the drive-off starts `sfx_drive_off_delay` s later (placeholder 1.0) |
   | `sale_coins` | a sale is made | `truck.gd` `sold` (one random drop per sale: Auto-Sell repeats inside `min_gap` 0.5 merge) |
   | `buy_upgrade` | a Buy succeeds in the Shop, Tools or the quick-buy bar | `economy.gd` `upgrade_changed`, only when the level went up from a Buy (not from the Dev panel or a load) |
   | `patch_dig`, then `patch_thump` | a wildflower patch is planted | `patch_slots.gd` `planted`: a random dig, then a random thump `sfx_thump_after_dig` s later (placeholder 0.9; cut r1: "needs a thump to signal the flower was planted") |
   | `hint_appear` | the hint bubble shows a new step | `hint.gd`, on entering ACTIVE with a new step key: each hint step has its own variant, step index modulo 6 (`play_variant(id, index)`; cut r1: "one per hint") |
   | `ui_tap` | any button is pressed | every `BaseButton` under the UI (connected as nodes enter the tree), except a Buy or quick-buy press that plays `buy_upgrade` instead |
   | `panel_open`, `panel_close` | a sheet or panel opens or closes | `modal_panel.gd` open/close (Shop, Journal, Settings, summary) |
   | `victory` | the victory overlay shows | `victory_overlay.gd` `shown` |
   Placeholder volumes: UI −12 dB, hint −14 dB, uncap and bucket −10 dB, drive-off −8 dB, the rest −6 dB, `victory` 0 dB (`bee_hum` and `meadow_bed`: item 5). The scripts emit; only `sfx_player.gd` knows the files, so a moment's file or settings change in config alone.

Reply in at most 150 words: files changed, node names used, open questions.