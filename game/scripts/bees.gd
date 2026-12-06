# Implements the Prototype 0 spec "Look: colorbox" and loop step 1: small yellow spheres orbiting between the hive
# and the flowers, one per bee in the swarm up to the visual cap (GDD Bee Rendering Plan: a capped crowd is drawn).
# 0.3.5: each bee is the picked props/bee.tscn model (baked body + two flapping wings: 3 MultiMeshes), facing its flight direction.
# Added beyond the contract table (visual only). No per-frame allocations beyond Transform3D values.
# Finds the hive via group "bee_home" and the flower patches via group "flower_patch".
class_name Bees
extends MultiMeshInstance3D

@export var bee_radius: float = 0.09
@export var bob_height: float = 0.6   # visual only
@export var bee_scale: float = 0.2    # 0.3.5 picked bee model (props/bee.tscn, ~1.1 long) scaled to about the old sphere's size; placeholder
@export var flap_hz: float = 4.0      # wing flaps per second, visual only; placeholder that errs slow
@export var flap_angle_deg: float = 25.0   # wing swing either side of rest, degrees; placeholder

const BEE_SCENE: String = "res://scenes/props/bee.tscn"
const BEE_CENTRE: Vector3 = Vector3(0.0, 0.5, 0.0)   # model-space point placed on the flight path

const BEE_MARGIN_PX: float = 24.0   # clear space kept around the rack on screen, in pixels (visual only)

var _home: Vector3 = Vector3.ZERO
var _targets: Array[Vector3] = []
var _phases: PackedFloat32Array = PackedFloat32Array()
var _time: float = 0.0
var _drawn: int = 0
var _avoid_camera: Camera3D       # set during the zoom: no bee is drawn over the avoided box on screen (0.1.2 clarification)
var _avoid_box: AABB = AABB()
var _body_mesh: ArrayMesh            # every non-wing part of bee.tscn baked into one mesh, one surface per material
var _wing_meshes: Array[ArrayMesh] = []   # left, right wing, each in its pivot's frame
var _wing_nodes: Array[MultiMeshInstance3D] = []
var _pivot_xf: Array[Transform3D] = []   # left, right wing pivot in bee space (centred)
var _prev: PackedVector3Array = PackedVector3Array()
var _yaws: PackedFloat32Array = PackedFloat32Array()
var _hidden: PackedByteArray = PackedByteArray()   # 1 = bee drawn at scale 0 last frame (gone into the covered hive)
var _flap_time: float = 0.0
var _wobble_time: float = 0.0   # bob and sway clock at the Flight 0 pace, so upgrades never make the bees jittery


func _ready() -> void:
	_build_bee_meshes()
	multimesh = _make_mm(_body_mesh)
	_wing_nodes.clear()
	for side in 2:
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "WingsL" if side == 0 else "WingsR"
		mmi.multimesh = _make_mm(_wing_meshes[side])
		add_child(mmi)
		_wing_nodes.append(mmi)
	for node in get_tree().get_nodes_in_group("bee_home"):
		_home = to_local((node as Node3D).global_position)
		break
	refresh_patches()
	_resize_flock()
	Economy.swarm_level_changed.connect(_on_swarm_level_changed)
	Economy.upgrade_changed.connect(_on_upgrade_changed)   # 0.3 item 3: a planted patch joins the foraging


func _on_swarm_level_changed(_l: int) -> void:
	_resize_flock()


func _on_upgrade_changed(id: String, _l: int) -> void:
	if id == "plant_patch" and is_inside_tree():
		refresh_patches.call_deferred()   # deferred: patch_slots.gd updates the group on the same signal


## Rebuilds the forage targets from group "flower_patch" (0.3 item 3: called when a patch is planted or hidden again).
func refresh_patches() -> void:
	_targets.clear()
	for node in get_tree().get_nodes_in_group("flower_patch"):
		_targets.append(to_local((node as Node3D).global_position))
	if _targets.is_empty():
		_targets.append(_home + Vector3(2.0, 0.0, 2.0))


## While the zoom is open: bees keep flying but their paths are pushed (in the camera's plane, so depth is kept) out of the screen
## rectangle the world box covers. `box` is the risen rack in world space.
func set_avoid(camera: Camera3D, box: AABB) -> void:
	_avoid_camera = camera
	_avoid_box = box


func clear_avoid() -> void:
	_avoid_camera = null


## True while bees steer around the rack.
func is_avoiding() -> bool:
	return _avoid_camera != null


## Number of bees currently drawn: the swarm size, capped.
func drawn_count() -> int:
	return _drawn


## Sets the MultiMesh instance count to min(bee_count, visual_bee_cap) and extends the phases.
## Existing bees keep flying; the instance count only changes on a swarm level change, not per frame.
func _resize_flock() -> void:
	var n: int = mini(Economy.bee_count(), Economy.config.visual_bee_cap)
	if n == _drawn:
		return
	var old: int = mini(_drawn, n)
	_drawn = n
	multimesh.instance_count = n
	for w in _wing_nodes:
		w.multimesh.instance_count = n
	_phases.resize(n)
	_prev.resize(n)
	_yaws.resize(n)
	_hidden.resize(n)
	# Golden-ratio spacing: existing bees keep their phase when the flock grows, so nothing jumps.
	for i in range(old, n):
		_phases[i] = fposmod(float(i) * 0.61803398875, 1.0) * TAU
		_prev[i] = _home
		_yaws[i] = 0.0


func _process(delta: float) -> void:
	# Dev mode can change visual_bee_cap or the bee counts live: resize when the target differs (rare, not per bee).
	if mini(Economy.bee_count(), Economy.config.visual_bee_cap) != _drawn:
		_resize_flock()
	var trip: float = Economy.config.bee_trip_speed
	_time += delta * trip * visual_speed_factor() * TAU
	_wobble_time += delta * trip * TAU
	_flap_time += delta * flap_hz * TAU
	var flap: float = deg_to_rad(flap_angle_deg) * sin(_flap_time)
	var flap_l: Transform3D = _pivot_xf[0] * Transform3D(Basis(Vector3.RIGHT, flap), Vector3.ZERO)
	var flap_r: Transform3D = _pivot_xf[1] * Transform3D(Basis(Vector3.RIGHT, -flap), Vector3.ZERO)
	var wl: MultiMesh = _wing_nodes[0].multimesh
	var wr: MultiMesh = _wing_nodes[1].multimesh
	var mm: MultiMesh = multimesh
	var avoiding: bool = _avoid_camera != null and _avoid_camera.is_inside_tree()
	var rect := Rect2()
	var px_world: float = 0.0
	var home_in_rect: bool = false
	if avoiding:
		rect = _avoid_rect()
		home_in_rect = home_is_covered(rect)
		px_world = _avoid_camera.size / maxf(get_viewport().get_visible_rect().size.y, 1.0)   # orthographic: world units per screen pixel
	for i in _drawn:
		var target: Vector3 = _targets[i % _targets.size()]
		var t: float = 0.5 + 0.5 * sin(_time + _phases[i])
		var pos: Vector3 = _home.lerp(target, t)
		pos.y += 0.5 + bob_height * sin(_wobble_time * 2.0 + _phases[i] * 3.0) * 0.5
		pos.x += 0.25 * cos(_wobble_time * 3.0 + _phases[i])
		var hidden: bool = false
		if avoiding:
			if home_in_rect:
				hidden = is_hidden_at(pos, rect)   # the home is behind the rack: the bee has gone in (or is coming out)
			else:
				pos = _steer_clear(pos, rect, px_world, target)
		var d: Vector3 = pos - _prev[i]
		if d.x * d.x + d.z * d.z > 1e-8:
			_yaws[i] = atan2(-d.z, d.x)   # the model faces +x: bees face their flight direction
		_prev[i] = pos
		_hidden[i] = 1 if hidden else 0
		var s: float = 0.0 if hidden else bee_scale
		var xf := Transform3D(Basis(Vector3.UP, _yaws[i]).scaled(Vector3(s, s, s)), pos)
		mm.set_instance_transform(i, xf)
		wl.set_instance_transform(i, xf * flap_l)
		wr.set_instance_transform(i, xf * flap_r)


## How much faster the bees look than at Flight 0: eases out from 1 to bee_visual_speed_cap at flight_max_level (12/5 pick).
## Visual only: the hive fill still uses Economy.flight_multiplier().
static func visual_speed_factor() -> float:
	var cfg: GameConfig = Economy.config
	var frac: float = clampf(float(Economy.flight_level) / float(maxi(cfg.flight_max_level, 1)), 0.0, 1.0)
	return 1.0 + (cfg.bee_visual_speed_cap - 1.0) * (1.0 - (1.0 - frac) * (1.0 - frac))


func _make_mm(mesh: Mesh) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	return mm


## Reads props/bee.tscn once: every part outside the wing pivots is baked into _body_mesh (one surface per material, so a few draw
## calls for the whole flock); each wing is baked in its pivot's frame so the flap is a rotation about the pivot per instance.
func _build_bee_meshes() -> void:
	var root: Node3D = (load(BEE_SCENE) as PackedScene).instantiate() as Node3D
	var pose: Node3D = root.find_child("Pose", false, false) as Node3D   # find_child: the nodes are in bee.tscn, not under Bees
	var centre := Transform3D(Basis.IDENTITY, -BEE_CENTRE)
	var groups: Dictionary = {}   # Material -> arrays dict {v, n, uv, i}
	var wings: Array = [{}, {}]
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi as MeshInstance3D
		var side: int = -1
		var xf: Transform3D = m.transform
		var p: Node = m.get_parent()
		while p != root:
			var pn: Node3D = p as Node3D
			if pn.name == "WingPivotL":
				side = 0
				break
			if pn.name == "WingPivotR":
				side = 1
				break
			xf = pn.transform * xf
			p = p.get_parent()
		var target: Dictionary = groups if side < 0 else wings[side]
		if side < 0:
			xf = centre * xf
		_bake_into(target, m.mesh, xf)
	_body_mesh = _to_array_mesh(groups)
	_wing_meshes.clear()
	_pivot_xf.clear()
	for side in 2:
		_wing_meshes.append(_to_array_mesh(wings[side]))
		var pivot: Node3D = root.find_child("WingPivotL" if side == 0 else "WingPivotR", true, false) as Node3D
		_pivot_xf.append(centre * pose.transform * pivot.transform)
	root.free()


func _bake_into(groups: Dictionary, mesh: Mesh, xf: Transform3D) -> void:
	var mat: Material = mesh.get("material") as Material
	if not groups.has(mat):
		groups[mat] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "i": PackedInt32Array()}
	var g: Dictionary = groups[mat]
	var arr: Array = (mesh as PrimitiveMesh).get_mesh_arrays()   # surface_get_arrays is empty until the mesh is first drawn
	if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
		return
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	# Packed arrays read out of a Dictionary are copies in Godot 4.2: append to locals, then store them back.
	var gv: PackedVector3Array = g["v"]
	var gn: PackedVector3Array = g["n"]
	var guv: PackedVector2Array = g["uv"]
	var gi: PackedInt32Array = g["i"]
	var base: int = gv.size()
	var nb: Basis = xf.basis.inverse().transposed()
	for k in verts.size():
		gv.append(xf * verts[k])
		gn.append((nb * norms[k]).normalized())
		guv.append(uvs[k])
	for k in idx:
		gi.append(base + k)
	g["v"] = gv
	g["n"] = gn
	g["uv"] = guv
	g["i"] = gi


func _to_array_mesh(groups: Dictionary) -> ArrayMesh:
	var am := ArrayMesh.new()
	for mat in groups:
		var g: Dictionary = groups[mat]
		if (g["v"] as PackedVector3Array).is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = g["v"]
		arrays[Mesh.ARRAY_NORMAL] = g["n"]
		arrays[Mesh.ARRAY_TEX_UV] = g["uv"]
		arrays[Mesh.ARRAY_INDEX] = g["i"]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		am.surface_set_material(am.get_surface_count() - 1, mat as Material)
	return am


## The avoided box's screen rectangle, grown by a bee's size and a margin.
func _avoid_rect() -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for k in 8:
		var corner: Vector3 = _avoid_box.get_endpoint(k)
		var p: Vector2 = _avoid_camera.unproject_position(corner)
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	return Rect2(lo, hi - lo).grow(BEE_MARGIN_PX)


## True when the home's screen point lies inside the avoided rectangle: bees then disappear inside it instead of being pushed to its edge.
func home_is_covered(rect: Rect2) -> bool:
	return rect.has_point(_avoid_camera.unproject_position(to_global(_home)))


## True when a bee at `pos` (local) is inside the avoided rectangle on screen; with the home covered, such a bee is drawn at scale 0.
func is_hidden_at(pos: Vector3, rect: Rect2) -> bool:
	return rect.has_point(_avoid_camera.unproject_position(to_global(pos)))


## Whether bee i was hidden on the last frame (the drawn scale; a headless MultiMesh does not return its transforms).
func is_bee_hidden(i: int) -> bool:
	return i < _hidden.size() and _hidden[i] == 1


## A bee whose screen point is inside the rectangle moves along the camera's plane to the nearest edge. When that edge is a side
## edge, it is the side its forage target is on (stable for the whole trip): the nearest side flipped as a bee crossed the rack's
## centre line, so bees coming in from the right jumped to the left of the rack (0.3.5 play-test, bees "cannot enter from the right").
func _steer_clear(pos: Vector3, rect: Rect2, px_world: float, target: Vector3 = Vector3.INF) -> Vector3:
	var world: Vector3 = to_global(pos)
	var p: Vector2 = _avoid_camera.unproject_position(world)
	if not rect.has_point(p):
		return pos
	var to_left: float = p.x - rect.position.x
	var to_right: float = rect.end.x - p.x
	var to_top: float = p.y - rect.position.y
	var to_bottom: float = rect.end.y - p.y
	var shift := Vector2.ZERO
	var nearest: float = minf(minf(to_left, to_right), minf(to_top, to_bottom))
	if nearest == to_left or nearest == to_right:
		var side_right: bool = to_right < to_left
		if target != Vector3.INF:
			var tx: float = _avoid_camera.unproject_position(to_global(target)).x - rect.get_center().x
			if absf(tx) > 1.0:
				side_right = tx > 0.0
		shift.x = to_right if side_right else -to_left
	elif nearest == to_top:
		shift.y = -to_top
	else:
		shift.y = to_bottom
	var basis: Basis = _avoid_camera.global_transform.basis
	var moved: Vector3 = world + (basis.x * shift.x - basis.y * shift.y) * px_world
	return to_local(moved)
