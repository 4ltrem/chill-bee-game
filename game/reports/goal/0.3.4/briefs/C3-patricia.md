Goal agent run `0.3.4`, spec `game/specs/0.3.4-audio.md`, goal C3. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Build your part (scripts/) of this change. Bob works on the scenes in parallel; the handoff is your contract. Run `python -I _tools/contract_check.py` before you finish. Where a panel sits, how it opens and what fits on screen come from the designer's Claude Design canvas: read `UI_DESIGN.md` and the matching board in `proposals/design/ui-screens-mockup/project/` for the look and placement of what the spec item asks for. Build only what the spec asks (a board part it does not name, like tabs, waits for a later revision); where the spec text differs, the spec wins. Before writing any `(designer)` row, look for the answer in `UI_DESIGN.md`, the canvas boards, `README.md` (Outstanding TBDs), `proposals/design/ui-screens.md` and `_meta/sessions/*/decisions.md`: if one answers it, apply that answer and cite the file. If the topic is already a listed TBD, build the placeholder, name the TBD and go on; it is not a question. Ask only when none of them covers it. STYLE_GUIDE minimums are approved values, not votes: raise a touch target below 120 px to 120 and a font below 28 px to 28 without asking, and say so in your reply. 

Your contract lines:
- Items 2-5: `default_bus_layout.tres` (SFX, Music); `sfx_player.gd` (presets, folder variants with no repeat, `play_variant`, pool, `min_gap`, `loop`, `played`, `last_variant(id)` and `clear_played()`), added as `SfxPlayer` under `main`; the hooks in item 3's table, each a signal connect or one call at the named callback, with no change to any timing; the crank file per Gearing level, its spin volume and fade; the bee hum's variant by bee count and per-view volume tween; the periodic meadow bed.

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

Recipes: `game/RECIPES.md` says how to add what the game already has (a panel, a corner icon, a translated label, a config value, a Dev button, a toast, their tests). Follow the one that fits instead of working it out again.

Code map of this goal's names (`python -I _tools/code_map.py --for AudioStreamPlayer,BaseButton,JarFill,PATTERNS,SfxPlayer,bee_hum,bucket_land,buy_upgrade,cell_flight,cell_scraped,clear_played,crank_loop,default_bus_layout,hint_appear,honey_pour,jar_bottled,jar_clink,jar_flight,last_variant,lid_pop,meadow_bed,min_gap,modal_panel,panel_close,panel_open,patch_dig,patch_slots,patch_thump,pitch_jitter,play_variant,sale_coins,set_full,sfx_drive_off_delay,sfx_player,sfx_pool_size,sfx_presets,sfx_thump_after_dig,spin_speed,truck_drive_off,truck_start,ui_tap,uncap_pop,upgrade_changed,victory_overlay,volume_db`; what each script offers and where the nodes sit). Read it first; open a script only for the lines you change.

# Code map for AudioStreamPlayer, BaseButton, JarFill, PATTERNS, SfxPlayer, bee_hum, bucket_land, buy_upgrade, cell_flight, cell_scraped, clear_played, crank_loop, default_bus_layout, hint_appear, honey_pour, jar_bottled, jar_clink, jar_flight, last_variant, lid_pop, meadow_bed, min_gap, modal_panel, panel_close, panel_open, patch_dig, patch_slots, patch_thump, pitch_jitter, play_variant, sale_coins, set_full, sfx_drive_off_delay, sfx_player, sfx_pool_size, sfx_presets, sfx_thump_after_dig, spin_speed, truck_drive_off, truck_start, ui_tap, uncap_pop, upgrade_changed, victory_overlay, volume_db

Generated by `python -I _tools/code_map.py`; do not edit.

## Scripts

### `cell_flight.gd` — `CellFlight` (RefCounted)

Implements GDD 2 Stage 1 (a scraped cell flies into the bucket or pile) for 0.1 Harvest (game/specs/0.1-harvest.md).
- Functions: `static warn_once(key: String, text: String) -> void`, `static material(file_name: String) -> Material`, `static make_cell(cell_material: Material) -> Node3D`, `static launch(host: Node, from: Vector3, to: Vector3, seconds: float, arc: float, delay: float, from_scale: float, to_scale: float, on_land: Callable) -> void`

### `centrifuge.gd` — `Centrifuge` (Node3D)

Implements GDD 2 (Stage 1 end and Stage 2 extraction and bottling, on the farm) and 8 (Accessibility: holding is built in).
- Signals: `state_changed(state: int)`, `extraction_progress(done: float, total: float)`, `turn_counted(turns: int)`, `extraction_done`, `jar_bottled(count: int)`, `jar_requested(delay: float)`, `bottling_done(jars: int)`, `lid_moved(open: bool)`
- Functions: `capacity_cells() -> int`, `capacity_jars() -> float`, `accepts_cells() -> bool`, `has_room() -> bool`, `room_cells() -> int`, `add_cells(n: int, jar_amount: float, close_delay: float = -1.0) -> int`, `land_cells(n: int = 1) -> void`, `close_lid(delay: float = -1.0) -> bool`, `bucket_mouth_position() -> Vector3`, `set_cell_world_size(world_size: float) -> void`, `heap_cell_scale() -> float`, `turns_needed() -> int`, `gearing_level() -> int`, `gearing_multiplier() -> float`, `post_auto_multiplier() -> float`, `ramp_seconds() -> float`, `update_spigot_width() -> void`, `spigot_multiplier() -> float`, `bottling_seconds() -> float`, `gears_shown() -> int`, `begin_crank() -> void`, `tap() -> bool`, `set_holding(value: bool) -> void`, `open_spigot() -> void`, `spigot_jar_scale() -> float`, `spigot_position() -> Vector3`, `advance(delta: float) -> void`, `melt_fraction() -> float`, `honey_jars() -> float`, `honey_level_fraction() -> float`, `lid_is_on() -> bool`, `seconds_until_lid_open() -> float`, `spigot_jar_fraction() -> float`
- Exports: `config = GameConfig.live()`
- Config read: `barrel_stop_seconds`, `bottling_seconds_per_jar`, `bucket_capacity_cells`, `cell_fly_seconds`, `cells_per_frame`, `centrifuge_capacity_frames`, `dev_own_motor`, `frame_jars`, `gearing_cut_per_level`, `gearing_max_level`, `gearing_post_auto_cut_includes_bottling`, `gearing_post_auto_time_cut_per_level`, `hold_ramp_seconds`, `jar_fly_seconds`, `jar_lid_seconds`, `max_tap_rate`, `spigot_flow_cut_per_level`, `spigot_flow_max_level`, `spigot_widen_per_level`, `spin_decay`, `spin_impulse`, `spin_max`, `taps_per_jar`
- Nodes looked up: `BucketMouth`, `CentrifugeLidSpot`, `Crank`, `HeapRoot`, `HoneyBottom`, `HoneyLevel`, `HoneyTop`, `Lid`, `LidLeanSpot`, `Mesh`, `Spigot`, `SpigotJar`, `Spinner`

### `economy.gd` (Node)

Implements GDD 3 (Progression Trees, Tree A: Worker Swarm Count) and 1 (Primary Game Loop: sell).
- Signals: `money_changed(money: int)`, `swarm_level_changed(level: int)`, `flight_level_changed(level: int)`, `phase_changed(phase: int)`, `upgrade_changed(id: String, level: int)`, `habitat_changed(health: int)`, `thriving`
- Functions: `bee_count() -> int`, `flight_multiplier() -> float`, `is_flight_maxed() -> bool`, `set_flight_level(lv: int) -> void`, `fill_multiplier() -> float`, `swarm_cost() -> int`, `is_swarm_maxed() -> bool`, `can_buy_swarm() -> bool`, `buy_swarm() -> bool`, `upgrade_name(id: String) -> String`, `level(id: String) -> int`, `max_level(id: String) -> int`, `is_one_time(id: String) -> bool`, `is_maxed(id: String) -> bool`, `cost(id: String) -> int`, `gate_text(id: String) -> String`, `is_locked(id: String) -> bool`, `can_buy(id: String) -> bool`, `buy(id: String) -> bool`, `set_level(id: String, lv: int) -> void`, `jar_value() -> int`, `earn(amount: int) -> void`, `add_habitat(amount: int) -> void`, `reset_habitat() -> void`, `reset() -> void`
- Config read: `auto_sell_cost`, `auto_sell_unlock_delivery_level`, `base_bee_count`, `bees_per_swarm_level`, `faster_delivery_base_cost`, `faster_delivery_cost_growth`, `faster_delivery_max_level`, `flight_base_cost`, `flight_cost_growth`, `flight_max_level`, `flight_speed_bonus_per_level`, `gearing_base_cost`, `gearing_cost_growth`, `gearing_max_level`, `habitat_health_max`, `habitat_health_start`, `habitat_thriving`, `heated_fork_base_cost`, `heated_fork_cost_growth`, `heated_fork_max_level`, `patch_base_cost`, `patch_cost_growth`, `patch_slots`, `sale_value_per_jar`, `spigot_flow_base_cost`, `spigot_flow_cost_growth`, `spigot_flow_max_level`, `swarm_base_cost`, `swarm_cost_growth`, `swarm_max_level`

### `game_config.gd` — `GameConfig` (Resource)

Implements GDD "Engine Integration" (balance values as data) and the Prototype 0 spec
- Functions: `cells_per_frame() -> int`, `cell_value() -> float`, `lid_move_seconds() -> float`, `bucket_capacity_cells() -> int`, `static dev_mode_enabled() -> bool`, `static load_default() -> GameConfig`, `static live() -> GameConfig`, `static fresh_default() -> GameConfig`, `static reload_live() -> GameConfig`, `static value_names(cfg: GameConfig) -> PackedStringArray`, `static apply_from(target: GameConfig, source: GameConfig) -> void`
- Exports: `frames_per_hive = 5`, `frame_jars = 2`, `overflow_hives = 1`, `swarm_fill_bonus_per_level = 0.15`, `swarm_base_cost = 25.0`, `swarm_cost_growth = 1.18`, `swarm_max_level = 10`, `flight_speed_bonus_per_level = 0.10`, `flight_max_level = 10`, `base_seconds_per_jar = 6.0`, `sale_value_per_jar = 3`, `taps_per_jar = 4`, `grid_cols = 5`, `grid_rows = 2`, `frame_scale = 2.7`, `base_bee_count = 20`, `bees_per_swarm_level = 3`, `visual_bee_cap = 60`, `centrifuge_capacity_frames = 2`, `truck_capacity_jars = 10`, `truck_trip_seconds = 30.0`, `bottling_seconds_per_jar = 3.0`, `jar_lid_seconds = 0.25`, `max_tap_rate = 5.0`, `hold_ramp_seconds = 1.5`, `jar_fly_seconds = 0.5`, `crate_empty_jars_shown = 10`, `spin_impulse = 5.0`, `spin_decay = 3.0`, `barrel_stop_seconds = 0.6`, `spin_max = 18.0`, `slide_seconds = 0.3`, `close_delay_seconds = 0.5`, `truck_slide_distance = 25.0`, `truck_slide_fraction = 0.25`, `zoom_seconds = 0.6`, `lid_lift_height = 0.6`, `lid_lift_seconds = 0.25`, `lid_drop_seconds = 0.4`, `frame_rise = 0.92`, `cell_fly_seconds = 0.5`, `cell_fly_arc = 1.5`, `pile_load_stagger_seconds = 0.03`, `icon_visual_px = 88`, `min_cell_px = 20`, `zoom_size = 9.0`, `hive_scale = 1.4`, `pan_zoom_size = 9.54`, `rng_seed = 0`, `record_from_launch = true`, `pan_margin = 0.04`, `camera_pan_seconds = 0.6`, `harvest_anchor_offset = -40.0`, `spin_anchor_offset = -40.0`, `sell_anchor_offset = -40.0`, `button_gap_px = 8.0`, `button_screen_margin = 16.0`, `spin_farm_visual_px = 88`, `spin_farm_offset_x = 0.0`, `spin_farm_offset_y = 30.0`, `spin_zoom_offset = 80.0`, `gearing_cut_per_level = 0.15`, `gearing_max_level = 5`, `gearing_post_auto_time_cut_per_level = 0.08`, `gearing_post_auto_cut_includes_bottling = false`, `dev_own_motor = false`, `uncap_radius = 0.5`, `heated_fork_radius_bonus_per_level = 1.0`, `uncap_cell_margin = 0.0`, `heated_fork_max_level = 5`, `heated_fork_post_auto_yield_bonus_per_level = 0.04`, `fork_pulse_seconds = 1.0`, `fork_return_seconds = 0.35`, `spigot_flow_max_level = 5`, `spigot_flow_cut_per_level = 0.08`, `spigot_widen_per_level = 0.1`, `faster_delivery_max_level = 4`, `faster_delivery_trip_cut_per_level = 0.15`, `dev_own_auto_scraper = false`, `flight_base_cost = 15.0`, `flight_cost_growth = 1.15`, `heated_fork_base_cost = 40.0`, `heated_fork_cost_growth = 1.22`, `gearing_base_cost = 35.0`, `gearing_cost_growth = 1.20`, `spigot_flow_base_cost = 30.0`, `spigot_flow_cost_growth = 1.20`, `faster_delivery_base_cost = 60.0`, `faster_delivery_cost_growth = 1.30`, `auto_sell_unlock_delivery_level = 1`, `auto_sell_cost = 250.0`, `habitat_health_start = 10`, `habitat_health_max = 100`, `habitat_thriving = 100`, `patch_slots = 6`, `patch_base_cost = 40.0`, `patch_cost_growth = 1.25`, `habitat_health_per_patch = 15`, `patch_grow_seconds = 0.18`, `shop_layout = 1`, `bottom_slot = 1`, `shop_row_height = 64`, `shop_font_size = 24`, `victory_delay_seconds = 4.0`, `show_welcome = true`, `toast_seconds = 4.0`, `show_hint = true`, `hint_gap_px = 8.0`, `hint_habitat_seconds = 6.0`, `hint_glow_pulse_seconds = 1.2`, `quick_buy_label_pad_px = 16.0`, `hint_point_radius_px = 80.0`
- Config read: `get_property_list`

### `honeycomb.gd` — `Honeycomb` (Node3D)

Implements GDD 2 (Stage 1 uncapping) and Engine Integration (PhysicsDirectSpaceState3D raycasts onto cell collision shapes;
- Signals: `all_cells_uncapped`, `slid_out`, `frame_done`, `cell_scraped(cell: int, jar_value: float, world_position: Vector3)`, `drag_point(world_position: Vector3)`, `drag_ended`
- Functions: `place(slot_transform: Transform3D, bar_node: Node3D) -> void`, `slide_in() -> void`, `slide_out() -> void`, `cell_count() -> int`, `get_state(cell: int) -> int`, `reset() -> void`, `load_frame(hive_node: Hive, index: int) -> void`, `uncap_at(cell: int) -> bool`, `all_uncapped() -> bool`, `extract_all() -> void`, `assign_flight(cell: int, to: Vector3, to_scale: float, on_land: Callable) -> void`, `advance(delta: float) -> void`, `static cell_position(index: int, cols: int, rows: int, cell_pitch: float) -> Vector3`, `uncap_footprint() -> bool`, `uncap_box() -> Rect2`, `cell_plane_y() -> float`, `reach_radius() -> float`, `static reach_for_level(cfg: GameConfig, level: int) -> float`, `uncap_reach(hit_cell: int) -> int`, `post_auto_yield_multiplier() -> float`
- Exports: `config = GameConfig.live()`, `cell_radius = 0.46`, `cell_pitch = DEFAULT_CELL_PITCH`, `active = true:`
- Config read: `cell_fly_arc`, `cell_fly_seconds`, `dev_own_auto_scraper`, `frame_rise`, `frame_scale`, `grid_cols`, `grid_rows`, `heated_fork_max_level`, `heated_fork_post_auto_yield_bonus_per_level`, `heated_fork_radius_bonus_per_level`, `slide_seconds`, `uncap_cell_margin`, `uncap_radius`
- Nodes looked up: `Body`, `Mesh`, `Shape`, `UncapFork`

### `jar_fill.gd` — `JarFill` (RefCounted)

Implements GDD 2 (Stage 2: bottling) for 0.1.1 (game/specs/0.1.1-playtest-fixes.md, change 5).
- Functions: `static set_fraction(jar: Node3D, fraction: float) -> void`, `static set_full(jar: Node3D) -> void`

### `jar_flight.gd` (RefCounted)

Implements GDD 2 (Stage 2: bottling) for 0.1.2 (game/specs/0.1.2-bottling-and-sale.md, change 5): a jar flies along an arc, from the
- Functions: `static make_jar() -> Node3D`, `static launch(host: Node, from: Vector3, to: Vector3, seconds: float, arc: float, delay: float, full: bool, jar_scale: float, on_land: Callable) -> void`, `static fetch(host: Node, from: Vector3, to: Vector3, seconds: float, arc: float, delay: float, jar_scale: float, fill_seconds: float) -> Node3D`, `static send(host: Node, jar: Node3D, to: Vector3, seconds: float, arc: float, delay: float, to_scale: float, on_land: Callable) -> void`

### `modal_panel.gd` — `ModalPanel` (Control)

Implements 0.3.1 item 7 (game/specs/0.3.1-playtest-fixes.md): the shared base of the sheets that open over the farm view
- Signals: `refresh_requested`
- Functions: `is_open() -> bool`, `open() -> void`, `close() -> void`
- Exports: `with_dim = false`

### `patch_slots.gd` — `PatchSlots` (Node3D)

Implements 0.3 item 3 (game/specs/0.3-course-build.md): the six hidden wildflower patch slots in main.tscn.
- Signals: `toast_requested(key: String)`, `planted(count: int)`
- Functions: `slot_count() -> int`, `planted_count() -> int`
- Config read: `habitat_health_per_patch`, `patch_grow_seconds`

### `victory_overlay.gd` — `VictoryOverlay` (CanvasLayer)

Implements 0.3 item 5 (game/specs/0.3-course-build.md): the victory screen. A CanvasLayer "VictoryOverlay" in main.tscn (Bob builds
- Signals: `shown`, `closed`
- Functions: `is_queued() -> bool`, `is_showing() -> bool`, `show_now() -> void`, `close() -> void`
- Config read: `habitat_thriving`, `victory_delay_seconds`
- Nodes looked up: `VictoryBody`, `VictoryButton`, `VictoryTitle`
- tr() keys: `victory_body`, `victory_button`, `victory_title`

## Scene nodes


Reply in at most 150 words: files changed, node names used, open questions.