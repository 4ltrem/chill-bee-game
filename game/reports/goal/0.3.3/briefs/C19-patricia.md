Goal agent run `0.3.3`, spec `game/specs/0.3.3-playtest-fixes.md`, goal C19. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Build your part (scripts/) of this change. Bob works on the scenes in parallel; the handoff is your contract. Run `python -I _tools/contract_check.py` before you finish. Where a panel sits, how it opens and what fits on screen come from the designer's Claude Design canvas: read `UI_DESIGN.md` and the matching board in `proposals/design/ui-screens-mockup/project/` for the look and placement of what the spec item asks for. Build only what the spec asks (a board part it does not name, like tabs, waits for a later revision); where the spec text differs, the spec wins. Before writing any `(designer)` row, look for the answer in `UI_DESIGN.md`, the canvas boards, `README.md` (Outstanding TBDs), `proposals/design/ui-screens.md` and `_meta/sessions/*/decisions.md`: if one answers it, apply that answer and cite the file. If the topic is already a listed TBD, build the placeholder, name the TBD and go on; it is not a question. Ask only when none of them covers it. STYLE_GUIDE minimums are approved values, not votes: raise a touch target below 120 px to 120 and a font below 28 px to 28 without asking, and say so in your reply. 

Your contract lines:
- Item 19: `centrifuge.gd` scales `Spigot` by `spigot_widen_per_level` × the Spigot Flow level (through `spigot_level_override` too), tip kept at the wall; `uncap_fork.gd` adds `ReachRing` (sized from the same reach code `honeycomb.gd` uses, hidden unless `show_reach` or UI bounds on; `dev_panel.gd`'s `set_ui_bounds` toggles it); `shop_ui.gd` and `quick_buy_ui.gd` pick `<id>_<min(level + 1, max)>.png` when it exists, else `<id>.png`.

Spec text:
19. **A wider spigot per level, and icons that show the next level** (designer, 2026-11-26, play-test: "the spigot upgrade should make the hole wider"; then "the icon should show the next upgrade preview until the max one which is just the final look"). Today the `Spigot` (a 0.12-radius cylinder, `centrifuge.tscn:100`) looks the same at every Spigot Flow level, and each upgrade has one icon (item 14). After this change the `Spigot`'s radius grows with the level: x and z scale = 1 + `spigot_widen_per_level` × level (new config, placeholder 0.1: 1.5× at level 5), its tip still at the bucket wall; the jar still lands under it. The Heated Fork icon shows why the upgrade is better (designer, 2026-11-26: "the fork icon should have a hitbox radius to visualize why it's better"): `uncap_fork.gd` gets a `ReachRing`, a flat translucent ring under the fork's head sized to its uncap footprint at the level (item 15's footprint; today `uncap_radius` × (1 + `heated_fork_radius_bonus_per_level` × level) cell pitches), hidden in play and shown when `show_reach` is true (the icon recipe sets it) or while the Dev panel's "Show UI bounds" is on (`dev_panel.gd:181` `set_ui_bounds`; designer, 2026-11-26: "the ring should be visible in the ui bounds mode of the dev panel"), so the fork's real reach can be checked while uncapping. For every upgrade whose look differs by level (Spigot Flow by this item; Centrifuge Gearing, gear count level + 1; Faster Delivery, the truck's stacks, decals and flames, `truck.gd:246`; Heated Fork, its `ReachRing`), `model_snap.py --recipe upgrades` writes one icon per level, `<id>_<level>.png` (levels 1 to max, shot through the test hooks `spigot_level_override`, `gearing_level_override`, `delivery_level_override`, `heated_level_override`), and a row's `PreviewTile` and the quick-buy bar's preview show the icon of the level that Buy would give (level + 1); at max level they show the max icon (the final look). An upgrade whose look doesn't change (Plant wildflower patch) keeps the single `<id>.png`. The ring's colour and the widen value are placeholders the designer confirms at the 0.3.3 play-test. The per-level recipe rows are tooling: the main session adds them and Rex runs the recipe after Patricia's spigot and `ReachRing` changes land.

Recipes: `game/RECIPES.md` says how to add what the game already has (a panel, a corner icon, a translated label, a config value, a Dev button, a toast, their tests). Follow the one that fits instead of working it out again.

Code map of this goal's names (`python -I _tools/code_map.py --for PreviewTile,ReachRing,delivery_level_override,dev_panel,gearing_level_override,heated_fork_radius_bonus_per_level,heated_level_override,model_snap,quick_buy_ui,set_ui_bounds,shop_ui,show_reach,spigot_level_override,spigot_widen_per_level,uncap_fork,uncap_radius`; what each script offers and where the nodes sit). Read it first; open a script only for the lines you change.

# Code map for PreviewTile, ReachRing, delivery_level_override, dev_panel, gearing_level_override, heated_fork_radius_bonus_per_level, heated_level_override, model_snap, quick_buy_ui, set_ui_bounds, shop_ui, show_reach, spigot_level_override, spigot_widen_per_level, uncap_fork, uncap_radius

Generated by `python -I _tools/code_map.py`; do not edit.

## Scripts

### `dev_panel.gd` — `DevPanel` (CanvasLayer)

Implements the Prototype 0 spec "Dev mode" (game/specs/prototype-0.md): a developer panel for tuning while playing.
- Functions: `setup(hive_node: Hive, truck_node: Truck) -> void`, `set_value(value_name: String, value: Variant) -> void`, `save_values() -> void`, `reset_to_defaults() -> void`, `changed_lines() -> PackedStringArray`, `print_values() -> void`, `set_ui_bounds(on: bool) -> void`, `ui_bounds_shown() -> bool`, `step_speed(direction: int) -> void`, `toggle() -> void`, `reset_habitat() -> void`
- Config read: `bottom_slot`, `habitat_health_per_patch`, `habitat_thriving`, `record_from_launch`, `show_hint`
- Nodes looked up: `HintBubble`, `VictoryOverlay`
- Nodes created at run time: `BottomSlotButton`, `DevButton`, `DevButtonLayer`, `InputRecorder`, `LocaleButton`, `Panel`, `PhaseLabel`, `RecordingLabel`, `Row_`

### `game_config.gd` — `GameConfig` (Resource)

Implements GDD "Engine Integration" (balance values as data) and the Prototype 0 spec
- Functions: `cells_per_frame() -> int`, `cell_value() -> float`, `lid_move_seconds() -> float`, `bucket_capacity_cells() -> int`, `static dev_mode_enabled() -> bool`, `static load_default() -> GameConfig`, `static live() -> GameConfig`, `static fresh_default() -> GameConfig`, `static reload_live() -> GameConfig`, `static value_names(cfg: GameConfig) -> PackedStringArray`, `static apply_from(target: GameConfig, source: GameConfig) -> void`
- Exports: `frames_per_hive = 5`, `frame_jars = 2`, `overflow_hives = 1`, `swarm_fill_bonus_per_level = 0.15`, `swarm_base_cost = 25.0`, `swarm_cost_growth = 1.18`, `swarm_max_level = 10`, `flight_speed_bonus_per_level = 0.10`, `flight_max_level = 10`, `base_seconds_per_jar = 6.0`, `sale_value_per_jar = 3`, `taps_per_jar = 4`, `grid_cols = 5`, `grid_rows = 2`, `frame_scale = 2.7`, `base_bee_count = 20`, `bees_per_swarm_level = 3`, `visual_bee_cap = 60`, `centrifuge_capacity_frames = 2`, `truck_capacity_jars = 10`, `truck_trip_seconds = 30.0`, `bottling_seconds_per_jar = 3.0`, `jar_lid_seconds = 0.25`, `max_tap_rate = 5.0`, `hold_ramp_seconds = 1.5`, `jar_fly_seconds = 0.5`, `crate_empty_jars_shown = 10`, `spin_impulse = 5.0`, `spin_decay = 3.0`, `barrel_stop_seconds = 0.6`, `spin_max = 18.0`, `slide_seconds = 0.3`, `close_delay_seconds = 0.5`, `truck_slide_distance = 25.0`, `truck_slide_fraction = 0.25`, `zoom_seconds = 0.6`, `lid_lift_height = 0.6`, `lid_lift_seconds = 0.25`, `lid_drop_seconds = 0.4`, `frame_rise = 0.92`, `cell_fly_seconds = 0.5`, `cell_fly_arc = 1.5`, `pile_load_stagger_seconds = 0.03`, `icon_visual_px = 88`, `min_cell_px = 20`, `zoom_size = 9.0`, `hive_scale = 1.4`, `pan_zoom_size = 9.54`, `rng_seed = 0`, `record_from_launch = true`, `pan_margin = 0.04`, `camera_pan_seconds = 1.2`, `harvest_anchor_offset = -40.0`, `spin_anchor_offset = -40.0`, `sell_anchor_offset = -40.0`, `button_gap_px = 8.0`, `button_screen_margin = 16.0`, `spin_farm_visual_px = 88`, `spin_farm_offset_x = 0.0`, `spin_farm_offset_y = 30.0`, `spin_zoom_offset = 80.0`, `gearing_cut_per_level = 0.15`, `gearing_max_level = 5`, `gearing_post_auto_time_cut_per_level = 0.08`, `gearing_post_auto_cut_includes_bottling = false`, `dev_own_motor = false`, `uncap_radius = 0.5`, `heated_fork_radius_bonus_per_level = 1.0`, `heated_fork_max_level = 5`, `heated_fork_post_auto_yield_bonus_per_level = 0.04`, `fork_pulse_seconds = 1.0`, `fork_return_seconds = 0.35`, `spigot_flow_max_level = 5`, `spigot_flow_cut_per_level = 0.08`, `faster_delivery_max_level = 4`, `faster_delivery_trip_cut_per_level = 0.15`, `dev_own_auto_scraper = false`, `flight_base_cost = 15.0`, `flight_cost_growth = 1.15`, `heated_fork_base_cost = 40.0`, `heated_fork_cost_growth = 1.22`, `gearing_base_cost = 35.0`, `gearing_cost_growth = 1.20`, `spigot_flow_base_cost = 30.0`, `spigot_flow_cost_growth = 1.20`, `faster_delivery_base_cost = 60.0`, `faster_delivery_cost_growth = 1.30`, `auto_sell_unlock_delivery_level = 1`, `auto_sell_cost = 250.0`, `habitat_health_start = 10`, `habitat_health_max = 100`, `habitat_thriving = 100`, `patch_slots = 6`, `patch_base_cost = 40.0`, `patch_cost_growth = 1.25`, `habitat_health_per_patch = 15`, `patch_grow_seconds = 0.18`, `shop_layout = 1`, `bottom_slot = 1`, `shop_row_height = 64`, `shop_font_size = 24`, `victory_delay_seconds = 4.0`, `show_welcome = true`, `toast_seconds = 4.0`, `show_hint = true`, `hint_gap_px = 8.0`, `hint_habitat_seconds = 6.0`, `hint_glow_pulse_seconds = 1.2`, `hint_point_radius_px = 80.0`
- Config read: `get_property_list`

### `honeycomb.gd` — `Honeycomb` (Node3D)

Implements GDD 2 (Stage 1 uncapping) and Engine Integration (PhysicsDirectSpaceState3D raycasts onto cell collision shapes;
- Signals: `all_cells_uncapped`, `slid_out`, `frame_done`, `cell_scraped(cell: int, jar_value: float, world_position: Vector3)`, `drag_point(world_position: Vector3)`, `drag_ended`
- Functions: `place(slot_transform: Transform3D, bar_node: Node3D) -> void`, `slide_in() -> void`, `slide_out() -> void`, `cell_count() -> int`, `get_state(cell: int) -> int`, `reset() -> void`, `load_frame(hive_node: Hive, index: int) -> void`, `uncap_at(cell: int) -> bool`, `all_uncapped() -> bool`, `extract_all() -> void`, `assign_flight(cell: int, to: Vector3, to_scale: float, on_land: Callable) -> void`, `advance(delta: float) -> void`, `static cell_position(index: int, cols: int, rows: int, cell_pitch: float) -> Vector3`, `uncap_footprint() -> bool`, `reach_radius() -> float`, `uncap_reach(hit_cell: int) -> int`, `post_auto_yield_multiplier() -> float`
- Exports: `config = GameConfig.live()`, `cell_radius = 0.46`, `cell_pitch = DEFAULT_CELL_PITCH`, `active = true:`
- Config read: `cell_fly_arc`, `cell_fly_seconds`, `dev_own_auto_scraper`, `frame_rise`, `frame_scale`, `grid_cols`, `grid_rows`, `heated_fork_max_level`, `heated_fork_post_auto_yield_bonus_per_level`, `heated_fork_radius_bonus_per_level`, `slide_seconds`, `uncap_radius`
- Nodes looked up: `Body`, `Mesh`, `Shape`, `UncapFork`

### `preview_tile.gd` — `PreviewTile` (RefCounted)

Implements 0.3.2 item 7 (game/specs/0.3.2-tests-and-quick-buy.md): a preview on every upgrade row and on the QuickBuy bar.
- Functions: `static fill(tile: Control, upgrade_id: String) -> void`

### `quick_buy_ui.gd` — `QuickBuyUI` (Node)

Implements 0.3.2 item 6 (game/specs/0.3.2-tests-and-quick-buy.md): bottom slot A, the QuickBuy bar (ui-screens.md §3 option A).
- Functions: `next_upgrade() -> String`
- Config read: `bottom_slot`, `shop_layout`
- Nodes looked up: `PreviewTile`, `QuickBuyButton`, `QuickBuyName`, `QuickBuyPrice`, `VictoryOverlay`

### `shop_ui.gd` — `ShopUI` (Control)

Implements GDD 3 (Tree A: Worker Swarm Count) and 9 (Upgrade Shop panel) for Prototype 0.
- Functions: `is_sheet_open() -> bool`, `set_sheet_open(on: bool) -> void`, `set_tools_open(on: bool) -> void`, `is_tools_open() -> bool`
- Config read: `shop_font_size`, `shop_layout`, `shop_row_height`
- Nodes looked up: `BuyButton`, `GateLabel`, `JournalButton`, `JournalPanel`, `LevelLabel`, `NameLabel`, `PreviewTile`, `RowTemplate`, `ShopBox`, `ShopCloseButton`, `ShopHeader`, `ShopMoney`, `ShopRows`, `ShopTabs`, `ShopTitle`, `ToolsButton`, `ToolsLabel`
- Nodes created at run time: `ComingSoonLabel`, `Row_`, `ShopButton`, `ShopCloseButton`, `ShopDim`, `ShopHeader`, `ShopMoney`, `ShopTabs`, `ShopTitle`, `UpgradeButton`
- tr() keys: `shop_coming_soon`, `shop_tab_`, `shop_title`, `tools_icon`

### `uncap_fork.gd` — `UncapFork` (Node3D)

Implements GDD 3 (Heated Uncapping Fork) look for 0.2 (game/specs/0.2-first-automation.md, item 3 look).
- Functions: `head_footprint(to_comb_local: Transform3D) -> Rect2`, `heated_level() -> int`, `pulse_seconds() -> float`, `follow(world_position: Vector3) -> void`, `release() -> void`, `return_to(world_target: Vector3) -> void`, `pulse_blend(t: float) -> float`
- Exports: `hot_color = Color(0.95, 0.50, 0.20)`, `fallback_pulse_seconds = 1.0`
- Config read: `fork_return_seconds`
- Nodes looked up: `Head`

## Scene nodes

### `scenes/main.tscn` (162 nodes)

| Node | Type | Parent | Script |
|---|---|---|---|
| `PreviewTile` | TextureRect | `FarmUIRoot/FarmUI/Margin/Column/ShopPanel/ShopBox/ShopRows/RowTemplate/RowBox` |  |
| `PreviewTile` | TextureRect | `FarmUIRoot/FarmUI/QuickBuy/QuickBuyRow` |  |

Duplicate names (`find_child` returns the first): `PreviewTile` under `FarmUIRoot/FarmUI/Margin/Column/ShopPanel/ShopBox/ShopRows/RowTemplate/RowBox` and `FarmUIRoot/FarmUI/QuickBuy/QuickBuyRow`


Reply in at most 150 words: files changed, node names used, open questions.