extends "res://tests/test_helpers_1.gd"

# Quinn: seed helpers (plan-fast-tests Q1, 2026-11-28). A slow test puts a scene straight at a later state of the flow with model calls and
# no taps, so the flow's own early steps are walked once (by the test whose subject they are) and not again in every pass.
# Each seed marks what it does as a CHEAT, makes its own checks (so a broken seed fails loudly) and reads every number from the config.


## CHEAT (Dev-mode style): `m` (a fresh main) at the second stop, the bucket full and the crank started but not turned, no input sent.
## capped_left true: only the frames the bucket needs are emptied (the fork stays available as after a Back, `resume_pending`), the rest stay Capped.
## capped_left false: every frame is emptied (the end state of the whole harvest). Returns {m, p, tr} or {}.
## Built from the game's own calls: hive.scrape per cell, _load_bucket + _land_lid, main.spin_tapped (the Spin tap's handler) and main.advance
## for the pan timer; the camera tween is replaced by setting the pose the tween would end on.
func _seed_second_stop(m: Node, capped_left: bool = true) -> Dictionary:
	var p: Dictionary = _parts(m)
	if p.is_empty():
		return {}
	var hive: Node = p["Hive"]
	var cen: Node = p["Centrifuge"]
	_full_hive_frozen(hive)
	var frames_n: int = int(hive.call("frame_count"))
	var last: int = mini(int(ceil(float(_bucket_cells()) / float(_cpf()))), frames_n) if capped_left else frames_n
	for f in last:
		for cell in (hive.call("frame_cells", f) as PackedByteArray).size():
			hive.call("scrape", f, cell)
	eq(hive.call("has_capped_cells"), capped_left, "seed: the hive %s Capped cells" % ("still has" if capped_left else "has no more"))
	m.set("resume_pending", capped_left)
	if not capped_left:
		# the whole harvest's cells: the bucket takes one load, the rest waits in the pile (the real route's drags sent them there), so the
		# truck still fills from the same number of jars (it only offers Sell when full)
		var rest: int = frames_n * _cpf() - _bucket_cells()
		(p["Pile"] as Node).call("add", rest, _jars_of(rest))
		(p["Pile"] as Node).call("land", rest)
		eq(int((p["Pile"] as Node).get("cells")), rest, "seed: the cells beyond one load wait in the pile")
	_load_bucket(cen)
	_land_lid(cen)
	eq(cen.get("state"), _st(cen, "FULL"), "seed: the bucket is full, lid on")
	await _frames(2)
	m.call("spin_tapped")
	m.call("advance", float(cv("camera_pan_seconds")) + 0.01)
	var tw: Variant = m.get("_cam_tween")
	if tw != null and (tw as Tween).is_valid():
		(tw as Tween).kill()
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var pose: Dictionary = m.call("second_stop_pose")
	cam.global_position = pose["position"]
	cam.size = float(pose["size"])
	await _frames(3)
	ck(bool(m.call("at_second_stop")), "seed: at the second stop")
	eq(cen.get("state"), _st(cen, "CRANKING"), "seed: the crank started (nothing turned yet)")
	near(cam.size, float(cv("pan_zoom_size")), 0.01, "seed: the camera is at the second stop's size")
	eq(int(m.get("zoom")), 0, "seed: no zoom is open")
	eq(bool(m.get("_spin_mode")), true, "seed: spin mode is on (the crank was started from Spin)")
	eq(bool(cen.call("lid_is_on")), true, "seed: the bucket's lid is on")
	eq(int(cen.get("turns_counted")), 0, "seed: no turn counted yet")
	return {"m": m, "p": p, "tr": _track(hive)}


## CHEAT: before a zoom opens, the first `n` frames are emptied (hive.scrape per cell), the bucket is full with its lid on and the fork is
## available as after a Back (`resume_pending`): the frames left are the ones a real zoom would reach next. Two checks of its own.
func _seed_emptied_frames(m: Node, p: Dictionary, n: int) -> void:
	var hive: Node = p["Hive"]
	var cen: Node = p["Centrifuge"]
	for f in n:
		for cell in (hive.call("frame_cells", f) as PackedByteArray).size():
			hive.call("scrape", f, cell)
	m.set("resume_pending", true)
	_load_bucket(cen)
	_land_lid(cen)
	eq(int(hive.call("frame_capped_count", n - 1)), 0, "seed: frame %d (the last emptied) has no Capped cell" % (n - 1))
	eq(cen.get("state"), _st(cen, "FULL"), "seed: the bucket is full before the zoom opens")


## CHEAT: a bucket cranked to the end and bottling started, on the main `m` (hive full and frozen, nothing taught by taps).
## Returns {m, p}; the centrifuge is BOTTLING (or EMPTY at once when it holds no whole jar).
func _seed_bottling(m: Node) -> Dictionary:
	var p: Dictionary = _parts(m)
	if p.is_empty():
		return {}
	var cen: Node = p["Centrifuge"]
	_full_hive_frozen(p["Hive"])
	_to_cranking(cen)
	eq(cen.get("state"), _st(cen, "CRANKING"), "seed: cranking")
	_crank_done(cen)
	_begin_bottling(cen)
	ck([_st(cen, "BOTTLING"), _st(cen, "EMPTY")].has(int(cen.get("state"))), "seed: bottling started")
	return {"m": m, "p": p}


## Free the main instance a node belongs to (the child of the root above it) so a loop of scenes does not keep every earlier one ticking and
## rendering. Does not touch the economy.
func _free_scene_of(n: Node) -> void:
	var top: Node = n
	while top != null and top.get_parent() != null and top.get_parent() != root:
		top = top.get_parent()
	if top == null or not is_instance_valid(top):
		return
	if top.is_inside_tree():
		top.get_parent().remove_child(top)
	_to_free.erase(top)
	top.free()
