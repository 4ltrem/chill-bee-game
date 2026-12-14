# Implements GDD "Engine Integration" (balance values as data) and the Prototype 0 spec
# (game/specs/prototype-0.md, "Values" and "Dev mode"). One Resource holds every tunable value.
# Values marked "# PLACEHOLDER (GDD TBD)" are not decided in the GDD yet; do not treat them as balance.
# Scripts read these values when they use them (never cached), so Dev mode edits apply at once.
class_name GameConfig
extends Resource

# --- From the GDD (fixed) ---
@export var frames_per_hive: int = 5                   # PLACEHOLDER (GDD TBD): frames in the hive body (designer: 4-5; read when the hive is built)
@export var frame_jars: int = 2                        # jars per frame at base (GDD 2, 3: 2 jars per frame, 10 per full hive)
@export var overflow_hives: int = 1                    # free overflow buffer, in full hives (GDD 2: one extra full hive)
@export var swarm_fill_bonus_per_level: float = 0.15   # Worker Swarm Count, +15% fill rate per level (GDD Tree A). Documented GDD value; the fill multiplier derives from the bee count (bees_per_swarm_level / base_bee_count = 3 / 20 = 0.15)
@export var swarm_base_cost: float = 25.0              # GDD Tree A
@export var swarm_cost_growth: float = 1.18            # cost = base * growth^level (GDD Tree A)
@export var swarm_max_level: int = 10                  # GDD Tree A
@export var flight_speed_bonus_per_level: float = 0.10 # PLACEHOLDER (0.2 item 2; Dev panel): Flight Endurance, +10% bee speed and hive fill per level
@export var flight_max_level: int = 10                 # PLACEHOLDER (0.2 item 2; Dev panel): Flight Endurance max level
@export var bee_trip_speed: float = 0.25               # 12/5 designer pick: farm bee round trips per second at Flight 0 (4 s a trip); visual only
@export var bee_visual_speed_cap: float = 2.0          # 12/5 designer pick: farm bees look at most this much faster at max Flight (2 s a trip), easing out; hive fill keeps the full bonus

# --- Placeholders (TBD in the GDD) ---
@export var base_seconds_per_jar: float = 6.0          # PLACEHOLDER (GDD TBD): 1 jar per 6 s, one frame in 60 s
@export var sale_value_per_jar: int = 3                # PLACEHOLDER (GDD TBD): $3 per jar
@export var taps_per_jar: int = 4                      # PLACEHOLDER (GDD TBD): counted crank turns per jar in the bucket (40 per 10 jars as revision 3)
@export var grid_cols: int = 5                         # PLACEHOLDER (GDD TBD; 0.1.4 item 5, round 9 variant a): honeycomb frame width in cells (read when a frame is built)
@export var grid_rows: int = 2                         # PLACEHOLDER (GDD TBD; 0.1.4 item 5, round 9 variant a): honeycomb frame height in cells (read when a frame is built)
@export var frame_scale: float = 2.7                # PLACEHOLDER (0.1.4 item 5; Dev panel): a cell's drawn size inside its pitch (below 1.0 leaves a gap between cells). Pile and bucket cells are drawn at the same world size
@export var base_bee_count: int = 20                   # PLACEHOLDER (GDD TBD): bees in the swarm at level 0
@export var bees_per_swarm_level: int = 3              # PLACEHOLDER (GDD TBD): bees added per Worker Swarm Count level (15% of 20)
@export var visual_bee_cap: int = 60                   # PLACEHOLDER (GDD TBD): most bees drawn; GDD: visual cap TBD after profiling
@export var centrifuge_capacity_frames: int = 2        # PLACEHOLDER (GDD TBD): frames' worth of cells the bucket holds (designer; a hand-crank extractor takes 2 deep frames)
@export var truck_capacity_jars: int = 10              # PLACEHOLDER (GDD TBD): jars the truck carries
@export var truck_trip_seconds: float = 30.0           # PLACEHOLDER (GDD TBD): seconds the truck is away after Sell
@export var truck_engine_start_seconds: float = 1.6    # PLACEHOLDER (0.3.5 play-test): seconds the departed truck sits still, engine starting (= truck_start.ogg length; part of truck_trip_seconds; live in Dev)
@export var bottling_seconds_per_jar: float = 3.0     # PLACEHOLDER (GDD TBD): seconds to bottle one jar
@export var jar_lid_seconds: float = 0.25             # PLACEHOLDER (GDD TBD; 0.1.1, Patricia): how long the spigot jar shows full with its lid on before the next jar (visual only)
@export var max_tap_rate: float = 5.0                  # PLACEHOLDER (GDD TBD): most crank turns counted per second (tap or hold)
@export var hold_ramp_seconds: float = 1.5             # PLACEHOLDER (GDD TBD): seconds for the barrel to reach full spin when held (visual only)

@export var centrifuge_raise: float = 0.3              # PLACEHOLDER (0.3.5 play-test row 13c): how high the whole centrifuge (not SpigotJar) is lifted, so the pour has a gap (world units; live in Dev; Bob adds the stand)
@export var spigot_jar_drop: float = 0.03            # PLACEHOLDER (0.3.5 play-test row 13c): how far the jar's spot under the spigot sits below the scene's, so the pour shows (world units; live in Dev)
@export var jar_fly_seconds: float = 0.5              # PLACEHOLDER (GDD TBD; 0.1.2): a jar's flight, crate to spigot and spigot to truck or crate
@export var crate_empty_jars_shown: int = 10           # PLACEHOLDER (GDD TBD; 0.1.2): empty jars drawn in the crate (the supply is unlimited)

# --- Visual and flow tuning (not balance; also in Dev mode) ---
@export var spin_impulse: float = 5.0                  # barrel spin added per counted turn (rad/s)
@export var spin_decay: float = 3.0                    # barrel spin lost per second when not cranked (rad/s^2)
@export var barrel_stop_seconds: float = 0.6            # PLACEHOLDER (0.1.3c, slow): the spinning barrel eases to rest at a quarter turn before the centrifuge lid lifts
@export var spin_max: float = 18.0                     # barrel spin cap (rad/s)
@export var slide_seconds: float = 0.3                 # a frame rising or sinking by frame_rise
@export var close_delay_seconds: float = 0.5           # pause after the frame slides away before the close-up closes
@export var truck_slide_distance: float = 25.0         # how far the truck drives off, in world units
@export var truck_slide_fraction: float = 0.25         # share of the trip spent driving off, and again coming back

# --- 0.1 Harvest (game/specs/0.1-harvest.md, "Values"): the zoom, lids, flying cells, piles, icons ---
@export var zoom_seconds: float = 0.6                  # PLACEHOLDER (GDD TBD): the camera's zoom in and out
@export var lid_lift_height: float = 0.6               # PLACEHOLDER (GDD TBD; 0.1.1): how far a lid rises straight up before it falls (parent-space units)
@export var lid_lift_seconds: float = 0.25             # PLACEHOLDER (GDD TBD; 0.1.1): the lift
@export var lid_drop_seconds: float = 0.4              # PLACEHOLDER (GDD TBD): the fall after the lift, hive lid and centrifuge lid, off or on (closing plays backwards)
@export var frame_rise: float = 0.92                   # PLACEHOLDER (GDD TBD; 0.1.4 item 14: the deeper round 9 body needs a higher rise): how far a frame rises above the body (hive root units)
@export var cell_fly_seconds: float = 0.5              # PLACEHOLDER (GDD TBD): a scraped cell's flight after its pop
@export var cell_fly_arc: float = 1.5                  # PLACEHOLDER (GDD TBD; Patricia): arc height of a cell's flight, in units
@export var pile_load_stagger_seconds: float = 0.03    # PLACEHOLDER (GDD TBD; Patricia): delay between pile cells flying into the bucket
@export var icon_visual_px: int = 88                   # visible icon size; the touch area stays at least 120 (GDD 8)
@export var min_cell_px: int = 20                      # the smallest cell allowed on screen at the zoom (a check, not a look tunable)
@export var zoom_size: float = 9.0                   # PLACEHOLDER (GDD TBD; 0.1.1: Bob's tighter value to come): camera ortho size at the zoom (Bob's value from ZoomFraming metadata); 0 = read that metadata instead

# --- 0.1.3 (game/specs/0.1.3-next-revision.md, item 2): the bigger hive and the two camera stops ---
@export var hive_scale: float = 1.4                    # the hive node's uniform scale (round 4, layout C); read when used, live in Dev mode
@export var pan_zoom_size: float = 9.54                # second camera stop: ortho size framing the centrifuge, crate and truck (round 5 pan-quarter; 9.54 = smallest that fits, Design Votes round 8)
@export var rng_seed: int = 0                         # GameRng seed; 0 = the engine picks one (the seed used is saved in recordings)
@export var record_from_launch: bool = true           # Dev mode: the input recorder starts at game start (F8 stops / starts a new file)
@export var pan_margin: float = 0.04                  # second camera stop: share of the view kept clear around the framed objects
@export var camera_pan_seconds: float = 0.6            # PLACEHOLDER (faster, 0.3.3 item 28; designer settles at play-test): the pan from the first stop to the second

# --- 0.1.4 (game/specs/0.1.4-ui-placement.md, item 2): one anchor-follow rule for Harvest, Spin and Sell ---
@export var harvest_anchor_offset: float = -40.0       # px added below the ForkAnchor's projection (negative = up); one value for every view (Design Votes round 8: A, -40)
@export var spin_anchor_offset: float = -40.0          # same, for Spin at the CentrifugeAnchor
@export var sell_anchor_offset: float = -40.0          # same, for Sell at the SellAnchor
@export var button_gap_px: float = 8.0                 # PLACEHOLDER (0.1.4 item 20): px Spin keeps clear below Harvest when it yields downward
@export var button_screen_margin: float = 16.0        # spec item 2: px kept clear between an anchored button and the screen edge
@export var spin_farm_visual_px: int = 88             # 0.1.4 item 22; designer 2026-11-23 "behave like the fork icon": icon_visual_px in every view (was 60, spin-r1 C); touch area stays 120
@export var spin_farm_offset_x: float = 0.0          # PLACEHOLDER 0.3.1 (Design Votes spin-farm): px Spin moves sideways in the farm view only (negative = left), so it clears Harvest and floats above the centrifuge
@export var spin_farm_offset_y: float = 30.0         # 0.3.1 (Design Votes spin-farm-height: A, 30, designer 2026-11-23): extra px Spin sits lower in the farm view only (designer: "too high in farm view, ok if it covers part of the lid")
@export var spin_zoom_offset: float = 80.0          # 0.1.4 item 22 (Design Votes spin-r1: C): extra px Spin sits lower in the first zoom only
@export var harvest_zoom_offset: float = -40.0       # Design Votes fork-zoom-height: A, 12/4 (goal 2a): extra px the fork circle sits in the zoom only (negative = up)

# --- 0.2 (game/specs/0.2-first-automation.md, item 4): Centrifuge Gearing ---
@export var gearing_cut_per_level: float = 0.15        # PLACEHOLDER (spec 0.2): share of crank turns and hold-ramp time cut per Gearing level
@export var gearing_max_level: int = 5                 # PLACEHOLDER (spec 0.2): Gearing's highest level
@export var gearing_post_auto_time_cut_per_level: float = 0.08   # PLACEHOLDER (spec 0.2): extra time cut per level, only with the motor owned (no effect in 0.2)
@export var gearing_post_auto_cut_includes_bottling: bool = false # PLACEHOLDER (spec 0.2): the after-automation cut also shortens bottling
@export var motor_cost: float = 150.0                  # GDD §3 Automation: motor $150 (0.4 item 2)
@export var motor_unlock_gearing_level: int = 2        # GDD §3: unlocks at Centrifuge Gearing level 2
@export var motor_spin_seconds: float = 3.0            # GDD §3: 3 s per spin (cut by the after-automation bonus)
@export var dev_own_motor: bool = false               # Dev toggle "own motor": acts as if the motor were owned (the motor arrives after 0.2)

# --- 0.2 (game/specs/0.2-first-automation.md, item 3): Heated Uncapping Fork ---
@export var uncap_radius: float = 0.5                  # PLACEHOLDER (spec 0.2): fork reach at level 0, in cell pitches around the hit cell (below the 0.866 neighbour spacing = the hit cell only)
@export var heated_fork_radius_bonus_per_level: float = 1.0   # PLACEHOLDER (spec 0.2): reach = uncap_radius x (1 + this x level)
@export var uncap_cell_margin: float = 0.0             # PLACEHOLDER (0.3.3 item 15, designer 2026-12-01): cell radii added around the fork head's footprint; 0 = a cell's centre must be under the head, 1 = its edge touching is enough

@export var heated_fork_max_level: int = 5             # spec 0.2: Heated Fork's highest level
@export var heated_fork_post_auto_yield_bonus_per_level: float = 0.04   # spec 0.2: yield bonus per level, only with the auto-scraper owned (no effect in 0.2)
@export var fork_pulse_seconds: float = 1.0            # PLACEHOLDER (spec 0.2): one steel -> crank orange -> steel head pulse
@export var fork_return_seconds: float = 0.35          # PLACEHOLDER (spec 0.2 item 10): the fork shrinks into the Harvest icon over this long when the zoom ends
@export var spigot_flow_max_level: int = 5              # provisional (proposals/balance/upgrade-max-levels.md, accepted 2026-12-05: tool rows max 5): Spigot Flow's highest level
@export var spigot_flow_cut_per_level: float = 0.14    # provisional (upgrade-max-levels.md, 2026-12-05): bottling time x (1 - this x level): 3.0 -> 0.9 s at level 5
@export var spigot_widen_per_level: float = 0.1        # PLACEHOLDER (spec 0.3.3 item 19; designer confirms at play-test): the Spigot's radius x (1 + this x level): 1.5x at level 5
@export var faster_delivery_max_level: int = 5       # PLACEHOLDER (spec 0.2 item 5): Faster Delivery's highest level
@export var faster_delivery_trip_cut_per_level: float = 0.15   # PLACEHOLDER (spec 0.2 item 5): trip time x (1 - this x level): 30 -> 25.5 -> 21 -> 16.5 -> 12 s
@export var dev_own_auto_scraper: bool = false        # Dev toggle "own auto-scraper": acts as if the auto-scraper were owned (it arrives after 0.2)

# --- 0.2 item 1: shop costs, cost = base x growth^level (spec 0.2 items 2-6; Dev panel) ---
@export var flight_base_cost: float = 15.0             # PLACEHOLDER (spec 0.2 item 2)
@export var flight_cost_growth: float = 1.15           # PLACEHOLDER (spec 0.2 item 2)
@export var heated_fork_base_cost: float = 40.0        # PLACEHOLDER (spec 0.2 item 3)
@export var heated_fork_cost_growth: float = 1.22      # PLACEHOLDER (spec 0.2 item 3)
@export var gearing_base_cost: float = 35.0            # PLACEHOLDER (spec 0.2 item 4)
@export var gearing_cost_growth: float = 1.20          # PLACEHOLDER (spec 0.2 item 4)
@export var spigot_flow_base_cost: float = 30.0       # PLACEHOLDER (spec 0.2 item 12, erring slow; Terry checks before 0.3.0)
@export var spigot_flow_cost_growth: float = 1.30     # provisional (upgrade-max-levels.md, 2026-12-05)
@export var faster_delivery_base_cost: float = 60.0   # PLACEHOLDER (spec 0.2 item 5)
@export var faster_delivery_cost_growth: float = 1.30  # PLACEHOLDER (spec 0.2 item 5)
@export var deep_frame_base_cost: float = 150.0        # GDD 3 Tree B (spec 0.4 item 5)
@export var deep_frame_cost_growth: float = 1.45       # GDD 3 Tree B (spec 0.4 item 5)
@export var deep_frame_max_level: int = 3              # GDD 3 Tree B (spec 0.4 item 5)
@export var deep_frame_rows_factor: int = 2             # spec 0.4 item 6: deep frames have grid_rows x this rows (GDD 3 Tree B: twice as long)
@export var deep_frame_rise: float = 1.23               # designer pick 12/13 (Design Votes deeprise-1.23; spec 0.4 item 6): rise of a deep frame, hive root units; the deep bottom ends where a standard frame's bottom ends (frame_rise 0.92 + the 0.31 the deep bar sits lower)
@export var deep_frame_zoom_size: float = 9.0           # designer pick 12/13 (Design Votes deepzoom-9, = the standard zoom; spec 0.4 item 6): first-zoom ortho size from Deep Frame level 1, whole risen frame and bucket at 720 x 1280
@export var deep_frame_jars_per_level: int = 1        # spec 0.4 item 5: 2, 3, 4, 5 jars per frame
@export var overflow_storage_base_cost: float = 120.0  # PLACEHOLDER, errs slow (spec 0.4 item 9)
@export var overflow_storage_cost_growth: float = 1.40 # PLACEHOLDER (spec 0.4 item 9)
@export var overflow_storage_max_level: int = 3        # PLACEHOLDER (spec 0.4 item 9)
@export var overflow_storage_hives_per_level: float = 0.5   # PLACEHOLDER: buffer 1, 1.5, 2, 2.5 hives (spec 0.4 item 9)
@export var artisanal_base_cost: float = 60.0         # GDD 3 Tree B (spec 0.4 item 7)
@export var artisanal_cost_growth: float = 1.25        # GDD 3 Tree B (spec 0.4 item 7)
@export var artisanal_max_level: int = 10              # GDD 3 Tree B (spec 0.4 item 7)
@export var artisanal_value_per_level: float = 2.5     # GDD 3 Tree B (spec 0.4 item 7): +$2.50 per jar per level
@export var auto_sell_unlock_delivery_level: int = 1    # PLACEHOLDER (spec 0.2 item 6): Faster Delivery level that unlocks Auto-Sell
@export var auto_sell_cost: float = 250.0             # PLACEHOLDER (spec 0.2 item 6): one-time price; unlocks at Faster Delivery 1
@export var long_fork_cost: float = 200.0              # PROVISIONAL (GDD 3 Tree B, spec 0.4 item 1): one-time price
@export var auto_scraper_cost: float = 400.0           # GDD 3 Automation: one-time price, needs the Long Fork (spec 0.4 item 3)
@export var auto_scraper_seconds_per_frame: float = 10.0   # PLACEHOLDER (spec 0.4 item 3): seconds the auto-scraper takes per frame; a little slower than a player's sweep
@export var long_fork_unlock_heated_level: int = 3    # PROVISIONAL (GDD 3 Tree B, spec 0.4 item 1): Heated Fork level that unlocks the Long Fork

# --- 0.3 item 2: Habitat Health (values from the spec) ---
@export var habitat_health_start: int = 10
@export var habitat_health_max: int = 100
@export var habitat_thriving: int = 100

# --- 0.3 item 3: wildflower patches (values from the spec / Terry's course-ending balance; grow-in time is a placeholder) ---
@export var patch_slots: int = 6
@export var patch_base_cost: float = 40.0
@export var patch_cost_growth: float = 1.25
@export var habitat_health_per_patch: int = 15
@export var patch_grow_seconds: float = 0.18   # PLACEHOLDER: the existing pop tween's length (honeycomb.gd)

# --- 0.2 item 14: shop layout, pending the designer's Design Votes pick (0 = compact, always-on panel; 1 = sheet, opens from a Shop button) ---
@export_enum("compact", "sheet") var shop_layout: int = 1   # PLACEHOLDER (designer vote): compact overlaps Spin in the farm view, so the default is sheet
@export_range(0, 4) var bottom_slot: int = 1             # 0.3.2 item 6: 0 = nothing at the bottom, 1 = A (quick-buy bar); 2-4 stay free for B-D
@export var shop_row_height: int = 64                   # PLACEHOLDER (item 14, Bob's value): px of each shop row's buy button
@export var shop_font_size: int = 24                     # PLACEHOLDER (item 14, Bob's value): font of each row's name and level labels

# --- 0.3 item 5: victory screen ---
@export var victory_delay_seconds: float = 4.0   # seconds after `thriving` before the queued victory may show

## 0.3 item 1: show the welcome overlay on launch (tests set this false unless they test the welcome screen).
@export var show_welcome: bool = true

## 0.4 item 10 (save and load, save_game.gd): false = nothing is read or written (tests and Dev compare runs set it false).
@export var save_enabled: bool = true
## 0.4 item 10: seconds between timed saves (PLACEHOLDER 30, per the spec; purchases, sales, pause and close save at once).
@export var offline_cap_seconds: float = 14400.0       # 0.4 item 11, GDD 6: free players earn offline up to 4 h
@export var offline_efficiency: float = 0.5             # 0.4 item 11: PLACEHOLDER (TBD balance), share of the online sale rate earned away; errs slow
@export var save_interval_seconds: float = 30.0
@export var welcome_back_min_seconds: float = 60.0      # 0.4 item 12: PLACEHOLDER (spec), least time away that shows the Welcome back sheet

## C17 (0.3.3 item 17): draw every material once behind the cover at launch (shader_warmup.gd) so the first scrape and crank don't freeze. Dev: off to compare.
@export var shader_warmup: bool = true

## 0.3.1 item 2: seconds each toast (PhaseToast) stays up once it shows.
@export var toast_seconds: float = 4.0

## 0.3.1 item 4: the first-time hint bubbles (tests set this false except the hint tests).
@export var show_hint: bool = true
@export var hint_gap_px: float = 8.0           # PLACEHOLDER (designer confirms at play-test): px between the bubble's tail tip and its target
@export var hint_habitat_seconds: float = 6.0   # PLACEHOLDER (0.3.3 item 16): how long hint_habitat shows (only while the bubble shows) before the walk goes on
@export var hint_glow_pulse_seconds: float = 1.2   # PLACEHOLDER (0.3.3 item 16): the honey glow round the Habitat bar, one pulse
@export var quick_buy_label_pad_px: float = 16.0   # PLACEHOLDER (0.3.3 item 27): left inset of QuickBuyName from the bar's edge, live in Dev; designer confirms at play-test
@export var hint_point_radius_px: float = 80.0 # PLACEHOLDER: half-size of the box a 3D target (comb, crank) counts as, so the bubble clears it

# --- 0.3.4 audio (items 3-6): every value is a PLACEHOLDER, settled by ear at the play-test; live in Dev ---
@export var sfx_pool_size: int = 8                     # PLACEHOLDER (0.3.4 item 3): one-shot AudioStreamPlayers; when all are busy the oldest stops
@export var sfx_upgrade_pitch_step: float = 0.04       # PLACEHOLDER (0.3.5 play-test row 12): buy_upgrade pitch = 1 + step x the bought level
@export var sfx_upgrade_pitch_max: float = 1.3         # PLACEHOLDER: cap of that pitch
@export var sfx_arrive_start_db: float = -30.0         # PLACEHOLDER (row 16): truck_arrive starts this many dB below its preset volume and rises to it over the return leg
@export var sfx_drive_off_delay: float = 1.6          # PLACEHOLDER: seconds from truck_start to truck_drive_off; keep equal to truck_engine_start_seconds (the truck starts moving then)
@export var sfx_thump_after_dig: float = 0.9           # PLACEHOLDER: seconds from patch_dig to patch_thump
@export var sfx_crank_spin_db_range: float = 12.0      # PLACEHOLDER: dB the crank loop is quieter at a near-stop than at top spin
@export var sfx_bee_hum_many_bees: int = 40            # PLACEHOLDER: drawn bees from which the hum uses variant B (3 bees)
@export var sfx_bee_hum_db_farm: float = -36.0         # PLACEHOLDER: hum volume on the farm view
@export var sfx_bee_hum_db_hive: float = -16.0         # PLACEHOLDER: hum volume in the hive zoom and the second stop
@export var sfx_meadow_db: float = -20.0               # PLACEHOLDER: meadow bed volume
@export var sfx_meadow_gap_min: float = 20.0           # PLACEHOLDER: shortest wait (s) between two plays of the meadow bed
@export var sfx_meadow_gap_max: float = 60.0           # PLACEHOLDER: longest wait (s)
@export var music_db: float = -20.0                    # PLACEHOLDER (item 6): backing track volume (quiet; 12/6 designer: must not be loud)

# --- 0.3.5 item 1: juice player ---
@export var juice_enabled: bool = true                 # false (Dev and tests): nothing plays
@export var juice_pool_size: int = 6                   # PLACEHOLDER: shared burst emitters; all busy: the oldest is reused
@export var juice_max_live_particles: int = 60         # PLACEHOLDER (profile): halved after item 17's web CPU finding (designer 2026-12-03)
@export var flower_sway_amplitude: float = 0.03        # 0.3.5 item 11 (spec value): units of sway at a flower's top, 0 at its base
@export var flower_sway_speed: float = 1.0              # 0.3.5 item 11 (spec value): sway cycles per second
@export var juice_reduced_seconds_scale: float = 0.5  # PLACEHOLDER (0.3.5 item 2): Reduce motion plays "info cue" tweens at this share of their length, no overshoot
@export var spin_stream_lifetime: float = 0.6          # 0.3.5 item 4 (spec value): seconds a centrifuge droplet slides on the glass
@export var spin_stream_rate_max: float = 10.0         # 0.3.5 item 4 (profile): droplets per second at the top spin speed
@export var spin_bucket_wobble: float = 1.5            # 0.3.5 item 4: degrees the barrel tilts at the top spin speed
@export var juice_cull_offscreen: bool = true       # off-screen bursts and hidden streams do not play

# --- 0.3.5 item 3: uncapping pop and particles ---
@export var cell_pop_scale: float = 1.3                # today's pop (designer 2026-12-04: keep): x and z scale times frame_scale
@export var cell_pop_seconds: float = 0.18             # today's pop length; the cell leaves the frame this long after its scrape
@export var uncap_flake_count: int = 3                 # PLACEHOLDER: wax flakes per scraped cell
@export var uncap_droplet_count: int = 1               # PLACEHOLDER: honey droplets per scraped cell
@export var uncap_particle_spread: float = 0.3         # PLACEHOLDER: how far (m) particles scatter
@export var uncap_particle_lifetime: float = 0.5       # PLACEHOLDER (s): particles fall this long; never hide a cell longer (V14)
@export var uncap_burst_cap_per_sweep: int = 20        # PLACEHOLDER (profile): most particles one drag or Long Fork sweep spawns

# --- 0.3.5 item 5: pour stream, lid pop, jar landing (spec values) ---
@export var pour_stream_radius: float = 0.05           # m, times the Spigot's x scale (0.3.3 item 19), never under 0.05
@export var lid_pop_scale: float = 1.2                 # the lid's scale peak on jar_bottled (info cue)
@export var lid_pop_seconds: float = 0.15
@export var jar_land_squash: float = 0.15              # a landing jar: y shrinks and x/z grow by this share
@export var jar_land_seconds: float = 0.12

# --- 0.3.5 item 7: UI press, icon pop-in and bob, sheet slide (spec values) ---
@export var button_press_scale: float = 0.95           # a pressed button's drawn part; the touch rect never shrinks (V11)
@export var button_press_seconds: float = 0.08         # down, and again back up
@export var icon_pop_in_seconds: float = 0.18          # a floating icon's overshoot pop-in (info cue)
@export var icon_bob_amplitude_px: float = 4.0         # the drawn part only; the touch rect stays at rest
@export var icon_bob_seconds: float = 2.0              # one bob period
@export var sheet_slide_seconds: float = 0.2           # a sheet slides up over the dimmed farm (info cue)
# --- 0.3.5 item 8: patch petals and the Habitat bar tween (spec values) ---
@export var patch_petal_count: int = 6                 # petals a planted patch bursts (small PlaneMesh, one of three materials at random)
@export var habitat_bar_tween_seconds: float = 0.4     # the bar's fill tweens to its new value (info cue); the blossom icon bounces once
# --- 0.3.5 item 6: the sale (spec values unless marked) ---
@export var truck_coin_value: int = 3                  # PLACEHOLDER (0.3.5 play-test row 3): money one coin mesh on the truck bed stands for while it is away
@export var truck_coin_stack_max: int = 20             # PLACEHOLDER: most coin meshes on the bed
@export var truck_coin_radius: float = 0.22            # PLACEHOLDER: coin mesh radius (world units)
@export var truck_coin_height: float = 0.05            # PLACEHOLDER: coin mesh thickness (world units)
@export var money_coin_icon_px: float = 40.0           # PLACEHOLDER (row 4): the coin glyph left of MoneyLabel, square side in px
@export var sale_coin_count: int = 5                  # 2D coins flying from the Sell icon to MoneyLabel
@export var sale_coin_fly_seconds: float = 0.6         # one coin's flight
@export var sale_coin_stagger_seconds: float = 0.08    # PLACEHOLDER (spec says "staggered", no value): gap between coin starts
@export var sale_coin_size_px: float = 36.0            # PLACEHOLDER: coin diameter, never under the 28 px font minimum
@export var money_countup_seconds: float = 0.5         # MoneyLabel counts up to the new value (info cue); Economy.money is already new
@export var truck_depart_bounce: float = 0.08          # units the truck mesh bounces up once on leaving
@export var truck_bob_amplitude: float = 0.04          # units of the bob while it drives off and back
@export var truck_bob_seconds: float = 0.35            # one bob period
@export var truck_exhaust_puff_seconds: float = 0.4    # one exhaust puff every this many seconds while away
@export var truck_exhaust_grow_seconds: float = 0.8    # a puff grows and fades out over this long
@export var truck_dust_count: int = 3                  # dust puffs at the tyres on leaving
@export var truck_depart_bounce_seconds: float = 0.2   # PLACEHOLDER: length of the one bounce

# --- 0.3.5 item 9: victory confetti ---
@export var victory_confetti_count: int = 20           # (profile) petal pieces over the three petal materials; capped by juice_max_live_particles
@export var victory_confetti_seconds: float = 2.0      # how long the pieces drift down
@export var victory_confetti_depth: float = 8.0        # PLACEHOLDER: metres in front of the camera of the emitter row at the top of the screen

## 0.3.5 item 1: one preset per effect id (Type Object). kind burst/stream/tween; burst/stream: mesh (sphere/quad), material,
## count, lifetime (s), spread (deg), speed, gravity, scale; tween: property, to (multiplier), lifetime. All PLACEHOLDERS.
## Not exported: the Dev panel's generic rows only handle bool/int/float.
const PARTICLE_DIR: String = "res://materials/"
var juice_presets: Dictionary = {
	"wax_chips": {"kind": "burst", "mesh": "sphere", "material": PARTICLE_DIR + "particle_wax.tres", "count": 6, "lifetime": 0.6, "spread": 50.0, "speed": 1.5, "gravity": -9.8, "scale": 1.0},
	"honey_drops": {"kind": "burst", "mesh": "sphere", "material": PARTICLE_DIR + "particle_honey.tres", "count": 8, "lifetime": 0.7, "spread": 40.0, "speed": 1.5, "gravity": -9.8, "scale": 1.0},
	"uncap": {"kind": "burst", "mesh": "prism", "material": PARTICLE_DIR + "particle_wax.tres", "count": 3, "lifetime": 0.5, "spread": 50.0, "speed": 0.6, "gravity": -9.8, "scale": 1.0},   # item 3: the wax flakes of one scraped cell (count/lifetime/speed overridden from uncap_* config)
	"honey_stream": {"kind": "stream", "mesh": "sphere", "material": PARTICLE_DIR + "particle_honey.tres", "count": 12, "lifetime": 0.6, "spread": 12.0, "speed": 1.2, "gravity": -4.0, "scale": 0.8, "direction": Vector3(1.0, 0.0, 0.0)},   # direction + speed + gravity: PLACEHOLDER (centrifuge: thrown outward, slides down)
	"petals_pink": {"kind": "burst", "mesh": "quad", "material": PARTICLE_DIR + "particle_petal_pink.tres", "count": 8, "lifetime": 1.2, "spread": 60.0, "speed": 1.0, "gravity": -1.5, "scale": 1.0},
	"petals_lilac": {"kind": "burst", "mesh": "quad", "material": PARTICLE_DIR + "particle_petal_lilac.tres", "count": 8, "lifetime": 1.2, "spread": 60.0, "speed": 1.0, "gravity": -1.5, "scale": 1.0},
	"petals_buttercup": {"kind": "burst", "mesh": "quad", "material": PARTICLE_DIR + "particle_petal_buttercup.tres", "count": 8, "lifetime": 1.2, "spread": 60.0, "speed": 1.0, "gravity": -1.5, "scale": 1.0},
	"confetti": {"kind": "burst", "mesh": "plane", "material": PARTICLE_DIR + "particle_petal_pink.tres", "count": 7, "lifetime": 2.0, "spread": 75.0, "speed": 1.2, "gravity": -1.0, "scale": 1.0, "direction": Vector3(0.0, -1.0, 0.0)},   # item 9; material, count, lifetime set per call
	"exhaust_puff": {"kind": "burst", "mesh": "sphere", "material": PARTICLE_DIR + "particle_wax.tres", "count": 1, "lifetime": 0.8, "spread": 15.0, "speed": 0.3, "gravity": 0.5, "scale": 2.0, "grow": true, "fade": true},   # item 6: grows (scale_amount_curve) and fades; count 1 (PLACEHOLDER look)
	"truck_dust": {"kind": "burst", "mesh": "sphere", "material": PARTICLE_DIR + "particle_wax.tres", "count": 1, "lifetime": 0.6, "spread": 40.0, "speed": 0.4, "gravity": 0.0, "scale": 1.5, "grow": true, "fade": true},   # item 6: one per tyre puff
	"pulse": {"kind": "tween", "property": "scale", "to": 1.15, "lifetime": 0.25},
}

## 0.3.4 item 3: one sound preset per moment id (Type Object: a moment's file or settings change here, never in a script).
## Not exported on purpose: the Dev panel's generic rows only handle bool/int/float; its "Sounds" section (item 8) edits these in place.
## path: a file or a folder of variants; volume_db, pitch (1.0), pitch_jitter (+- random, 0), min_gap (s), loop. All PLACEHOLDERS.
const SFX_DIR: String = "res://assets/audio/sfx/"
var sfx_presets: Dictionary = {
	"uncap_pop": {"path": SFX_DIR + "uncap_pop.wav", "volume_db": -10.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.04, "loop": false},
	"bucket_land": {"path": SFX_DIR + "bucket_land.ogg", "volume_db": -10.0, "pitch": 1.0, "pitch_jitter": 0.12, "min_gap": 0.06, "loop": false},
	"crank_loop": {"path": SFX_DIR + "crank_loop/", "volume_db": -6.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": true},
	"honey_pour": {"path": SFX_DIR + "honey_pour.ogg", "volume_db": -6.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": false},
	"lid_pop": {"path": SFX_DIR + "lid_pop.ogg", "volume_db": -6.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": false},
	"jar_clink": {"path": SFX_DIR + "jar_clink.ogg", "volume_db": -6.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.08, "loop": false},
	"truck_start": {"path": SFX_DIR + "truck_start.ogg", "volume_db": -6.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": false},
	"truck_drive_off": {"path": SFX_DIR + "truck_drive_off.ogg", "volume_db": -8.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": false},
	"truck_arrive": {"path": SFX_DIR + "truck_drive_off.ogg", "volume_db": -12.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": false},   # PLACEHOLDER: reuses the drive-off file
	"sale_coins": {"path": SFX_DIR + "sale_coins/", "volume_db": -6.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.5, "loop": false},
	"buy_upgrade": {"path": SFX_DIR + "buy_upgrade.ogg", "volume_db": -6.0, "pitch": 1.0, "pitch_jitter": 0.02, "min_gap": 0.0, "loop": false},
	"patch_dig": {"path": SFX_DIR + "patch_dig/", "volume_db": -6.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": false},
	"patch_thump": {"path": SFX_DIR + "patch_thump/", "volume_db": -6.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": false},
	"hint_appear": {"path": SFX_DIR + "hint_appear/", "volume_db": -14.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": false},
	"ui_tap": {"path": SFX_DIR + "ui_tap.wav", "volume_db": -12.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": false},
	"panel_open": {"path": SFX_DIR + "panel_open.wav", "volume_db": -12.0, "pitch": 1.0, "pitch_jitter": 0.06, "min_gap": 0.0, "loop": false},
	"panel_close": {"path": SFX_DIR + "panel_close.wav", "volume_db": -12.0, "pitch": 1.0, "pitch_jitter": 0.06, "min_gap": 0.0, "loop": false},
	"victory": {"path": SFX_DIR + "victory.ogg", "volume_db": 0.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": false},
	"meadow_bed": {"path": SFX_DIR + "meadow_bed.ogg", "volume_db": 0.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": false},   # volume_db is a trim on sfx_meadow_db
	"bee_hum": {"path": SFX_DIR + "bee_hum/", "volume_db": 0.0, "pitch": 1.0, "pitch_jitter": 0.0, "min_gap": 0.0, "loop": true},
}

const DEFAULT_PATH :="res://scripts/default_config.tres"
const DEV_PATH := "user://dev_config.json"   # only the values that differ from the defaults (name -> value); the old full-snapshot dev_config.tres is no longer read
const DEV_SETTING := "chill_bee/dev_mode"

static var _live: GameConfig


## 0.4 item 6: true from Deep Frame level 1 (frames are deeper, rise further and are framed wider).
func is_deep() -> bool:
	return UpgradeLevel.of("deep_frame") >= 1


## 0.4 item 6: rows in one frame: grid_rows, times deep_frame_rows_factor from Deep Frame level 1.
func frame_rows() -> int:
	return grid_rows * (maxi(deep_frame_rows_factor, 1) if is_deep() else 1)


## 0.4 item 6: how far a frame rises: frame_rise, or deep_frame_rise from Deep Frame level 1.
func current_frame_rise() -> float:
	return deep_frame_rise if is_deep() else frame_rise


## 0.4 item 6: the first zoom's ortho size: zoom_size, or deep_frame_zoom_size from Deep Frame level 1 (0 = fall back to zoom_size).
func current_zoom_size() -> float:
	if is_deep() and deep_frame_zoom_size > 0.0:
		return deep_frame_zoom_size
	return zoom_size


## Cells in one frame (the grid, read when used).
func cells_per_frame() -> int:
	return grid_cols * frame_rows()


## 0.4 item 5: jars one frame holds = frame_jars + deep_frame_jars_per_level x Deep Frame level (2 to 5). Every reader uses this.
func jars_per_frame() -> int:
	var lv: int = clampi(UpgradeLevel.of("deep_frame"), 0, deep_frame_max_level)
	return frame_jars + deep_frame_jars_per_level * lv


## Jars one cell is worth: jars_per_frame / cells_per_frame (2 / 35 at base).
func cell_value() -> float:
	return float(jars_per_frame()) / float(maxi(cells_per_frame(), 1))


## Seconds a lid takes to open or close: the lift plus the fall.
func lid_move_seconds() -> float:
	return maxf(lid_lift_seconds, 0.0) + maxf(lid_drop_seconds, 0.0)


## Cells the centrifuge bucket holds when full.
func bucket_capacity_cells() -> int:
	return centrifuge_capacity_frames * cells_per_frame()


## True when the custom project setting chill_bee/dev_mode is on (Dev mode spec).
static func dev_mode_enabled() -> bool:
	return bool(ProjectSettings.get_setting(DEV_SETTING, false))


## A new config load: a fresh copy of default_config.tres. With Dev mode on, user://dev_config.tres is laid over it;
## with Dev mode off that file is ignored. Not shared: scripts that need the live values use live().
static func load_default() -> GameConfig:
	var cfg: GameConfig = fresh_default()
	if dev_mode_enabled() and FileAccess.file_exists(DEV_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DEV_PATH))
		if parsed is Dictionary:
			var names: PackedStringArray = value_names(cfg)
			for key: Variant in (parsed as Dictionary):
				var n: String = str(key)
				if not names.has(n):
					continue
				var cur: Variant = cfg.get(n)
				var v: Variant = (parsed as Dictionary)[key]
				if cur is bool:
					cfg.set(n, bool(v))
				elif cur is int:
					cfg.set(n, int(v))
				elif cur is float:
					cfg.set(n, float(v))
	return cfg


## The one shared live config (the same instance as Economy.config). Every script holds it, and Dev mode edits it,
## so an edit is seen everywhere at once. Loaded on first use through load_default().
static func live() -> GameConfig:
	if _live == null:
		_live = load_default()
	return _live


## A fresh copy of default_config.tres without any Dev mode overlay (the numbers Dev mode shows as defaults).
static func fresh_default() -> GameConfig:
	return ResourceLoader.load(DEFAULT_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as GameConfig


## Models a restart for the live config: reloads it in place from the defaults and the saved dev file.
static func reload_live() -> GameConfig:
	apply_from(live(), load_default())
	return live()


## Names of every exported value, in declaration order (the rows of the Dev mode panel).
static func value_names(cfg: GameConfig) -> PackedStringArray:
	var names := PackedStringArray()
	for prop in cfg.get_property_list():
		if (int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0 and (int(prop["usage"]) & PROPERTY_USAGE_EDITOR) != 0:
			names.append(String(prop["name"]))
	return names


## Copies every exported value from source onto target.
static func apply_from(target: GameConfig, source: GameConfig) -> void:
	for value_name in value_names(target):
		target.set(value_name, source.get(value_name))
