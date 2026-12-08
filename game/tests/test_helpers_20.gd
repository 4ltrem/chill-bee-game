extends "res://tests/test_patch_number.gd"

# Quinn: shared steps of the 0.3.6 item 2 test (the Heated Fork icon's ReachRing on the tines), written from
# game/specs/0.3.6-after-final-polish.md item 2 before the code. The icon camera is the recipe's (_tools/snap_recipes.json "upgrade_levels":
# px from the recipe, the farm Camera3D's basis and projection from scenes/main.tscn, 20 units back, 1.15 margin fit, aspect 1.0, as
# tests/model_snap.gd). Nodes: UncapFork (the scene root), Head/Tine* (the tines), ReachRing.


## The icon size in px from the upgrade_levels recipe (0 when the recipe is missing).
func _fi_px() -> int:
	var path: String = ProjectSettings.globalize_path("res://").path_join("../_tools/snap_recipes.json")
	if not FileAccess.file_exists(path):
		return 0
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and (data as Dictionary).has("upgrade_levels"):
		return int(((data as Dictionary)["upgrade_levels"] as Dictionary).get("px", 0))
	return 0


## Builds the fork alone (no Honeycomb) in its own SubViewport at the recipe's px, camera as model_snap.gd places it, with Heated Fork `level`
## shown with the reach ring. Returns {"vp", "cam", "fork"} (all freed by _cleanup), or {} when the recipe is missing.
func _fi_build(level: int) -> Dictionary:
	var px: int = _fi_px()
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
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.projection = cam_proj as Camera3D.ProjectionType
	cam.current = true
	vp.add_child(cam)
	var fork: Node3D = (load("res://scenes/props/uncapping_fork.tscn") as PackedScene).instantiate() as Node3D
	vp.add_child(fork)
	root.add_child(vp)
	_to_free.append(vp)
	await _frames(4)
	fork.set("visible", true)
	fork.set("heated_level_override", level)
	fork.set("show_reach", true)
	await _frames(2)
	# the recipe's fit: camera-space extents of everything drawn, 1.15 margin, 20 units back
	var wbox: AABB
	var first: bool = true
	for n in fork.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if not mi.is_visible_in_tree():
			continue
		for k in 8:
			var p: Vector3 = mi.global_transform * mi.get_aabb().get_endpoint(k)
			wbox = AABB(p, Vector3.ZERO) if first else wbox.expand(p)
			first = false
	var ctr: Vector3 = wbox.get_center()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for k in 8:
		var q: Vector3 = cam_basis.inverse() * (wbox.get_endpoint(k) - ctr)
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	var mid: Vector3 = cam_basis * Vector3((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, 0.0)
	cam.size = maxf(0.5, 1.15 * maxf(hi.y - lo.y, hi.x - lo.x))
	cam.transform = Transform3D(cam_basis, ctr + mid + cam_basis * Vector3(0, 0, 20.0))
	await _frames(5)
	return {"vp": vp, "cam": cam, "fork": fork}


## The screen-space centre (icon px) of the tines' footprint: the middle of the box round their projected box corners; Vector2.INF with no tines.
func _fi_tines_centre(cam: Camera3D, fork: Node) -> Vector2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for n in fork.find_children("Tine*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		for k in 8:
			var s: Vector2 = cam.unproject_position(mi.global_transform * mi.get_aabb().get_endpoint(k))
			lo = Vector2(minf(lo.x, s.x), minf(lo.y, s.y))
			hi = Vector2(maxf(hi.x, s.x), maxf(hi.y, s.y))
	return (lo + hi) * 0.5 if lo.x < INF else Vector2.INF


## The screen-space centre of the ReachRing: the projected middle of its mesh box.
func _fi_ring_centre(cam: Camera3D, ring: MeshInstance3D) -> Vector2:
	return cam.unproject_position(ring.global_transform * ring.get_aabb().get_center())
