extends "res://tests/test_helpers_20.gd"

# Quinn: 0.3.6 item 2 (the Heated Fork icon's ellipse sits on the tines), written from game/specs/0.3.6-after-final-polish.md before the code.
# A look, nothing runs on: no leave/come-back sequence, the check is run twice. Icon camera and size come from the recipe (test_helpers_20.gd).
# Open question: "footprint centre" is read as the middle of the box round the tines' projected corners.


## With no Honeycomb and the icon recipe's camera, the ReachRing's projected centre is within 2 px of the tines' footprint's projected centre
## at Heated Fork levels 1, 3 and 5. Twice.
# goal T2.1
func t_fork_icon_ring_centre_on_tines_footprint_levels_one_three_five_twice() -> void:
	var tol: float = 2.0
	var px: int = _fi_px()
	ck(px > 0, "recipe: _tools/snap_recipes.json upgrade_levels has an icon px (%d)" % px)
	var max_l: int = int(cv("heated_fork_max_level"))
	for run in [1, 2]:
		for level in [1, 3, 5]:
			var lab: String = "run %d Heated Fork %d" % [run, level]
			ck(level <= max_l, "%s: the level is within heated_fork_max_level (%d)" % [lab, max_l])
			var b: Dictionary = await _fi_build(level)
			if b.is_empty():
				ck(false, "%s step build: the fork could not be shot" % lab)
				continue
			var fork: Node = b["fork"]
			ck(root.find_child("Honeycomb", true, false) == null, "%s step build: no Honeycomb in the tree" % lab)
			var ring: MeshInstance3D = fork.find_child("ReachRing", true, false) as MeshInstance3D
			ck(ring != null and ring.is_visible_in_tree(), "%s step build: the ReachRing is shown" % lab)
			var want: Vector2 = _fi_tines_centre(b["cam"], fork)
			ck(want != Vector2.INF, "%s step build: the fork has Tine meshes" % lab)
			if ring == null or want == Vector2.INF:
				continue
			var got: Vector2 = _fi_ring_centre(b["cam"], ring)
			ck(got.distance_to(want) <= tol, "%s step centre: the ring's centre %s is within %.0f px of the tines' footprint centre %s (off by %.2f) | diag: fork_tine_meshes=%s head_meshes=%s tine_nodes=%d ring_aabb_centre=%s ring_origin=%s ring_scale=%s cam_proj=%d cam_size=%.3f vp_cam_is_ours=%s ring_visible=%s" % [lab, str(got), tol, str(want), got.distance_to(want), str(fork.get("_tine_meshes").size() if fork.get("_tine_meshes") != null else -1), str(fork.get("_head_meshes").size() if fork.get("_head_meshes") != null else -1), fork.find_children("Tine*", "MeshInstance3D", true, false).size(), str(ring.get_aabb().get_center()), str(ring.global_position), str(ring.global_transform.basis.get_scale()), int(b["cam"].projection), b["cam"].size, str(fork.get_viewport().get_camera_3d() == b["cam"]), str(ring.visible)])
			ck(got.x >= 0.0 and got.y >= 0.0 and got.x <= float(px) and got.y <= float(px), "%s step centre: the ring's centre is inside the %d px icon" % [lab, px])
	_fin()
