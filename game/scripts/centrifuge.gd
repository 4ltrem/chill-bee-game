# Implements GDD 2 (Stage 1 end and Stage 2 extraction and bottling, on the farm) and 8 (Accessibility: holding is built in).
# 0.1 Harvest (game/specs/0.1-harvest.md): the centrifuge is a glass bucket with a spigot and a steel lid that carries the crank.
# State machine EMPTY -> LOADING -> FULL -> CRANKING -> DONE -> BOTTLING -> EMPTY (DONE lasts one frame: bottling starts by itself, 0.1.2). Cells scraped from the frames arrive while the lid is
# off (EMPTY, LOADING); the lid goes on when the bucket holds its capacity in cells or main.gd closes it. Counted turns obey the tap cap
# (max_tap_rate); a hold counts one turn on press, then max_tap_rate per second. Crank input arrives only through _unhandled_input while
# CRANKING and crank_enabled (false during the zoom). Honey is tracked in jars (float): turns needed = ceil(jars x taps_per_jar), a part-full
# bucket bottles floor(jars) jars and the leftover carries into the next batch. Logic changes state at the call; tweens only draw it.
# Every tunable is read from the config when used (Dev mode edits apply at once). The model comes from centrifuge.tscn (names below).
class_name Centrifuge
extends Node3D

enum State { EMPTY, LOADING, FULL, CRANKING, DONE, BOTTLING }

signal state_changed(state: int)
signal extraction_progress(done: float, total: float)
signal turn_counted(turns: int)
signal extraction_done
signal jar_bottled(count: int)
signal jar_requested(delay: float, outlet: int)   # an empty jar should fly from the crate to outlet `outlet` (0 = nearest the centre), starting after `delay` s and taking jar_fly_seconds
signal bottling_done(jars: int)
signal lid_moved(open: bool)

const EPS: float = 1.0e-6          # float slack for jars x taps and floor(jars)
const HEAP_RADIUS: float = 3.0     # (0.1.4 fix: was 3.4, outer cells poked past the glass) the heap's layers fill a disc of this radius, in HeapRoot units (inside the glass: 1.0 / HeapRoot's 0.25 = 4.0, less a cell's 0.46)
const HEAP_LAYER: float = 0.3      # one heap layer's height (a cell's height), in HeapRoot units
const HEAP_PER_LAYER: int = 40     # cells per layer, spread over the disc (a 5-frame bucket is 5 layers)
const GOLDEN_ANGLE: float = 2.39996
const GEAR_TEETH: Array[int] = [16, 17, 11, 10, 8, 6]   # spec 0.2 item 4: each gear's own tooth count, Gear1..Gear6

@export var config: GameConfig = GameConfig.live()

var state: int = State.EMPTY
## Cells in the bucket, and the honey in the bucket in jars (cells' honey plus the leftover carried from the last batch).
var cells: int = 0
var leftover_jars: float = 0.0
var lid_open: bool = true
## False during the zoom: no crank input counts.
var crank_enabled: bool = true:
	set(value):
		crank_enabled = value
		if not value:
			holding = false
## Honey in jars (floats): the batch total and how much is extracted so far. Bottled jars are whole.
var jars_total: float = 0.0
var jars_extracted: float = 0.0
var jars_bottled: int = 0
var _bottle_count: int = 0
var turns_counted: int = 0
var holding: bool = false
var spin_speed: float = 0.0

var _clock: float = 0.0
var _last_turn: float = -1.0e9
var _hold_turns: float = 0.0
var _hold_time: float = 0.0
var _bottle_timer: float = 0.0
var _hold_source: String = ""
var _landed: int = 0               # cells whose flight finished (drawn in the heap)

var _spinner: Node3D
var _lid: Node3D
var _lid_spot: Node3D
var _lid_motion: LidMotion
var _lid_on_left: float = 0.0      # seconds until the closing lid's visual has landed (0.3.2 item 11)
var _crank_queued: bool = false    # begin_crank came before the lid landed: start when it does
var _stop_left: float = 0.0   # seconds of the barrel's ease-out still to run before the lid lifts
var _stop_w0: float = 0.0
var _stop_total: float = 0.0
var _stream_on: bool = false        # 0.3.5 item 4: the honey stream is running
var _wobbled: bool = false
var _clock_wobble: float = 0.0
var _crank_sounding: bool = false  # 0.3.4 item 5: the crank_loop sound is on
var _stop_k: float = 0.0
var _stop_start: float = 0.0
var _stop_target: float = 0.0
var _mouth: Node3D
var _heap_root: Node3D
var _heap_scale0: float = 0.0           # HeapRoot's scene scale, the base of the glass radius
var _heap_radius: float = HEAP_RADIUS   # the disc radius in HeapRoot units (follows the cell size)
var _heap: Array[Node3D] = []
var _heap_melting: bool = false
var _melt_material: StandardMaterial3D
var _last_melt: float = -1.0
var _last_shown: int = -1
var _honey_level: MeshInstance3D
var _honey_bottom: Node3D
var _honey_top: Node3D
var _spigot_jar: Node3D
var _spigot_jar_base: Vector3 = Vector3.ZERO   # the scene's jar spot; config.spigot_jar_drop lowers it
## 0.3.5 row 13c: every direct Node3D child but SpigotJar and the stand lifts by config.centrifuge_raise (live in Dev), so the jar keeps
## its ground spot and the pour has a gap. Bob's placeholder stand goes in the scene as a Node3D named CentrifugeStand (stays on the ground).
const LEAN_OUT_PER_RAISE: float = 0.45   # LidLeanSpot moves this far out (local -x) per unit of raise (lid tilt ~70 deg)
const RAISE_EXEMPT: Array[String] =["SpigotJar", "CentrifugeStand", "LidLeanSpot", "CentrifugeLidSpot"]   # the lid's lean spots stay on the ground
var _lifted: Array[Node3D] = []
var _raise_local: float = 0.0   # the lift applied so far, in this node's own units
var _crank: Node3D   # Lid/.../Crank (0.2 item 11): turns with Gear1 at the same rate and direction
var _gears: Array[Node3D] = []   # Lid/Gears/Gear1..Gear6 (0.2 item 4), found by name
var _fetch_remaining: float = 0.0  # seconds before the next empty jar is at the spigot (its delay plus jar_fly_seconds); the fill waits for it
## True when main.gd draws the jars itself (a traveling jar per fetch): the SpigotJar node then stays hidden.
var external_jars: bool = false
var _lid_hold: float = 0.0         # seconds the spigot jar still shows full with its lid after a jar finishes (visual only)


# --- the bucket ---

## Honey in the bucket in jars, from the integer cell count (never summed per cell): cells x frame_jars / cells_per_frame, plus the leftover.
var jars: float:
	get:
		return float(cells) * config.cell_value() + leftover_jars

## Cells the bucket holds when full.
func capacity_cells() -> int:
	return config.bucket_capacity_cells()


## Jars the bucket holds when full (the honey level's maximum).
func capacity_jars() -> float:
	return float(config.centrifuge_capacity_frames * config.jars_per_frame())


## True when scraped cells can go into the bucket: lid off, not yet full.
func accepts_cells() -> bool:
	return lid_open and (state == State.EMPTY or state == State.LOADING) and cells < capacity_cells()


## Same as accepts_cells (revision 3's name).
func has_room() -> bool:
	return accepts_cells()


func room_cells() -> int:
	if not accepts_cells():
		return 0
	return capacity_cells() - cells


## n cells worth `jar_amount` jars arrive (counted now; drawn when `land_cells` is called). Takes only what fits, scaling the honey.
## The lid goes on when the bucket is full. Returns the cells taken.
func add_cells(n: int, jar_amount: float, close_delay: float = -1.0) -> int:
	var taken: int = mini(n, room_cells())
	if taken <= 0:
		return 0
	cells += taken   # jar_amount is informational: the jars derive from the cell count
	if state == State.EMPTY:
		_set_state(State.LOADING)
	if cells >= capacity_cells():
		close_lid(close_delay)
	return taken


## 0.4 item 10 (save_game.gd): the bucket's cells and carried honey. A batch in progress (cranking, done, bottling) is saved as
## `batch` with the jars already bottled, so it loads as a FULL bucket holding the same unbottled jars.
func save_state() -> Dictionary:
	var batch: bool = state == State.CRANKING or state == State.DONE or state == State.BOTTLING
	return {"cells": cells, "leftover": leftover_jars, "batch": batch, "bottled": jars_bottled if batch else 0}


## Takes a saved state: EMPTY, LOADING or FULL as it was; a batch in progress becomes FULL (lid on) minus the jars it had bottled.
func load_state(d: Dictionary) -> void:
	var per_cell: float = config.cell_value()
	var count: int = clampi(int(d.get("cells", 0)), 0, capacity_cells())
	var rest: float = maxf(float(d.get("leftover", 0.0)), 0.0)
	var bottled: int = maxi(int(d.get("bottled", 0)), 0)
	if bottled > 0:
		var honey: float = maxf(float(count) * per_cell + rest - float(bottled), 0.0)
		count = mini(floori(honey / maxf(per_cell, EPS) + EPS), capacity_cells())
		rest = maxf(honey - float(count) * per_cell, 0.0)
	cells = count
	leftover_jars = rest
	_landed = count
	jars_total = 0.0
	jars_extracted = 0.0
	jars_bottled = 0
	_bottle_count = 0
	turns_counted = 0
	_bottle_timer = 0.0
	_fetch_remaining = 0.0
	_crank_queued = false
	_stop_left = 0.0
	_lid_on_left = 0.0
	spin_speed = 0.0
	_reset_crank()
	var closed: bool = count > 0 and (bool(d.get("batch", false)) or count >= capacity_cells())
	lid_open = not closed
	if _lid_motion != null:
		_lid_motion.apply(0.0 if closed else 1.0)   # 0 = on the bucket, 1 = on the ground beside it
	_set_state(State.FULL if closed else (State.LOADING if count > 0 else State.EMPTY))


## A flying cell arrived: draw it in the heap.
func land_cells(n: int = 1) -> void:
	_landed = mini(_landed + n, cells)


## The lid goes on a bucket that has cells in it and is not closed yet. Returns true if it closed.
func close_lid(delay: float = -1.0) -> bool:
	if not lid_open or cells <= 0 or not (state == State.EMPTY or state == State.LOADING):
		return false
	var opening: float = seconds_until_lid_open()   # the lid may still be lifting (after bottling, the pile loads at once)
	lid_open = false
	if delay < 0.0:
		delay = config.cell_fly_seconds if _landed < cells else 0.0   # wait for cells still in flight
	if opening > 0.0 and is_inside_tree():
		# designer play-test 11/23: starting the close tween now killed the open one, so the lid never lifted for the pile.
		# Let the lift finish, then close after the rest of the delay.
		var rest: float = maxf(delay - opening, 0.0)
		if _lid_motion != null:
			_lid_motion.close_after_open(rest)   # chained after the open tween, so the lift always completes
	else:
		_move_lid_visual(false, delay)
	# 0.3.2 item 11: cranking waits until the lid's visual is fully on
	_lid_on_left = 0.0
	if _lid_motion != null and is_inside_tree():
		_lid_on_left = maxf(delay, opening) + LidMotion.total_seconds(config)
	_set_state(State.FULL)
	lid_moved.emit(false)
	return true


func _open_lid() -> void:
	lid_open = true
	var delay: float = 0.0
	var stop_s: float = maxf(config.barrel_stop_seconds, 0.0)
	if spin_speed > 0.01 and stop_s > 0.0 and _spinner != null:
		# 0.1.3c: the barrel eases to rest (linear slow-down) at the next quarter turn, then the lid lifts
		var quarter: float = PI * 0.5
		var ang: float = _spinner.rotation.y
		var turns: float = roundf((ang + spin_speed * stop_s * 0.5) / quarter)   # nearest quarter turn to a linear stop of barrel_stop_seconds
		while (turns * quarter - ang) > spin_speed * stop_s * 0.95 and (turns - 1.0) * quarter > ang + 0.001:
			turns -= 1.0
		if turns * quarter <= ang + 0.001:
			turns = ceilf(ang / quarter + 0.001)
		_stop_target = turns * quarter
		_stop_w0 = spin_speed   # starts at the current speed and only falls: speed = w0 * (1 - u)^k, ending exactly on the quarter turn
		_stop_start = ang
		var dist: float = _stop_target - ang
		_stop_total = stop_s
		if dist > spin_speed * stop_s * 0.95:   # slow barrel: the next quarter is too far for the time, so the stop is linear and stretches
			_stop_total = 2.0 * dist / spin_speed
		_stop_k = maxf(spin_speed * _stop_total / dist - 1.0, 0.0)
		_stop_left = _stop_total
		delay = _stop_total
	elif _spinner != null:
		spin_speed = 0.0
		_spinner.rotation.y = snappedf(_spinner.rotation.y, PI * 0.5)
	_move_lid_visual(true, delay)
	lid_moved.emit(true)


## Where flying cells aim (world space): the bucket's mouth.
func bucket_mouth_position() -> Vector3:
	if _mouth != null and _mouth.is_inside_tree():
		return _mouth.global_position
	return global_position + Vector3.UP * 1.5 if is_inside_tree() else position


## 0.1.4 item 5: draws heap cells at `world_size` (the frame cell size). The heap still fills the same disc in the glass.
func set_cell_world_size(world_size: float) -> void:
	if _heap_root == null or world_size <= 0.0:
		return
	if _heap_scale0 <= 0.0:
		_heap_scale0 = _heap_root.scale.x
	var parent_scale: float = _heap_root.get_parent_node_3d().global_transform.basis.get_scale().x if _heap_root.get_parent_node_3d() != null else 1.0
	var local: float = world_size / maxf(parent_scale, 0.0001)
	_heap_root.scale = Vector3.ONE * local
	_heap_radius = HEAP_RADIUS * _heap_scale0 / local
	_last_shown = -1   # redraw the cells already in the heap at the new size
	for cell in _heap:
		var i: int = _heap.find(cell)
		var layer: int = i / HEAP_PER_LAYER
		var k: int = i % HEAP_PER_LAYER
		var radius: float = sqrt((float(k) + 0.5) / float(HEAP_PER_LAYER)) * _heap_radius
		var angle: float = float(k) * GOLDEN_ANGLE + float(layer) * 1.3
		cell.position = Vector3(cos(angle) * radius, HEAP_LAYER * (float(layer) + 0.5), sin(angle) * radius)


## The drawn size of one heap cell (HeapRoot's scale).
func heap_cell_scale() -> float:
	if _heap_root != null and _heap_root.is_inside_tree():
		return _heap_root.global_transform.basis.get_scale().x
	return 1.0


# --- crank ---

## Counted crank turns the bucket needs: ceil(jars x taps_per_jar) for the honey in its CELLS. The carried leftover was extracted
## in an earlier batch, so it needs no turns again (it still counts in `jars` and is bottled).
func turns_needed() -> int:
	var cell_jars: float = float(cells) * config.cell_value()
	var base: float = cell_jars * float(config.taps_per_jar)
	if base <= EPS:
		return 0
	return maxi(ceili(base * gearing_multiplier() - EPS), 1)   # 0.2 item 4: ceil(base x (1 - cut x level)), at least 1


# --- 0.2 item 4: Centrifuge Gearing ---

## Test hook: a level >= 0 replaces the Economy's Gearing level.
var gearing_level_override: int = -1


## Gearing level in use (0 to gearing_max_level).
func gearing_level() -> int:
	var level: int = gearing_level_override if gearing_level_override >= 0 else UpgradeLevel.of("gearing")
	return clampi(level, 0, config.gearing_max_level)


## Share of the base crank turns and ramp time that remain: 1 - gearing_cut_per_level x level (never below 0).
func gearing_multiplier() -> float:
	return maxf(1.0 - config.gearing_cut_per_level * float(gearing_level()), 0.0)


## The after-automation time cut multiplier: only with the motor owned (Dev toggle "own motor" in 0.2), else 1.
func post_auto_multiplier() -> float:
	if not motor_owned():
		return 1.0
	return maxf(1.0 - config.gearing_post_auto_time_cut_per_level * float(gearing_level()), 0.0)


## 0.4 item 2: the motor is owned (bought, or the Dev toggle).
func motor_owned() -> bool:
	var economy: Node = get_node_or_null("/root/Economy")   # by path so the script also compiles in --script test runs
	return config.dev_own_motor or (economy != null and economy.owns_motor())


## 0.4 item 2: seconds one motor spin takes: motor_spin_seconds x the after-automation cut.
func motor_spin_time() -> float:
	return maxf(config.motor_spin_seconds * post_auto_multiplier(), 0.001)


var _motor_clock: float = 0.0
var _motor_node: Node3D


## Hold-to-crank ramp time: hold_ramp_seconds x gearing multiplier (x the after-automation cut with the motor owned).
func ramp_seconds() -> float:
	return config.hold_ramp_seconds * gearing_multiplier() * post_auto_multiplier()


## Test hook: a level >= 0 replaces the Economy's Spigot Flow level.
var spigot_level_override: int = -1


var _spigot: MeshInstance3D
var _spigot_level_drawn: int = -1


const MAX_SPIGOT_LEVEL: int = 3   # SpigotLevel1..SpigotLevel3 groups (props/spigot_levels.tscn)
const OUTLET_SPACING: float = 0.4   # nozzles sit 0.4 apart (spec 0.3.6 item 6; the groups' nozzles in spigot_levels.tscn)
var _spigot_levels: Array[Node3D] = []
var _round_jars: int = 0   # jars in the pour round now running (0 between rounds)
var _pour_streams: Array[MeshInstance3D] = []


## The Spigot Flow level in use (the test hook, else the Economy's), clamped to 0..spigot_flow_max_level.
func spigot_level() -> int:
	var level: int = spigot_level_override if spigot_level_override >= 0 else UpgradeLevel.of("spigot_flow")
	return clampi(level, 0, mini(config.spigot_flow_max_level, config.spigot_jars_at_once.size() - 1))


## Jars filled at once at the current level (config.spigot_jars_at_once[level]).
func jars_at_once() -> int:
	return maxi(config.spigot_jars_at_once[spigot_level()], 1)


## Local x of each of `count` outlets (nozzles OUTLET_SPACING apart, centred), nearest the centre first, then outward (left before right).
func outlet_offsets(count: int) -> Array[float]:
	var xs: Array[float] = []
	for k in count:
		xs.append((float(k) - float(count - 1) * 0.5) * OUTLET_SPACING)
	xs.sort_custom(func(a: float, b: float) -> bool:
		var da: float = absf(a)
		var db: float = absf(b)
		return a < b if is_equal_approx(da, db) else da < db)
	return xs


## Spec 0.3.6 item 6: level 0 shows today's Spigot; at level n only SpigotLevel<n> shows (each at scale 1; no widening).
## Redraws only when the level changes.
func update_spigot_level() -> void:
	var level: int = spigot_level()
	if level == _spigot_level_drawn:
		return
	_spigot_level_drawn = level
	if _spigot != null:
		_spigot.visible = level == 0
	for i in _spigot_levels.size():
		if _spigot_levels[i] != null:
			_spigot_levels[i].visible = (i + 1) == level


## Bottling seconds per round (every level the same): bottling_seconds_per_jar, with the after-automation cut when gearing_post_auto_cut_includes_bottling.
func bottling_seconds() -> float:
	var s: float = config.bottling_seconds_per_jar
	if config.gearing_post_auto_cut_includes_bottling:
		s *= post_auto_multiplier()
	return s


## Gear nodes shown at the current level: Gear1..Gear(N + 1).
func gears_shown() -> int:
	return gearing_level() + 1


## Back at the second stop: drop a crank that was waiting for the lid (the bucket stays FULL).
func cancel_queued_crank() -> void:
	_crank_queued = false


## The centrifuge icon was tapped: start cranking.
func begin_crank() -> void:
	if state != State.FULL:
		return
	if not lid_is_on():
		_crank_queued = true   # starts by itself in advance() the moment the lid lands
		return
	_crank_queued = false
	_reset_crank()
	turns_counted = 0
	jars_extracted = leftover_jars
	jars_bottled = 0
	jars_total = jars
	_motor_clock = 0.0
	_bottle_count = floori(jars + EPS)
	_set_state(State.CRANKING)
	extraction_progress.emit(jars_extracted, jars_total)
	if turns_needed() <= 0:
		_finish_extraction()


## One crank turn. Counted only in CRANKING with crank_enabled, and only if at least 1 / max_tap_rate s passed since the last
## counted turn. Returns true if it counted.
func tap() -> bool:
	if state != State.CRANKING or not crank_enabled or not lid_is_on():
		return false
	if _clock - _last_turn < 1.0 / maxf(config.max_tap_rate, 0.001) - 0.000001:
		return false
	_count_turn()
	return true


## Press and release. Turns accrue at max_tap_rate while held. The press's own turn is counted by the input
## handler calling tap(); set_holding(true) itself does not count a turn.
func set_holding(value: bool) -> void:
	if value:
		if state != State.CRANKING or not crank_enabled or not lid_is_on():
			return
		if not holding:
			holding = true
			_hold_turns = 0.0
			_hold_time = 0.0
	else:
		holding = false
		_hold_turns = 0.0
		_hold_time = 0.0


## Opens the spigot and starts bottling (called by advance() one frame after extraction ends; tests may call it directly).
func open_spigot() -> void:
	if state != State.DONE:
		return
	_bottle_timer = 0.0
	_fetch_remaining = 0.0
	_set_state(State.BOTTLING)
	if _bottle_count > 0:
		_begin_round()


## A round fills min(the level's outlets, whole jars left in the batch) jars. Each empty flies in (one jar_requested each, with its
## outlet, 0 = nearest the centre); the fill starts when they have landed. The supply of empties is unlimited until 0.3.7 item 3.
func _begin_round() -> void:
	_round_jars = mini(jars_at_once(), _bottle_count - jars_bottled)
	_fetch_remaining = maxf(config.jar_fly_seconds, 0.0)
	for i in _round_jars:
		jar_requested.emit(0.0, i)


## Where outlet `i` of the current round's jars stands (world space): straight below its nozzle, at the SpigotJar spot's height and depth.
func outlet_position(i: int) -> Vector3:
	var offsets: Array[float] = outlet_offsets(jars_at_once())
	var x: float = offsets[clampi(i, 0, offsets.size() - 1)]
	if _spigot_jar != null and _spigot_jar.is_inside_tree():
		var local: Vector3 = _spigot_jar_base + Vector3(x, -config.spigot_jar_drop, 0.0)
		return _spigot_jar.get_parent().to_global(local)
	return (global_position if is_inside_tree() else position) + Vector3(x, 0.0, 0.0)


## Where outlet `i`'s stream leaves (world space): over its jar, at the height of its nozzle (the shown SpigotLevel group's Nozzles child
## nearest in x), else of the Spigot.
func outlet_nozzle_position(i: int) -> Vector3:
	var p: Vector3 = outlet_position(i)
	var level: int = spigot_level()
	if level >= 1 and level <= _spigot_levels.size() and _spigot_levels[level - 1] != null and _spigot_levels[level - 1].is_inside_tree():
		var nozzles: Node = _spigot_levels[level - 1].find_child("Nozzles", true, false)   # contract: optional (inside a prop scene instanced at run time)
		if nozzles != null:
			var best: float = INF
			for n in nozzles.get_children():
				if n is Node3D:
					var d: float = absf((n as Node3D).global_position.x - p.x)
					if d < best:
						best = d
						p.y = (n as Node3D).global_position.y
			return p
	if _spigot != null and _spigot.is_inside_tree():
		p.y = _spigot.global_position.y
	return p


## The drawn size of a jar at the spigot (its world scale).
func spigot_jar_scale() -> float:
	if _spigot_jar != null and _spigot_jar.is_inside_tree():
		return _spigot_jar.global_transform.basis.get_scale().x
	return 1.0


## Where jars land under the spigot and leave from (world space): the SpigotJar node's place.
func spigot_position() -> Vector3:
	if _spigot_jar != null and _spigot_jar.is_inside_tree():
		return _spigot_jar.global_position
	return global_position if is_inside_tree() else position


## Per-frame logic, separate from _process so it can be tested headless.
func advance(delta: float) -> void:
	_clock += delta
	if _lid_on_left > 0.0:
		_lid_on_left = maxf(_lid_on_left - delta, 0.0)
	if _crank_queued:
		if state != State.FULL:
			_crank_queued = false
		elif lid_is_on():
			begin_crank()
	if _motor_node != null:
		_motor_node.visible = motor_owned()
	if state == State.FULL and motor_owned():
		begin_crank()   # 0.4 item 2: a full bucket spins by itself (waits for the lid if it is not on yet)
	if state == State.CRANKING and motor_owned() and lid_is_on():
		_advance_motor(delta)
	var held: bool = holding and state == State.CRANKING and crank_enabled
	if held:
		_hold_time += delta
		_hold_turns += delta * config.max_tap_rate
		while _hold_turns >= 1.0 and state == State.CRANKING:
			_hold_turns -= 1.0
			_count_turn()
	spin_speed = maxf(spin_speed - config.spin_decay * delta, 0.0)
	if held:
		var ramp: float = clampf(_hold_time / maxf(ramp_seconds(), 0.001), 0.0, 1.0)
		spin_speed = maxf(spin_speed, config.spin_max * ramp)
	if state == State.DONE:
		open_spigot()   # no Continue: bottling starts by itself after extraction; this frame's time is not counted
		return
	if state == State.BOTTLING:
		_advance_bottling(delta)


## 0.4 item 2: the motor turns the crank by itself; the counted turns follow the spin's progress, so extraction reaches DONE
## after motor_spin_time() whatever turns_needed() is.
func _advance_motor(delta: float) -> void:
	_motor_clock += delta
	var spin_time: float = motor_spin_time()
	var frac: float = clampf(_motor_clock / spin_time, 0.0, 1.0)
	var target: int = ceili(frac * float(turns_needed()) - EPS)
	if _motor_clock >= spin_time:
		target = turns_needed()
	while turns_counted < target and state == State.CRANKING:
		_count_turn()
	if state == State.CRANKING:
		spin_speed = maxf(spin_speed, config.spin_max)   # the crank and gears turn with no input


## Spec 0.3.6 item 6: pour rounds. A round's empties fly in together, fill together over one round time (bottling_seconds()), and leave together
## (one jar_bottled each); the next round starts as they leave. bottling_done comes once, after the last round.
func _advance_bottling(delta: float) -> void:
	var per_round: float = maxf(bottling_seconds(), 0.001)
	_bottle_timer += delta   # one cycle per round: the empties fly in, then they fill; the cycle is exactly per_round
	while jars_bottled < _bottle_count and _bottle_timer >= per_round:
		_bottle_timer -= per_round
		var done: int = _round_jars
		_lid_hold = config.jar_lid_seconds
		for i in done:
			jars_bottled += 1
			jar_bottled.emit(jars_bottled)
		_round_jars = 0
		if jars_bottled < _bottle_count:
			_begin_round()   # the full jars leave as the next empties fly in
	if jars_bottled >= _bottle_count:
		_round_jars = 0
		_bottle_timer = 0.0
		_fetch_remaining = 0.0
		var bottled: int = _bottle_count
		# The leftover fraction stays in the bucket for the next batch; the combs are gone and the lid lifts off.
		var rest: float = jars_total - float(bottled)
		leftover_jars = rest if rest > EPS else 0.0
		cells = 0
		_landed = 0
		_open_lid()
		_set_state(State.EMPTY)
		bottling_done.emit(bottled)


func _count_turn() -> void:
	_last_turn = _clock
	turns_counted += 1
	spin_speed = minf(spin_speed + config.spin_impulse, config.spin_max)
	var extracted: float = minf(jars_total, leftover_jars + float(floori(float(turns_counted) / float(maxi(config.taps_per_jar, 1)) + EPS)))
	if extracted != jars_extracted:
		jars_extracted = extracted
		extraction_progress.emit(jars_extracted, jars_total)
	turn_counted.emit(turns_counted)
	if turns_counted >= turns_needed():
		_finish_extraction()


func _finish_extraction() -> void:
	holding = false
	jars_extracted = jars_total
	_set_state(State.DONE)
	extraction_done.emit()


func _reset_crank() -> void:
	holding = false
	_hold_turns = 0.0
	_hold_time = 0.0
	_last_turn = -1.0e9


func _set_state(new_state: int) -> void:
	state = new_state
	if state != State.CRANKING:
		holding = false
	state_changed.emit(state)


# --- what the glass shows (pure functions of the logic, so they are testable) ---

## 0 until the first turn, 1 when the combs are fully melted: turns counted over turns needed.
func melt_fraction() -> float:
	match state:
		State.CRANKING:
			# 0.3.5 row 7: a held crank adds the part-turn it has accrued (_hold_turns, 0 to 1), so the fill rises smoothly with the spin's
			# time at every Gearing level (few turns = big steps otherwise) and is exactly 1 on the turn that ends it
			var partial: float = _hold_turns if holding else 0.0
			return clampf((float(turns_counted) + partial) / float(maxi(turns_needed(), 1)), 0.0, 1.0)
		State.DONE, State.BOTTLING:
			return 1.0
	return 0.0


## Honey in the bucket in jars: the leftover, plus the combs' honey as they melt, then dropping jar by jar while bottling.
func honey_jars() -> float:
	if state == State.BOTTLING:
		var frac: float = 0.0
		if jars_bottled < _bottle_count:
			frac = clampf(_fill_fraction(), 0.0, 0.999)   # the same value the jar draws (spigot_jar_fraction)
		return maxf(jars_total - float(jars_bottled) - frac * float(_round_jars), 0.0)
	return leftover_jars + maxf(jars - leftover_jars, 0.0) * melt_fraction()


## The honey level as a fraction of the bucket's capacity (0 to 1).
func honey_level_fraction() -> float:
	return clampf(honey_jars() / maxf(capacity_jars(), 0.001), 0.0, 1.0)


# --- input: crank turns come only through _unhandled_input while CRANKING ---

# 0.3.2 item 5: input stops counting while the app is paused
var _app_paused: bool = false


# 0.3.2 item 5: input stops counting while the app is paused
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_app_paused = true
		if holding:
			set_holding(false)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_app_paused = false


func _unhandled_input(event: InputEvent) -> void:
	if _app_paused:   # 0.3.2 item 5: input stops counting while the app is paused
		return
	if state != State.CRANKING or not crank_enabled or not is_visible_in_tree():
		return
	# Touch and mouse are emulated into each other, so one press can arrive as both. A second press while already
	# holding is a no-op in set_holding, and a release of either ends the hold, so a press never counts twice.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_press(event.pressed, "mouse")
	elif event is InputEventScreenTouch:
		_press(event.pressed, "touch")


func _press(pressed: bool, source: String) -> void:
	if pressed:
		if holding or state != State.CRANKING or not crank_enabled:
			return   # the emulated twin of a press already being held
		_hold_source = source
		tap()
		set_holding(true)
	else:
		set_holding(false)


# --- visuals: the parts come from centrifuge.tscn by name ---

func _ready() -> void:
	_spinner = find_child("Spinner", true, false) as Node3D
	_lid = find_child("Lid", true, false) as Node3D
	_crank = find_child("Crank", true, false) as Node3D
	_motor_node = find_child("Motor", true, false) as Node3D   # 0.4 item 2: Bob's motor box, shown only while the motor is owned  # contract: optional (guarded; the 0.3.6 nozzle variant scenes have none)
	_lid_spot = find_child("LidLeanSpot", true, false) as Node3D   # 0.1.3c: the lid leans against the bucket like the hive's (shared LidMotion)
	if _lid_spot == null:
		_lid_spot = find_child("CentrifugeLidSpot", true, false) as Node3D
	_mouth = find_child("BucketMouth", true, false) as Node3D
	_heap_root = find_child("HeapRoot", true, false) as Node3D
	_honey_level = find_child("HoneyLevel", true, false) as MeshInstance3D
	_honey_bottom = find_child("HoneyBottom", true, false) as Node3D
	_honey_top = find_child("HoneyTop", true, false) as Node3D
	_spigot_jar = find_child("SpigotJar", true, false) as Node3D
	if _spigot_jar != null:
		_spigot_jar_base = _spigot_jar.position
	_spigot = find_child("Spigot", true, false) as MeshInstance3D
	for n in range(1, MAX_SPIGOT_LEVEL + 1):
		var group_name: String = "SpigotLevel" + str(n)   # built first: contract_check reads a literal find_child name; Bob's props/spigot_levels.tscn groups
		_spigot_levels.append(find_child(group_name, true, false) as Node3D)   # contract: optional (scene may lack them)
	update_spigot_level()
	for child in get_children():
		if child is Node3D and not RAISE_EXEMPT.has(String(child.name)):
			_lifted.append(child as Node3D)
	_apply_raise()   # before LidMotion reads the lid's closed pose
	for g in GEAR_TEETH.size():
		var gear_name: String = "Gear" + str(g + 1)   # built first: contract_check reads a literal find_child name, and Bob's Lid/Gears holds Gear1..Gear6
		var gear: Node3D = find_child(gear_name, true, false) as Node3D
		if gear != null:
			_gears.append(gear)
	if _spigot_jar != null:
		_spigot_jar.visible = false
	if _lid != null:
		_lid_motion = LidMotion.new(_lid, _lid_spot, config, true, false, true)   # same path as the hive lid: lifts, tips and leans to the spot; the spin resumes when it closes
		if _lid_spot != null:
			_lid_motion.apply(1.0)   # starts EMPTY: the lid sits on the ground beside the bucket
	else:
		CellFlight.warn_once("CentrifugeLid", "centrifuge.gd: no Lid node (see game/specs/0.1-harvest.md, centrifuge.tscn).")
	var melting: Material = CellFlight.material("comb_melting")
	if melting != null:
		_melt_material = (melting as StandardMaterial3D).duplicate() as StandardMaterial3D


## True once the lid's visual is fully on (0.3.2 item 11): no turn counts and no spin starts before.
func lid_is_on() -> bool:
	return not lid_open and _lid_on_left <= 0.0


## Seconds until the lid is fully off: the barrel's ease-out still to run, then the rest of the lift (0 when already open).
func seconds_until_lid_open() -> float:
	if not lid_open or _lid_motion == null:
		return 0.0
	return _stop_left + LidMotion.total_seconds(config) * (1.0 - _lid_motion.progress)


## 0.3.4 item 5: the crank_loop sound runs while the barrel spins (starts above 0.01, stops at 0); its file is the Gearing level's
## (read at the start), its volume follows spin_speed and fades over the barrel's ease-out.
func _update_crank_sound() -> void:
	if not _crank_sounding and spin_speed <= 0.01:
		return
	var sfx: SfxPlayer = SfxPlayer.instance
	if sfx == null:
		_crank_sounding = false
		return
	if spin_speed <= 0.0:
		_crank_sounding = false
		sfx.crank_stop()
		return
	var fade: float = _stop_left / maxf(_stop_total, 0.001) if _stop_left > 0.0 else 1.0
	sfx.crank_update(-1 if _crank_sounding else gearing_level(), spin_speed / maxf(config.spin_max, 0.001), fade)
	_crank_sounding = true


func _exit_tree() -> void:
	if _crank_sounding and SfxPlayer.instance != null:
		SfxPlayer.instance.crank_stop()
	_crank_sounding = false


func _move_lid_visual(open: bool, delay: float) -> void:
	if _lid_motion != null:
		_lid_motion.play(open, delay)   # lifts clear of the bucket first, then falls (closing: the same path backwards)


## Lifts (or lowers) the parts by the change in config.centrifuge_raise (world units; this node's scale is divided out).
func _apply_raise() -> void:
	var sy: float = global_transform.basis.get_scale().y if is_inside_tree() else scale.y
	var want: float = config.centrifuge_raise / maxf(sy, 0.0001)
	if is_equal_approx(want, _raise_local):
		return
	var d: float = want - _raise_local
	_raise_local = want
	for n in _lifted:
		n.position.y += d
	if _lid_spot != null:   # the leaned lid stays on the ground; it leans from further out so the raised bucket does not cut into it
		_lid_spot.position.x -= d * LEAN_OUT_PER_RAISE
	if _lid_motion != null:
		_lid_motion.shift_closed(d)


func _process(delta: float) -> void:
	_apply_raise()
	# A release over a button never reaches _unhandled_input: stop holding when the mouse is up.
	if holding and _hold_source == "mouse" and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		set_holding(false)
	advance(delta)
	var easing: bool = _stop_left > 0.0
	if _stop_left > 0.0:
		_stop_left = maxf(_stop_left - delta, 0.0)
		var rest: float = _stop_left / maxf(_stop_total, 0.001)   # 1 at the start, 0 at the end
		spin_speed = _stop_w0 * pow(rest, _stop_k)
		if _spinner != null:   # on the ease curve: angle left = distance * rest^(k+1) (no end snap)
			_spinner.rotation.y = _stop_target - (_stop_target - _stop_start) * pow(rest, _stop_k + 1.0)
		if _stop_left <= 0.0:
			spin_speed = 0.0
			if _spinner != null:
				_spinner.rotation.y = _stop_target
			_stop_target = 0.0
	_update_crank_sound()
	if spin_speed > 0.0:
		if _spinner != null and not easing:
			_spinner.rotate_y(spin_speed * delta)
		if _crank != null and not lid_open:
			_crank.rotate_y(spin_speed * delta)   # 0.2 item 11: the lid stays still; only the Crank turns about its own pivot
	_update_gears(delta)
	update_spigot_level()
	_update_heap()
	_update_honey_level()
	_update_spigot_jar(delta)
	_update_spin_stream()


## 0.3.5 item 4: while spin_speed > 0.01 and the centrifuge is in view, honey droplets leave the comb for the glass (Juice stream,
## rate = spin_stream_rate_max * spin_speed / spin_max) and the barrel wobbles by spin_bucket_wobble degrees at top speed.
## Visual only: nothing here writes spin_speed.
func _update_spin_stream() -> void:
	var juice: Juice = Juice.instance
	var ratio: float = clampf(spin_speed / maxf(config.spin_max, 0.001), 0.0, 1.0)
	var spinning: bool = spin_speed > 0.01 and juice != null and not juice.reduce_motion and _in_view()
	if spinning != _stream_on and juice != null:
		_stream_on = spinning
		juice.stream("honey_stream", spinning, _spinner if _spinner != null else self)
	if spinning:
		juice.stream_rate("honey_stream", config.spin_stream_rate_max * ratio, config.spin_stream_lifetime)
		var e: CPUParticles3D = juice.stream_emitter("honey_stream")
		if e != null and _heap_root != null:
			e.global_position = _heap_root.global_position
	if _spinner != null:
		var wobble: float = deg_to_rad(config.spin_bucket_wobble) * ratio if spinning else 0.0
		if wobble > 0.0 or _wobbled:
			_clock_wobble += get_process_delta_time()
			_spinner.rotation.x = sin(_clock_wobble * 23.0) * wobble
			_spinner.rotation.z = cos(_clock_wobble * 19.0) * wobble
			_wobbled = wobble > 0.0


func _in_view() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return true
	var point: Vector3 = global_position
	return not camera.is_position_behind(point) and get_viewport().get_visible_rect().has_point(camera.unproject_position(point))


## 0.2 item 4 look: Gear1..Gear(N + 1) show at Gearing N. Each gear turns about its own Y with the crank (spin_speed); neighbours mesh,
## so they turn opposite ways and speed ~ 1 / teeth (tooth counts 16, 17, 11, 10, 8, 6; Gear1's the crank's).
func _update_gears(delta: float) -> void:
	if _gears.is_empty():
		return
	var shown: int = gears_shown()
	var speed: float = spin_speed
	for i in _gears.size():
		var gear: Node3D = _gears[i]
		gear.visible = i < shown
		if i > 0:
			speed = -speed * float(GEAR_TEETH[i - 1]) / float(GEAR_TEETH[i])
		if gear.visible and spin_speed > 0.0:
			gear.rotate_y(speed * delta)


func _update_heap() -> void:
	if _heap_root == null:
		return
	var shown: int = _landed   # every landed cell is drawn, up to the bucket's capacity (cells never exceeds it)
	var melt: float = melt_fraction()
	if shown == _last_shown and is_equal_approx(melt, _last_melt):
		return
	_last_shown = shown
	_last_melt = melt
	while _heap.size() < shown:
		var cell: Node3D = CellFlight.make_cell(CellFlight.material("cell_capped"))
		if cell == null:
			break
		var i: int = _heap.size()
		var layer: int = i / HEAP_PER_LAYER
		var k: int = i % HEAP_PER_LAYER
		var radius: float = sqrt((float(k) + 0.5) / float(HEAP_PER_LAYER)) * _heap_radius   # even spread over the disc
		var angle: float = float(k) * GOLDEN_ANGLE + float(layer) * 1.3
		cell.position = Vector3(cos(angle) * radius, HEAP_LAYER * (float(layer) + 0.5), sin(angle) * radius)
		_heap_root.add_child(cell)
		_heap.append(cell)
	var melting: bool = melt > 0.0 and _melt_material != null
	if melting:
		_melt_material.albedo_color.a = 1.0 - melt
	var cell_scale: float = maxf(pow(1.0 - melt, 1.0 / 3.0), 0.001)   # volume (scale^3) falls 1 - melt, in step with the honey's rise
	for i in _heap.size():
		var cell: Node3D = _heap[i]
		cell.visible = i < shown and melt < 1.0
		cell.scale = Vector3.ONE * cell_scale
		if melting != _heap_melting:
			var mesh: MeshInstance3D = cell.find_child("Mesh", true, false) as MeshInstance3D  # contract: optional (inside a prop scene instanced at run time, or numbered)
			if mesh != null:
				mesh.material_override = _melt_material if melting else CellFlight.material("cell_capped")
	_heap_melting = melting


func _update_honey_level() -> void:
	if _honey_level == null or _honey_bottom == null or _honey_top == null:
		return
	var level: float = honey_level_fraction()
	_honey_level.visible = level > 0.001
	if not _honey_level.visible:
		return
	var height: float = maxf(level * (_honey_top.position.y - _honey_bottom.position.y), 0.001)
	_honey_level.scale.y = height
	_honey_level.position.y = _honey_bottom.position.y + height * 0.5


## How full the round's jars look (0 to 1, all alike), or -1 when none is there (the round's empties are still flying in): they fill over one
## round time, then show full with their lids for jar_lid_seconds (pure function of the logic, so it is testable).
func spigot_jar_fraction() -> float:
	if _lid_hold > 0.0:
		return 1.0
	if state == State.BOTTLING and jars_bottled < _bottle_count and _bottle_timer >= config.jar_fly_seconds:
		return clampf(_fill_fraction(), 0.0, 0.999)
	return -1.0


## Fill progress of the current jar: 0 while it flies in (the first jar_fly_seconds of its cycle), 1 at the cycle's end.
func _fill_fraction() -> float:
	var fly: float = maxf(config.jar_fly_seconds, 0.0)
	return clampf((_bottle_timer - fly) / maxf(bottling_seconds() - fly, 0.001), 0.0, 1.0)


func _update_spigot_jar(delta: float) -> void:
	_lid_hold = maxf(_lid_hold - delta, 0.0)
	if _spigot_jar == null:
		return
	_spigot_jar.position = _spigot_jar_base + Vector3.DOWN * config.spigot_jar_drop   # row 13c: live in Dev
	var fraction: float = spigot_jar_fraction()
	_spigot_jar.visible = fraction >= 0.0 and not external_jars
	if fraction >= 0.0:
		JarFill.set_fraction(_spigot_jar, fraction)
	_update_pour_streams(fraction)


## True while the round's jars are filling at the outlets (not while they fly in, show their lids, or sit hidden): the honey streams are drawn then.
func pour_stream_visible() -> bool:
	# not _spigot_jar.visible: main.gd draws the jars itself and keeps that node hidden
	return state == State.BOTTLING and _spigot_jar != null and _lid_hold <= 0.0 \
			and spigot_jar_fraction() >= 0.0 and spigot_jar_fraction() < 1.0


## How many pour streams are drawn by the centrifuge itself right now (0 with external_jars: jar_flight.gd draws them).
func pour_stream_count() -> int:
	var n: int = 0
	for s in _pour_streams:
		if s.visible:
			n += 1
	return n


## Spec 0.3.6 item 6: one thin honey-coloured cylinder (placeholder) per filling jar, from its nozzle down to the jar's honey surface.
## Radius is config.pour_stream_radius at every level.
func _update_pour_streams(fraction: float) -> void:
	# with external_jars, jar_flight.gd draws the streams (one per visible jar); these belong to the hidden SpigotJar
	var count: int = _round_jars if (pour_stream_visible() and not external_jars) else 0
	while _pour_streams.size() < count:
		var stream := MeshInstance3D.new()
		stream.name = "PourStream"
		var cyl := CylinderMesh.new()
		cyl.height = 1.0
		cyl.radial_segments = 8
		cyl.rings = 1
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.75, 0.10)   # STYLE_GUIDE honey token
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.75, 0.10)
		mat.emission_energy_multiplier = 0.6
		cyl.material = mat
		stream.mesh = cyl
		stream.visible = false
		add_child(stream)
		_pour_streams.append(stream)
	for i in _pour_streams.size():
		_pour_streams[i].visible = i < count
	if count == 0:
		return
	var top_y: float = (_spigot.position.y if _spigot != null else 0.3) - 0.12
	var bottom: Node3D = _spigot_jar.find_child("JarHoneyBottom", true, false) as Node3D   # contract: optional (inside a prop scene instanced at run time)
	var top: Node3D = _spigot_jar.find_child("JarHoneyTop", true, false) as Node3D   # contract: optional (inside a prop scene instanced at run time)
	var surface: float = _spigot_jar.position.y
	if bottom != null and top != null:
		surface += (bottom.position.y + clampf(fraction, 0.0, 1.0) * (top.position.y - bottom.position.y)) * _spigot_jar.scale.y
	var length: float = maxf(top_y - surface, 0.01)
	var offsets: Array[float] = outlet_offsets(jars_at_once())
	for i in count:
		var stream: MeshInstance3D = _pour_streams[i]
		var cyl: CylinderMesh = stream.mesh as CylinderMesh
		cyl.top_radius = config.pour_stream_radius
		cyl.bottom_radius = config.pour_stream_radius
		stream.scale = Vector3(1.0, length, 1.0)
		stream.position = Vector3(_spigot_jar.position.x + offsets[i], surface + length * 0.5, _spigot_jar.position.z)
