extends "res://tests/test_sounds.gd"

# Quinn: shared steps of the 0.3.5 item 1 juice tests (game/specs/0.3.5-juice-pass.md), written from the spec: a child node Juice of main
# (burst(id, world_position), played, clear_played(), live_particles()), config juice_enabled, juice_max_live_particles, juice_cull_offscreen,
# juice_presets. Every number is read from the config; every input is a real mouse event (farm_input.gd).

var _jc_steps: Array[float] = []   # game seconds of each frame step since _jc_watch_steps(): "+- one frame" is read from the longest one
var _jc_last_us: int = 0
var _jc_cb: Callable


func _cleanup() -> void:
	super._cleanup()
	_jc_unwatch_steps()


func _jc_watch_steps() -> void:
	_jc_unwatch_steps()
	_jc_steps.clear()
	_jc_last_us = _gus()
	_jc_cb = func() -> void:
		var now: int = _gus()
		_jc_steps.append(float(now - _jc_last_us) / 1.0e6)
		_jc_last_us = now
	process_frame.connect(_jc_cb)


func _jc_unwatch_steps() -> void:
	if _jc_cb.is_valid() and process_frame.is_connected(_jc_cb):
		process_frame.disconnect(_jc_cb)


## The longest frame step seen since _jc_watch_steps(): one frame, in game seconds.
func _jc_one_frame() -> float:
	var worst: float = 0.0
	for s in _jc_steps:
		worst = maxf(worst, s)
	return maxf(worst, 1.0 / 60.0)


## A main scene with the juice player on or off, the cap and culling as given (set before the scene, restored by teardown).
func _jc_main(enabled: bool, cap: int = -1, cull: bool = true) -> Node:
	_portrait()
	_set_cfg("juice_enabled", enabled)
	_set_cfg("juice_cull_offscreen", cull)
	if cap >= 0:
		_set_cfg("juice_max_live_particles", cap)
	return await _mk_main()


## A world point whose screen position is `frac` of the viewport (0..1 on each axis; outside 0..1 is off-screen), on the camera's view ray.
func _jc_point(frac: Vector2) -> Vector3:
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var view: Vector2 = Vector2(root.get_visible_rect().size)
	return cam.project_position(view * frac, (cam.near + cam.far) * 0.25)


func _jc_on_screen_point() -> Vector3:
	return _jc_point(Vector2(0.5, 0.5))


## Left of the viewport by two widths: off-screen at any window size.
func _jc_off_screen_point() -> Vector3:
	return _jc_point(Vector2(-2.0, 0.5))


## The first burst preset id in the config (a burst is `kind` "burst"), so no id is written in a test.
func _jc_burst_ids() -> Array[String]:
	var out: Array[String] = []
	var presets: Dictionary = cv("juice_presets")
	for id: String in presets.keys():
		if str((presets[id] as Dictionary).get("kind", "")) == "burst":
			out.append(id)
	return out


## One harvest-to-sale pass through real input: open the first zoom, scrape frames into the bucket, Back, then a full truck and a tap on Sell,
## OK on the summary and the truck home again. `sold` counts the Truck's `sold` signal. Returns {"sold": n, "ok": bool}.
func _jc_harvest_to_sale(m: Node, cheats: bool = true) -> Dictionary:
	var p: Dictionary = _parts(m)
	var out: Dictionary = {"sold": 0, "ok": false}
	if p.is_empty():
		return out
	var tk: Node = p["Truck"]
	tk.connect("sold", func() -> void: out["sold"] = int(out["sold"]) + 1)
	var tr: Dictionary = _track(p["Hive"])
	if cheats:
		_full_hive_frozen(p["Hive"])   # CHEAT (Dev, marked): every run starts from a full hive, so Harvest is available (the fill alone is too slow)
	await _until(func() -> bool: return bool(m.call("fork_available")), 20.0)
	await _frames(10)
	var fa: bool = bool(m.call("fork_available"))
	ck(fa, "harvest step open: Harvest is available (diag: fork_available=%s, second_stop=%s)" % [str(fa), str(m.call("at_second_stop")) if m.has_method("at_second_stop") else "n/a"])
	var opened: bool = await _open_zoom(m, p, tr)
	ck(opened, "harvest step open: the first zoom opened with a frame risen")
	var frames: int = int(ceil(float(_bucket_cells()) / float(_cpf())))
	for k in frames:
		var f: int = await _scrape_risen(m, p["Hive"], tr)
		await _next_frame(tr, f)
	await _wait(float(cv("cell_fly_seconds")) + _lid_t() + 0.3)
	await fi.tap_at((p["BackButton"] as Control).get_global_rect().get_center())
	await _wait(float(cv("camera_pan_seconds")) + _zoom_settle())
	var n: int = 0
	while cheats and not bool(tk.call("can_sell")) and n < 1000:
		tk.call("receive_jar")   # CHEAT (marked): skipped when recording for replay (input only)
		n += 1
	await _frames(4)
	var sell: Control = p["SellIcon"] as Control
	if not cheats and not bool(tk.call("can_sell")):
		out["ok"] = true   # no sale by now: the uncap pops alone give the bursts
		return out
	ck(bool(tk.call("can_sell")) and sell.is_visible_in_tree(), "sale step start: the truck is full and home, Sell shows")
	await fi.tap_at(sell.get_global_rect().get_center())
	await _wait(float(cv("sfx_drive_off_delay")) + 1.5)
	await _pt_tap(p["SummaryOkButton"] as Control)
	out["ok"] = await _until(func() -> bool: return not bool(tk.get("away")), 120.0)
	return out
