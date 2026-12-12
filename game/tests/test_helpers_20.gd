extends "res://tests/test_loadloop.gd"

# Quinn: shared steps of the 0.3.6 item 2 test (the Heated Fork icon's ellipse sits on the tines), written from
# game/specs/0.3.6-after-final-polish.md item 2 before the code. Nodes from the spec: ReachRing (under UncapFork), Head and its Tine* meshes
# (the footprint is the tines only). The icon camera is the one model_snap.gd stages: the farm camera's basis and projection from
# res://scenes/main.tscn, a default Camera3D otherwise, 20 units back, a square viewport of the recipe's px, fitted to the visible shapes with a 1.15 margin.

const IC_TOL_PX: float = 2.0   # spec item 2: "within 2 px at the icon's size"
const IC_MARGIN: float = 1.15   # model_snap.gd's fit margin
const IC_BACK: float = 20.0     # model_snap.gd's camera distance


## The icon size in px: read from the `upgrades` recipe in _tools/snap_recipes.json (never a literal); 0 when it cannot be read.
func _ic_px() -> int:
	var path: String = ProjectSettings.globalize_path("res://").path_join("../_tools/snap_recipes.json").simplify_path()
	if not FileAccess.file_exists(path):
		return 0
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary):
		return 0
	for key in (data as Dictionary).keys():
		var r: Variant = (data as Dictionary)[key]
		if r is Dictionary and String((r as Dictionary).get("out_dir", "")).ends_with("icons/upgrades") and (r as Dictionary).has("px"):
			var shots: Array = (r as Dictionary).get("shots", [])
			for s in shots:
				if s is Dictionary and String((s as Dictionary).get("file", "")).begins_with("heated_fork"):
					return int((r as Dictionary)["px"])
	return 0


## The merged world AABB of every visible visual under `node` (model_snap.gd _bounds, in world space).
func _ic_bounds(node: Node) -> AABB:
	var box := AABB()
	var first: bool = true
	if node is VisualInstance3D:
		var vi: VisualInstance3D = node as VisualInstance3D
		var bb: AABB = vi.get_aabb()
		for k in 8:
			var p: Vector3 = vi.global_transform * bb.get_endpoint(k)
			box = AABB(p, Vector3.ZERO) if first else box.expand(p)
			first = false
	for ch in node.get_children():
		if ch is Node3D and (ch as Node3D).visible:
			var b: AABB = _ic_bounds(ch)
			if b.size != Vector3.ZERO or b.position != Vector3.ZERO:
				box = b if first else box.merge(b)
				first = false
	return box


## The screen-space centre (px) of the world corners of `mi`'s mesh box, as camera `cam` projects them: the middle of their bounding rect.
func _ic_screen_centre(cam: Camera3D, mi: MeshInstance3D) -> Vector2:
	var bb: AABB = mi.get_aabb()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for k in 8:
		var s: Vector2 = cam.unproject_position(mi.global_transform * bb.get_endpoint(k))
		lo = Vector2(minf(lo.x, s.x), minf(lo.y, s.y))
		hi = Vector2(maxf(hi.x, s.x), maxf(hi.y, s.y))
	return (lo + hi) * 0.5


## Stages the icon shot for the fork at Heated Fork `level` the way the `upgrades` recipe does (no Honeycomb, level override, show_reach, _apply(1.0)).
## Returns {} (and fails a check) when it cannot; else {vp, fork, cam, ring, tines, px}. The caller frees `vp` through _ic_drop.
func _ic_stage(level: int, label: String) -> Dictionary:
	var px: int = _ic_px()
	ck(px > 0, "%s: the icon size is readable from the upgrades recipe in _tools/snap_recipes.json" % label)
	if px <= 0:
		return {}
	var farm: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var farm_cam := farm.get_node("Camera3D") as Camera3D
	var cam_basis: Basis = farm_cam.transform.basis
	var cam_proj: int = farm_cam.projection
	farm.free()
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.projection = cam_proj
	cam.current = true
	vp.add_child(cam)
	var fork := (load("res://scenes/props/uncapping_fork.tscn") as PackedScene).instantiate()
	vp.add_child(fork)
	root.add_child(vp)
	await _frames(4)
	fork.set("visible", true)
	fork.set("heated_level_override", level)
	fork.set("show_reach", true)
	fork.call("_apply", 1.0)
	await _frames(2)
	var wbox: AABB = _ic_bounds(fork)
	var ctr: Vector3 = wbox.get_center()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for k in 8:
		var p: Vector3 = cam_basis.inverse() * (wbox.get_endpoint(k) - ctr)
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var mid: Vector3 = cam_basis * Vector3((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, 0.0)
	cam.size = maxf(0.5, IC_MARGIN * maxf(hi.y - lo.y, hi.x - lo.x))
	cam.transform = Transform3D(cam_basis, ctr + mid + cam_basis * Vector3(0, 0, IC_BACK))
	await _frames(5)
	var ring: MeshInstance3D = fork.find_child("ReachRing", true, false) as MeshInstance3D
	var tines: Array[MeshInstance3D] = []
	var head: Node = fork.find_child("Head", true, false)
	if head != null:
		for c in head.find_children("Tine*", "MeshInstance3D", true, false):
			tines.append(c as MeshInstance3D)
	return {"vp": vp, "fork": fork, "cam": cam, "ring": ring, "tines": tines, "px": px}


func _ic_drop(s: Dictionary) -> void:
	var vp: Node = s.get("vp") as Node
	if vp != null and is_instance_valid(vp):
		root.remove_child(vp)
		vp.free()


## The distance in px between the ReachRing's projected centre and the projected centre of the tines' footprint (all Tine* corners together).
func _ic_diag(s: Dictionary) -> String:
	var cam: Camera3D = s["cam"] as Camera3D
	var ring: MeshInstance3D = s["ring"] as MeshInstance3D
	var fork: Node = s["fork"] as Node
	var tm = fork.get("_tine_meshes")
	var hm = fork.get("_head_meshes")
	return "diag: tines_in_test=%d code_tine_meshes=%d code_head_meshes=%d ring_screen=%s ring_pos=%s ring_scale=%s cam_pos=%s cam_size=%.3f cam_proj=%d" % [
		(s["tines"] as Array).size(), (tm.size() if tm != null else -1), (hm.size() if hm != null else -1),
		str(cam.unproject_position(ring.global_position)), str(ring.global_position), str(ring.global_transform.basis.get_scale()),
		str(cam.global_position), cam.size, cam.projection]


func _ic_offset_px(s: Dictionary) -> float:
	var cam: Camera3D = s["cam"] as Camera3D
	var ring: MeshInstance3D = s["ring"] as MeshInstance3D
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for t in (s["tines"] as Array):
		var mi: MeshInstance3D = t as MeshInstance3D
		var bb: AABB = mi.get_aabb()
		for k in 8:
			var p: Vector2 = cam.unproject_position(mi.global_transform * bb.get_endpoint(k))
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	return cam.unproject_position(ring.global_position).distance_to((lo + hi) * 0.5)
