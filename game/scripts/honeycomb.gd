# Implements GDD 2 (Stage 1 uncapping) and Engine Integration (PhysicsDirectSpaceState3D raycasts onto cell collision shapes;
# cell state as a byte array). Cells differ in height as well as colour (GDD 8). 0.1 Harvest (game/specs/0.1-harvest.md): shows ONE
# frame of the hive (hive.frame_cells), writes each scrape back through hive.scrape(), and after the untouched pop flies the cell to the
# target main.gd assigned. The cell models come from res://scenes/props/honey_cell.tscn; the four cell materials from game/materials/.
# `_apply_visual` and `_pop` are exactly as in revision 3 (designer: "DO NOT change the comb animations").
class_name Honeycomb
extends Node3D

signal all_cells_uncapped
signal slid_out
## Every cell has been scraped and has left the frame (after its pop): the frame is done.
signal frame_done
## A cell was scraped: its index, the jars it was worth (0 with no hive) and where it is in the world.
signal cell_scraped(cell: int, jar_value: float, world_position: Vector3)
## The drag is over the combs at this world point (main.gd moves the fork prop there) / the drag ended.
signal drag_point(world_position: Vector3)
signal drag_ended
## Test hook: a level >= 0 replaces the Economy's Heated Fork level.
var heated_level_override: int = -1
## Test hook: a value >= 0 replaces the Economy's Long Fork level (0.4 item 1).
var long_fork_override: int = -1

const CAPPED: int = 0
const UNCAPPED: int = 1
const EXTRACTED: int = 2

const CELL_HEIGHT: float = 0.3
const CELL_YAW: float = 0.0   # the cell's 30 degree turn is built into hex_cell_mesh.gd (corners on x, flats on z, so columns stack along z); nothing else turns it
const DEFAULT_CELL_PITCH: float = 1.85   # PLACEHOLDER: 1.95 overshot the inner rect and touched the bars (T14.4); within 15% of r9-a's proportion
const STATE_Y: Array[float] = [0.12, 0.0, -0.12]   # capped raised, uncapped flush, extracted recessed
const SWEEP_STEP_PX: float = 16.0                   # fast drags are sampled at this screen spacing
const RAY_LENGTH: float = 200.0
# 0.3.5 item 3: the pop's scale and length are config (`cell_pop_scale`, `cell_pop_seconds`); a cell leaves the frame
# `cell_pop_seconds` after its scrape, which is also the length of `_pop`.
var _sweep_particles: int = 0   # particles spawned since the last press (one drag or Long Fork sweep)

@export var config: GameConfig = GameConfig.live()
@export var cell_radius: float = 0.46
@export var cell_pitch: float = DEFAULT_CELL_PITCH   # frame-local units; 1.865 fills Bob's 9 x 4.82 frame edge to edge (item 14)
## Drags only uncap while true (hive.gd turns it on while a frame is risen).
@export var active: bool = true:
	set(value):
		if not value:
			if _held:
				_carried = true   # 0.3.5 row 6: the press outlives this frame; the fork keeps following it, scraping nothing until the next frame is up
			if _dragging:   # _held stays: a press held across a frame change keeps uncapping the next frame (release is read below even while inactive)
				_dragging = false
				pass   # no drag_ended: the fork stays for the zoom end to fly it into the icon; main hides it when more frames remain
		active = value

## One byte per cell: 0 Capped, 1 Uncapped, 2 Extracted.
var cells: PackedByteArray = PackedByteArray()
## The hive and frame this node shows (null when standalone).
var hive: Hive
var frame_index: int = -1

var _cell_meshes: Array[MeshInstance3D] = []
var _cell_roots: Array[Node3D] = []
var _materials: Array[StandardMaterial3D] = []
var _home: Vector3 = Vector3.ZERO
var _rise_dir: Vector3 = Vector3.UP
var _rise_t: float = 0.0
var _bar: Node3D
var _bar_home: Vector3 = Vector3.ZERO
var _slide: Tween
var _fork: UncapFork   # found lazily by name; its head footprint decides what uncaps (0.3.3 item 15)
var last_footprint: Rect2 = Rect2()   # the head footprint (honeycomb-local x/z) the last uncap_footprint() used; tests read it
var _dragging: bool = false  # the fork is shown (drag_point fired since the last drag_ended)
var _held: bool = false       # the press is still down: it keeps uncapping across frame changes
var _carried: bool = false    # 0.3.5 row 6: the press began on an earlier frame; it scrapes nothing until this frame's rise is done
var _last_pos: Vector2 = Vector2.ZERO
var _departures: Array = []        # {cell, t}: cells popping, about to fly
var _flights: Dictionary = {}      # cell -> {to, to_scale, land}
var _done_emitted: bool = false


func _init() -> void:
	_alloc()


func _alloc() -> void:
	cells.resize(config.grid_cols * config.frame_rows())
	cells.fill(CAPPED)


# --- the rise: a frame stands upright and slides up out of the hive body, and back down (config.frame_rise) ---

## Sets where this frame's slot is (hive-local transform) and the wooden frame bar that moves with it. Called by hive.gd.
func place(slot_transform: Transform3D, bar_node: Node3D) -> void:
	_kill_slide()
	_bar = bar_node
	if _bar != null:
		_bar_home = _bar.position  # the bar keeps its own scene home (FrameBarDeep sits lower than its Slot, down in the ground)
		_bar.position = _bar_home
		slot_transform.origin = _bar_home  # the cells go with their bar, not the slot, or a deep frame's cells stick out above it
	transform = slot_transform
	_home = slot_transform.origin
	_rise_dir = (-slot_transform.basis.z).normalized()
	_rise_t = 0.0


## Rises by frame_rise over slide_seconds. Drags may uncap as soon as it starts: the colliders move with the node.
func slide_in() -> void:
	_kill_slide()
	_set_rise(0.0)
	if not is_inside_tree():
		_set_rise(1.0)
		return
	_slide = create_tween()
	_slide.tween_method(_set_rise, 0.0, 1.0, config.slide_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Sinks the same way, then emits slid_out.
func slide_out() -> void:
	_kill_slide()
	if not is_inside_tree():
		_set_rise(0.0)
		slid_out.emit()
		return
	_slide = create_tween()
	_slide.tween_method(_set_rise, _rise_t, 0.0, config.slide_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_slide.tween_callback(func() -> void: slid_out.emit())


func _set_rise(t: float) -> void:
	_rise_t = t
	var offset: Vector3 = _rise_dir * config.current_frame_rise() * t
	position = _home + offset
	if _bar != null and is_instance_valid(_bar):
		_bar.position = _bar_home + offset


func _kill_slide() -> void:
	if _slide != null and _slide.is_valid():
		_slide.kill()
	_slide = null


func _ready() -> void:
	_home = position
	_alloc()
	_build_materials()
	_build_cells()


func cell_count() -> int:
	return cells.size()


func get_state(cell: int) -> int:
	return cells[cell]


## Standalone use (no hive): every cell Capped again.
func reset() -> void:
	_dragging = false
	_departures.clear()
	_flights.clear()
	_done_emitted = false
	cells.fill(CAPPED)
	_refresh_all()


## Shows one frame of the hive. Cells still popping from the previous frame leave first.
func load_frame(hive_node: Hive, index: int) -> void:
	_flush_departures()
	# 0.3.3 item 13 (designer 12/3): a press held across frames keeps the fork out; only the release or the zoom's end returns it
	hive = hive_node
	frame_index = index
	_done_emitted = false
	var states: PackedByteArray = hive.frame_cells(index)
	if states.size() != cells.size() and is_inside_tree():
		cells.resize(states.size())   # 0.4 item 6: Deep Frame changed the row count; rebuild the cell nodes
		_build_cells()
	if states.size() == cells.size():
		cells = states
	_refresh_all()


## Uncaps one cell (Capped to Uncapped), pops it, moves its jar value out of the hive. It leaves the frame after the pop.
## Returns true if it changed.
func uncap_at(cell: int) -> bool:
	if cell < 0 or cell >= cells.size() or cells[cell] != CAPPED:
		return false
	cells[cell] = UNCAPPED
	_apply_visual(cell)
	_pop(cell)
	_set_collider(cell, false)   # a scraped slot's collider is off from now on
	var jar_value: float = 0.0
	if hive != null:
		jar_value = hive.scrape(frame_index, cell) * post_auto_yield_multiplier()
	cell_scraped.emit(cell, jar_value, _cell_world_position(cell))
	_departures.append({"cell": cell, "t": config.cell_pop_seconds})
	if all_uncapped():
		all_cells_uncapped.emit()
	return true


## True when no cell is still Capped.
func all_uncapped() -> bool:
	for i in cells.size():
		if cells[i] == CAPPED:
			return false
	return true


func extract_all() -> void:
	cells.fill(EXTRACTED)
	_refresh_all()


## Where a scraped cell flies after its pop. Call from the cell_scraped handler. on_land draws the landing (visual only).
func assign_flight(cell: int, to: Vector3, to_scale: float, on_land: Callable) -> void:
	_flights[cell] = {"to": to, "to_scale": to_scale, "land": on_land}


## Per-frame logic, separate from _process so it can be tested headless: popping cells leave the frame.
func advance(delta: float) -> void:
	var i: int = _departures.size() - 1
	while i >= 0:
		var entry: Dictionary = _departures[i]
		entry["t"] = float(entry["t"]) - delta
		if float(entry["t"]) <= 0.0:
			_departures.remove_at(i)
			_depart(int(entry["cell"]))
		i -= 1
	_check_frame_done()


func _process(delta: float) -> void:
	if not _departures.is_empty():
		advance(delta)


func _flush_departures() -> void:
	while not _departures.is_empty():
		var entry: Dictionary = _departures.pop_front()
		_depart(int(entry["cell"]))


## The cell leaves its slot: the slot is empty (no mesh) from now on, and a copy flies on to its target.
func _depart(cell: int) -> void:
	if cell < 0 or cell >= cells.size():
		return
	var from: Vector3 = _cell_world_position(cell)
	var from_scale: float = (global_transform.basis.get_scale().x if is_inside_tree() else 1.0) * config.frame_scale
	cells[cell] = EXTRACTED
	_apply_visual(cell)
	if cell < _cell_meshes.size():
		_cell_meshes[cell].visible = false
		_cell_meshes[cell].scale = Vector3.ONE
	var flight: Dictionary = _flights.get(cell, {})
	_flights.erase(cell)
	if not flight.is_empty():
		CellFlight.launch(self, from, flight["to"], config.cell_fly_seconds, config.cell_fly_arc, 0.0,
				from_scale, float(flight["to_scale"]), flight["land"])
	_check_frame_done()


func _check_frame_done() -> void:
	if _done_emitted or not _departures.is_empty():
		return
	for i in cells.size():
		if cells[i] != EXTRACTED:
			return
	_done_emitted = true
	frame_done.emit()


func _set_collider(cell: int, enabled: bool) -> void:
	if cell < 0 or cell >= _cell_roots.size():
		return
	var shape: CollisionShape3D = _cell_roots[cell].find_child("Shape", true, false) as CollisionShape3D  # contract: optional (inside a prop scene instanced at run time, or numbered)
	if shape != null:
		shape.set_deferred("disabled", not enabled)


func _cell_world_position(cell: int) -> Vector3:
	if cell >= 0 and cell < _cell_roots.size() and _cell_roots[cell].is_inside_tree():
		return _cell_roots[cell].global_position
	return position + _cell_position(cell)


# --- visuals ---

func _build_materials() -> void:
	_materials.clear()
	for file_name in ["cell_capped", "cell_uncapped", "cell_extracted"]:
		var loaded: StandardMaterial3D = CellFlight.material(file_name) as StandardMaterial3D
		if loaded == null:
			_materials.clear()   # without the shared palette the cells stay unpainted (one warning logged)
			return
		_materials.append(loaded)


func _cell_position(index: int) -> Vector3:
	return cell_position(index, config.grid_cols, config.frame_rows(), cell_pitch)


## A cell's frame-local position (shared with hive_comb_view.gd so the resting frames match the risen one).
static func cell_position(index: int, cols: int, rows: int, cell_pitch: float) -> Vector3:
	# 0.1.4 item 14 (round 9 variant a): columns run across the frame, each with `rows` cells; odd columns sit half a cell higher
	# (hex tiling). cell_pitch is the spacing within a column; columns are 0.866 of it apart. Index = col * rows + row.
	var col: int = index / rows
	var row: int = index % rows
	var x: float = (float(col) - float(cols - 1) * 0.5) * cell_pitch * 0.866
	var z: float = (float(row) - float(rows - 1) * 0.5 + 0.5 * float(col % 2) - 0.25) * cell_pitch
	return Vector3(x, 0.0, z)


func _build_cells() -> void:
	for child in get_children():
		if child.name.begins_with("Cell_"):
			child.queue_free()
	_cell_meshes.clear()
	_cell_roots.clear()
	if not ResourceLoader.exists(CellFlight.CELL_SCENE_PATH):
		CellFlight.warn_once(CellFlight.CELL_SCENE_PATH, "%s not found (Bob builds it): the frame has no cells." % CellFlight.CELL_SCENE_PATH)
		return
	var packed: PackedScene = load(CellFlight.CELL_SCENE_PATH) as PackedScene
	for i in cells.size():
		var root: Node3D = packed.instantiate() as Node3D
		root.name = "Cell_%d" % i
		root.position = _cell_position(i)
		var body: Node = root.find_child("Body", true, false)  # contract: optional (inside a prop scene instanced at run time, or numbered)
		if body != null:
			body.set_meta("cell_index", i)
		add_child(root)
		_cell_roots.append(root)
		_cell_meshes.append(root.find_child("Mesh", true, false) as MeshInstance3D)  # contract: optional (inside a prop scene instanced at run time, or numbered)
		_apply_visual(i)
	_refresh_all()


## Applies every cell's state to its mesh; an empty slot (Extracted) shows no mesh.
func _refresh_all() -> void:
	for i in _cell_meshes.size():
		_apply_visual(i)
		_cell_meshes[i].scale = Vector3.ONE * config.frame_scale
		var body: Node3D = _cell_roots[i].find_child("Body", true, false) as Node3D  # contract: optional (inside a prop scene instanced at run time, or numbered)
		if body != null:
			body.scale = Vector3.ONE * config.frame_scale   # collider covers the drawn hex (uniform scale; the shared shape is untouched)
		_cell_meshes[i].visible = cells[i] != EXTRACTED
		_set_collider(i, cells[i] == CAPPED)


func _apply_visual(index: int) -> void:
	if index >= _cell_meshes.size() or _materials.is_empty():
		return
	var state: int = cells[index]
	var visual: MeshInstance3D = _cell_meshes[index]
	visual.material_override = _materials[state]
	visual.position.y = STATE_Y[state]


func _pop(index: int) -> void:
	if index >= _cell_meshes.size() or not is_inside_tree():
		return
	var visual: MeshInstance3D = _cell_meshes[index]
	var rest: Vector3 = Vector3.ONE * config.frame_scale
	visual.scale = Vector3(config.cell_pop_scale, 1.0, config.cell_pop_scale) * config.frame_scale
	var tween: Tween = create_tween()
	tween.tween_property(visual, "scale", rest, config.cell_pop_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_burst_particles(index)


## 0.3.5 item 3: wax flakes (prism) and honey droplets (sphere) burst from the cell through the Juice player; they are not
## children of the grid. One sweep spawns at most `uncap_burst_cap_per_sweep` particles.
func _burst_particles(index: int) -> void:
	var room: int = config.uncap_burst_cap_per_sweep - _sweep_particles
	var flakes: int = clampi(config.uncap_flake_count, 0, maxi(room, 0))
	var droplets: int = clampi(config.uncap_droplet_count, 0, maxi(room - flakes, 0))
	var life: float = config.uncap_particle_lifetime
	var speed: float = config.uncap_particle_spread / maxf(life, 0.01)   # scatter distance over the fall time
	var at: Vector3 = _cell_world_position(index)
	var juice: Juice = Juice.instance   # the pattern dev_panel and settings_ui use; no static call (Godot 4.2.1 start crash, 12/4)
	if juice != null and flakes > 0:
		juice.burst_with("uncap", at, {"mesh": "prism", "count": flakes, "lifetime": life, "speed": speed})
	if juice != null and droplets > 0:
		juice.burst_with("honey_drops", at, {"mesh": "sphere", "count": droplets, "lifetime": life, "speed": speed})
	_sweep_particles += flakes + droplets


# --- drag input ---

# 0.3.2 item 5: input stops counting while the app is paused
var _app_paused: bool = false


# 0.3.2 item 5: input stops counting while the app is paused
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_app_paused = true
		_dragging = false
		_held = false
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_app_paused = false


func _unhandled_input(event: InputEvent) -> void:
	if _app_paused:   # 0.3.2 item 5: input stops counting while the app is paused
		return
	if not active and _held:
		if (event is InputEventMouseButton and not event.pressed) or (event is InputEventScreenTouch and not event.pressed):
			_held = false   # the release of a press that outlived its frame: the fork returns now (0.3.3 item 13)
			_carried = false
			drag_ended.emit()
		elif event is InputEventScreenDrag or (event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0):
			_follow_plane(event.position)   # 0.3.5 row 6: the fork keeps following the finger while a frame sinks, scraping nothing
		return
	if not active or not is_visible_in_tree():
		return
	if _panel_open():   # 0.3.3 item 15: an open sheet or panel blocks the fork (the footprint uncaps beyond the ray's hit)
		if _held and ((event is InputEventMouseButton and not event.pressed) or (event is InputEventScreenTouch and not event.pressed)):
			_held = false
			_dragging = false
			drag_ended.emit()
		return
	if (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)) and event.pressed:
		_carried = false   # a fresh press is a normal one
	if event is InputEventScreenTouch:
		_dragging = event.pressed
		_held = event.pressed
		if _dragging:
			_sweep_particles = 0
			_last_pos = event.position
			_probe(event.position)
		else:
			drag_ended.emit()
	elif event is InputEventScreenDrag:
		if _held:
			_sweep(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
			_held = event.pressed
			if _dragging:
				_sweep_particles = 0
				_last_pos = event.position
				_probe(event.position)
			else:
				drag_ended.emit()
	elif event is InputEventMouseMotion:
		if _held and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_sweep(event.position)


## main.gd any_panel_open() (Shop or Tools sheet, Journal, Settings); false with no main above (unit scenes).
func _panel_open() -> bool:
	var n: Node = get_parent()
	while n != null and not n.has_method("any_panel_open"):
		n = n.get_parent()
	return n != null and bool(n.call("any_panel_open"))


func _sweep(to: Vector2) -> void:
	var distance: float = _last_pos.distance_to(to)
	var steps: int = maxi(1, ceili(distance / SWEEP_STEP_PX))
	for s in range(1, steps + 1):
		_probe(_last_pos.lerp(to, float(s) / float(steps)))
	_last_pos = to


## Raycasts from the screen point through the camera onto the cell collision shapes.
func _probe(screen_pos: Vector2) -> void:
	if _scrape_blocked():
		_follow_plane(screen_pos)
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var from: Vector3 = camera.project_ray_origin(screen_pos)
	var to: Vector3 = from + camera.project_ray_normal(screen_pos) * RAY_LENGTH
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
	if hit.is_empty() or not (hit["collider"] as Object).has_meta("cell_index"):
		_follow_over_emptied(from, to)
		return
	var collider: Object = hit["collider"]
	if collider != null and collider.has_meta("cell_index"):
		_dragging = true
		drag_point.emit(hit["position"])   # the fork prop moves here first, so its head is where it will be drawn
		if not uncap_footprint():
			uncap_reach(int(collider.get_meta("cell_index")))   # no fork head in the scene (tests, no props): the old reach


## 0.3.5 row 6: a press carried over from the last frame scrapes nothing until this frame's rise is done (_rise_t = 1).
func _scrape_blocked() -> bool:
	if _carried and _rise_t >= 1.0:
		_carried = false
	return _carried


## The fork follows the finger over the frame's plane (no proximity test, no scraping): used while a frame sinks or rises.
func _follow_plane(screen_pos: Vector2) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return
	var from: Vector3 = camera.project_ray_origin(screen_pos)
	var to: Vector3 = from + camera.project_ray_normal(screen_pos) * RAY_LENGTH
	var point: Variant = Plane(global_basis.y.normalized(), global_position).intersects_segment(from, to)
	if point != null:
		drag_point.emit(point as Vector3)


## Scraped cells have no collider, so the ray misses them: the fork prop still follows while the ray crosses the frame plane
## within one cell pitch of a cell (no cell is uncapped here).
func _follow_over_emptied(from: Vector3, to: Vector3) -> void:
	var plane := Plane(global_basis.y.normalized(), global_position)
	var point: Variant = plane.intersects_segment(from, to)
	if point == null:
		return
	var p: Vector3 = point
	for i in _cell_roots.size():
		if _cell_roots[i].global_position.distance_to(p) <= cell_pitch:
			_dragging = true
			drag_point.emit(p)
			uncap_footprint()   # capped cells under the head's width uncap even with the pointer over an emptied cell
			return


## 0.3.3 item 15: uncaps every capped cell whose centre lies under the fork head's footprint (the tines' width as drawn, grown
## by Heated Fork's reach factor, reach_radius() / uncap_radius, about the head's centre). Returns false when there is no fork head
## to measure (caller falls back to uncap_reach); otherwise true.
func uncap_footprint() -> bool:
	if _scrape_blocked():
		return true
	var ell: Vector4 = uncap_ellipse()
	if ell.z <= 0.0:
		return false
	if not _fork.has_arrived():
		return true   # 0.3.3 item 13: the fork is still flying out of the circle; nothing uncaps until it arrives
	var rows: int = maxi(config.frame_rows(), 1)
	var long_cols: Dictionary = {}   # 0.4 item 1: columns the footprint covers (only filled with the Long Fork)
	var has_long: bool = owns_long_fork()
	for i in cells.size():
		if cells[i] != CAPPED:
			continue
		var p: Vector3 = _cell_position(i)
		var ex: float = (p.x - ell.x) / ell.z
		var ez: float = (p.z - ell.y) / ell.w
		if ex * ex + ez * ez <= 1.0:
			if has_long:
				long_cols[i / rows] = true
			uncap_at(i)
	if has_long and not long_cols.is_empty():
		for j in cells.size():   # Long Fork: every Capped cell in a covered grid column uncaps too (index = col * rows + row)
			if cells[j] == CAPPED and long_cols.has(j / rows):
				uncap_at(j)
	return true


## 0.4 item 1: the Long Fork is owned (Economy level "long_fork" >= 1); long_fork_override >= 0 replaces it in tests.
func owns_long_fork() -> bool:
	return (UpgradeLevel.of("long_fork") if long_fork_override < 0 else long_fork_override) >= 1


## The ellipse (honeycomb-local) a cell's centre must lie in to uncap: Vector4(centre x, centre z, semi-axis a along x, semi-axis b along z).
## Centre = the tines' footprint centre; a, b = the footprint's half-extents x sqrt(2) (the smallest ellipse through its box corners) grown by
## Heated Fork's reach factor, plus uncap_cell_margin cell radii. A cell is inside when (dx/a)^2 + (dz/b)^2 <= 1. a = 0 with no fork head.
## UncapFork's ReachRing draws this same ellipse (designer, 2026-12-06 row 15c: an ellipse, the circle did not cover the tines).
func uncap_ellipse() -> Vector4:
	if _fork == null or not is_instance_valid(_fork):
		_fork = get_tree().root.find_child("UncapFork", true, false) as UncapFork
	if _fork == null:
		return Vector4.ZERO
	var rect: Rect2 = _fork.head_footprint(global_transform.affine_inverse())
	if rect.size == Vector2.ZERO:
		return Vector4.ZERO
	last_footprint = rect
	var grow: float = reach_radius() / maxf(config.uncap_radius, 0.001)
	var m: float = config.uncap_cell_margin * cell_radius   # 0 = a cell's centre under the tines; 1 = its edge touching
	var c: Vector2 = rect.get_center()
	var k: float = 1.4142135623731 * grow
	return Vector4(c.x, c.y, maxf(rect.size.x * 0.5 * k + m, 0.0001), maxf(rect.size.y * 0.5 * k + m, 0.0001))


## The y of the cells' plane in honeycomb-local space (where the ReachRing lies).
func cell_plane_y() -> float:
	return _cell_position(0).y if not cells.is_empty() else 0.0


## 0.2 item 3: fork reach in cell pitches: uncap_radius x (1 + heated_fork_radius_bonus_per_level x Heated Fork level).
func reach_radius() -> float:
	var level: int = UpgradeLevel.of("heated_fork") if heated_level_override < 0 else heated_level_override
	return reach_for_level(config, level)


## The reach (cell pitches) at a Heated Fork level; UncapFork's ReachRing uses it too (0.3.3 item 19), so the ring is the real reach.
static func reach_for_level(cfg: GameConfig, level: int) -> float:
	var lv: int = clampi(level, 0, cfg.heated_fork_max_level)
	return cfg.uncap_radius * (1.0 + cfg.heated_fork_radius_bonus_per_level * float(lv))


## Uncaps the hit cell and every capped cell whose centre is within reach_radius() of it. Returns the number uncapped.
func uncap_reach(hit_cell: int) -> int:
	var count: int = 0
	if hit_cell < 0 or hit_cell >= cells.size():
		return 0
	var radius: float = reach_radius()
	var origin: Vector3 = _cell_position(hit_cell)
	for i in cells.size():
		if cells[i] != CAPPED:
			continue
		var p: Vector3 = _cell_position(i)
		if i == hit_cell or Vector2(p.x - origin.x, p.z - origin.z).length() <= radius * cell_pitch + 0.001:
			if uncap_at(i):
				count += 1
	return count


## After automation (auto-scraper owned, Dev toggle in 0.2): 1 + heated_fork_post_auto_yield_bonus_per_level x level, else 1.
func post_auto_yield_multiplier() -> float:
	var economy: Node = get_node_or_null("/root/Economy")   # by path so the script also compiles in --script test runs
	if not (config.dev_own_auto_scraper or (economy != null and economy.owns_auto_scraper())):
		return 1.0
	var level: int = clampi(UpgradeLevel.of("heated_fork") if heated_level_override < 0 else heated_level_override, 0, config.heated_fork_max_level)
	return 1.0 + config.heated_fork_post_auto_yield_bonus_per_level * float(level)
