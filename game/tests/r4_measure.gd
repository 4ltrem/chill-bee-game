# Quinn: milestone 0.1 (Harvest) measurements, WINDOWED at the full portrait size, written from game/specs/0.1-harvest.md.
#   Godot --path game --resolution 720x1280 --position 0,0 -s tests/r4_measure.gd
# 0.1.2: colour numbers are report-only (no pass/fail); no Continue click.
# Measures, and prints one "MEASURE" line each (the report copies them):
#   1. the smallest cell's on-screen width at the zoom (projected mesh AABB, viewport px) against config min_cell_px;
#   2. the pixel colour of a Capped cell and of an Uncapped one (5 x 5 mean at the cell's projected centre) against the 0.1.1 reference, capped (255, 198, 52)
#      and uncapped (255, 255, 59) (0.1.0 measured), +-2 per channel (0.1.1 spec change 1; the tolerance is not widened);
#   3. frame time on the farm and in the zoom with cells flying (60 FPS = 16.7 ms), desktop.
# Capture timing: an Uncapped cell leaves its slot 0.18 s after the scrape (pop), so the frame is read 0.20-0.30 s after the
# scrape (the check below fails outside that window) and cell_fly_seconds is raised (CHEAT, restored) so the cell has barely moved.
# 'Width' of a cell = the screen distance between the two flat sides of its hexagonal face (mesh AABB x extent, through the cell
# centre along the frame's width axis); the on-screen height (vertex to vertex) is printed too but the spec's limit is on width.
# Exit code 0 only if every measured limit holds AND the final "COMPLETED" line printed.
extends SceneTree

const FarmInput := preload("res://tests/farm_input.gd")
const SHOT_DIR := "res://reports/_runs/shots/r4_measure/"
const CAPPED_R3 := Color8(255, 198, 52)    # 0.1.1 reference: 0.1.0's measured capped colour (report 2026-11-04-0.1-harvest.md), accepted by the designer; revision 3's (229, 177, 45) is retired
const UNCAPPED_R3 := Color8(255, 255, 59)  # 0.1.0 measured (report line 76); revision 3 was 255, 255, 57

var fi: RefCounted
var main: Node
var fails: int = 0
var checks: int = 0
var _cfg_saved: Dictionary = {}
var risen: int = -1


var _g: float = 0.0        # game seconds since start (real frame time x Engine.time_scale), for the timeouts
var _last_us: int = 0


func _initialize() -> void:
	var sc: String = OS.get_environment("CB_TIME_SCALE")
	if sc != "":
		Engine.time_scale = maxf(float(sc), 0.01)
	_last_us = Time.get_ticks_usec()
	process_frame.connect(_tick)
	_run()


func _tick() -> void:
	var now: int = Time.get_ticks_usec()
	_g += float(now - _last_us) / 1.0e6 * Engine.time_scale
	_last_us = now


func ck(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print("PASS  " if c else "FAIL  ", what)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout   # game seconds (scaled by Engine.time_scale)


func _cfg() -> Variant:
	return root.get_node("Economy").get("config")


func _cv(name: String) -> Variant:
	var v: Variant = _cfg().get(name)
	if v == null:
		print("FAIL  ABORT config value missing: ", name)
		quit(1)
		return 0
	return v


func _set_cfg(name: String, value: Variant) -> void:
	if not _cfg_saved.has(name):
		_cfg_saved[name] = _cfg().get(name)
	_cfg().set(name, value)


## Reads the frame as it is drawn (no file write: saving takes tens of ms, which would age the capture); save with _save().
## Reads the frame as it is drawn (no file write: saving takes tens of ms, which would age the capture); save with _save().
func _img() -> Image:
	await _frames(2)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _save(img: Image, name: String) -> void:
	img.save_png(ProjectSettings.globalize_path(SHOT_DIR + name + ".png"))


func _shot(name: String) -> Image:
	var img: Image = await _img()
	_save(img, name)
	return img


func _mean5(img: Image, vp: Vector2) -> Color:
	var k: Vector2 = Vector2(img.get_size()) / root.get_visible_rect().size
	var cx: int = int(vp.x * k.x)
	var cy: int = int(vp.y * k.y)
	var sum := Vector3.ZERO
	var n: int = 0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var c: Color = img.get_pixel(clampi(cx + dx, 0, img.get_width() - 1), clampi(cy + dy, 0, img.get_height() - 1))
			sum += Vector3(c.r8, c.g8, c.b8)
			n += 1
	sum /= float(n)
	return Color8(int(round(sum.x)), int(round(sum.y)), int(round(sum.z)))


func _within(a: Color, b: Color, tol: int) -> bool:
	return absi(a.r8 - b.r8) <= tol and absi(a.g8 - b.g8) <= tol and absi(a.b8 - b.b8) <= tol


func _fps(tag: String, seconds: float) -> float:
	var t_end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	var last: int = Time.get_ticks_usec()
	var dts: Array[float] = []
	while Time.get_ticks_msec() < t_end:
		await process_frame
		var now: int = Time.get_ticks_usec()
		dts.append(float(now - last) / 1000.0)
		last = now
	dts.sort()
	var sum: float = 0.0
	for d in dts:
		sum += d
	var avg: float = sum / float(maxi(dts.size(), 1))
	var p95: float = dts[int(float(dts.size()) * 0.95)] if dts.size() > 0 else 0.0
	var over: int = 0
	for d in dts:
		if d > 16.7 + 1.0:
			over += 1
	print("MEASURE fps %s: %d frames, avg %.2f ms (%.1f FPS), p95 %.2f ms, max %.2f ms, %d frames over 17.7 ms" % [tag, dts.size(), avg, 1000.0 / maxf(avg, 0.001), p95, dts[dts.size() - 1] if dts.size() > 0 else 0.0, over])
	return avg


## Screen width of one cell's hexagonal face: its two flat sides, through the cell centre along the mesh's local X (the frame's
## width axis). Also returns the height (vertex to vertex, local Z). Both in viewport pixels.
func _face_size(mi: MeshInstance3D, cam: Camera3D) -> Vector2:
	var aabb: AABB = mi.mesh.get_aabb()
	var c: Vector3 = aabb.position + aabb.size * 0.5
	c.y = aabb.end.y   # the +Y face (the side that shows)
	var hx: Vector3 = Vector3(aabb.size.x * 0.5, 0.0, 0.0)
	var hz: Vector3 = Vector3(0.0, 0.0, aabb.size.z * 0.5)
	var gt: Transform3D = mi.global_transform
	var w: float = cam.unproject_position(gt * (c + hx)).distance_to(cam.unproject_position(gt * (c - hx)))
	var h: float = cam.unproject_position(gt * (c + hz)).distance_to(cam.unproject_position(gt * (c - hz)))
	return Vector2(w, h)


func _hold_os(vp: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = vp * fi.to_window()
	ev.global_position = ev.position
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func eq(a: Variant, b: Variant, what: String) -> void:
	ck(a == b, "%s (expected %s, got %s)" % [what, str(b), str(a)])


## Frame time for up to `seconds` while `cond` holds. Returns the average ms.
func _fps_while(tag: String, cond: Callable, seconds: float) -> float:
	var t_end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	var last: int = Time.get_ticks_usec()
	var dts: Array[float] = []
	while Time.get_ticks_msec() < t_end and cond.call():
		await process_frame
		var now: int = Time.get_ticks_usec()
		dts.append(float(now - last) / 1000.0)
		last = now
	dts.sort()
	var sum: float = 0.0
	for d in dts:
		sum += d
	var avg: float = sum / float(maxi(dts.size(), 1))
	var over: int = 0
	for d in dts:
		if d > 17.7:
			over += 1
	print("MEASURE fps %s: %d frames, avg %.2f ms (%.1f FPS), p95 %.2f ms, max %.2f ms, %d frames over 17.7 ms" % [tag, dts.size(), avg, 1000.0 / maxf(avg, 0.001), dts[int(float(dts.size()) * 0.95)] if dts.size() > 0 else 0.0, dts[dts.size() - 1] if dts.size() > 0 else 0.0, over])
	ck(dts.size() >= 60, "%s: at least 60 frames were measured (%d)" % [tag, dts.size()])
	return avg


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOT_DIR))
	fi = FarmInput.new(self)
	# A screen shorter than 1280 px makes Windows clamp the window (720 x 1175 here): go borderless and ask for 720 x 1280 again (as style_shots.gd does).
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	await _frames(3)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(Vector2i(720, 1280))
	await _frames(5)
	var stale: bool = FarmInput.reset_dev_config()
	print("Dev config reset (equivalent of Reset to defaults): a stale user://dev_config.tres was ", "FOUND and removed" if stale else "not present")
	root.get_node("Economy").call("reset")
	preload("res://tests/flow.gd").no_welcome(self)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(10)
	print("window ", DisplayServer.window_get_size(), " viewport ", root.get_visible_rect().size, " (the pixel numbers need 720 x 1280)")
	ck(root.get_visible_rect().size == Vector2(720, 1280), "the viewport is 720 x 1280")
	var hive: Node = main.find_child("Hive", true, false)
	var cen: Node = main.find_child("Centrifuge", true, false)
	hive.connect("frame_raised", func(i: Variant) -> void: risen = int(i))
	hive.connect("frame_lowered", func(_i: Variant) -> void: risen = -1)
	hive.call("fill_now")
	_set_cfg("base_seconds_per_jar", 1.0e9)       # CHEAT: nothing arrives behind the measurement
	_set_cfg("cell_fly_seconds", 5.0)             # CHEAT: a scraped cell is still near its slot when the frame is read
	await _frames(5)
	await _fps("farm, full hive, fork icon showing", 5.0)
	await _shot("r4-m0-farm")
	await fi.click_icon(main.find_child("ForkIcon", true, false) as Control)
	var t0: float = _g
	while risen < 0 and _g - t0 < 4.0:
		await process_frame
	await _wait(float(_cv("zoom_seconds")) + _lid_t() + float(_cv("slide_seconds")) + 0.6)
	var hc: Node = main.find_child("Honeycomb", true, false)
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	ck(risen >= 0 and hc != null, "the zoom is open with a risen frame")
	var vp: Vector2 = root.get_visible_rect().size

	# ---- 1. smallest cell width on screen (a vacuous pass is impossible: all 35 cells must be measured)
	var min_w: float = 1.0e9
	var max_w: float = 0.0
	var min_h: float = 1.0e9
	var n_cells: int = 0
	for mi in hc.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi as MeshInstance3D
		if not m.is_visible_in_tree() or m.mesh == null:
			continue
		var sz: Vector2 = _face_size(m, cam)
		if sz.x > 0.0:
			min_w = minf(min_w, sz.x)
			max_w = maxf(max_w, sz.x)
			min_h = minf(min_h, sz.y)
			n_cells += 1
	var min_px: float = float(_cv("min_cell_px"))
	print("MEASURE cell width at the zoom: %d cells, smallest width %.1f px, largest %.1f px, smallest height (vertex to vertex) %.1f px, min_cell_px %s, zoom_size %s, camera size %.2f, viewport %s" % [n_cells, min_w, max_w, min_h, str(min_px), str(_cv("zoom_size")), cam.size, str(vp)])
	eq(n_cells, int(_cv("grid_cols")) * int(_cv("grid_rows")), "all 35 cells of the risen frame were measured")
	ck(n_cells > 0 and min_w >= min_px, "the smallest cell is at least min_cell_px wide on screen (%.1f >= %s)" % [min_w, str(min_px)])
	await _shot("r4-m1-zoom-risen-frame")

	# ---- 2. capped vs uncapped colour: scrape one cell by a real press, read the frame 0.20-0.30 s later
	var cells: Array[Node3D] = fi.cells(hc)
	var target: Node3D = cells[0]
	var other: Node3D = cells[cells.size() - 1]
	var rec: Dictionary = {"t0": -1, "wp": Vector3.ZERO}
	hc.connect("cell_scraped", func(_c: Variant, _v: Variant, wp: Variant) -> void:
		if int(rec["t0"]) < 0:
			Engine.time_scale = 1.0   # x1 wrapper: the pop window (0.18-0.30 s) is narrower than one x6 frame; restored after the frame read
			rec["t0"] = Time.get_ticks_usec()
			rec["wp"] = wp)
	var press: Vector2 = fi.aimed([cam.unproject_position(target.global_position)])[0]   # 0.3.3 item 15: the uncap box over the cell, not the pointer
	var capped_at: Vector2 = cam.unproject_position(other.global_position)
	var scale_saved: float = Engine.time_scale
	fi.mouse_button(press, true)
	var wait_frames: int = 0
	while int(rec["t0"]) < 0 and wait_frames < 600:   # a press that never scrapes fails the check below instead of hanging the suite
		wait_frames += 1
		await process_frame
	ck(int(rec["t0"]) >= 0, "the real press scraped the cell")
	if int(rec["t0"]) < 0:
		fi.mouse_button(press, false)
		return
	while float(Time.get_ticks_usec() - int(rec["t0"])) < 200000.0:
		await process_frame
	var img: Image = await _img()
	var age: float = float(Time.get_ticks_usec() - int(rec["t0"])) / 1.0e6
	fi.mouse_button(press, false)
	Engine.time_scale = scale_saved   # x1 window over: the scrape callback below set it to 1.0
	_save(img, "r4-m2-capped-vs-uncapped")
	var best: float = 1.0e9
	var node: Node3D = null
	for mi in hc.find_children("*", "MeshInstance3D", true, false):
		var d: float = (mi as Node3D).global_position.distance_to(rec["wp"] as Vector3)
		if d < best:
			best = d
			node = mi as Node3D
	var uncapped_px: Color = _mean5(img, cam.unproject_position(node.global_position))
	var capped_px: Color = _mean5(img, capped_at)
	print("MEASURE colours (frame read %.3f s after the scrape): capped %s, uncapped %s; revision 3: capped %s, uncapped %s" % [age, str(capped_px.to_html(false)), str(uncapped_px.to_html(false)), str(CAPPED_R3.to_html(false)), str(UNCAPPED_R3.to_html(false))])
	print("MEASURE colours as RGB: capped (%d, %d, %d), uncapped (%d, %d, %d)" % [capped_px.r8, capped_px.g8, capped_px.b8, uncapped_px.r8, uncapped_px.g8, uncapped_px.b8])
	ck(age >= 0.18 and age <= 0.30, "the frame was read inside the settled pop, before the cell left (%.3f s)" % age)
	# 0.1.2 change 4: colour and glow are not checked (designer). REPORT-ONLY: numbers above, no pass/fail.
	print("MEASURE (report-only, 0.1.2) capped within +-2 of the 0.1.1 reference: ", _within(capped_px, CAPPED_R3, 2), "; uncapped within +-2: ", _within(uncapped_px, UNCAPPED_R3, 2), "; capped and uncapped differ by more than 20 per channel: ", not _within(capped_px, uncapped_px, 20))

	# ---- 3. frame time in the zoom with cells flying
	var rws: Array = fi.rows(hc, cam)
	if rws.size() > 1:
		await fi.drag_row(rws[1])
	var avg: float = await _fps("zoom, cells flying (cell_fly_seconds raised)", 4.0)
	ck(avg <= 1000.0 / 60.0 + 0.5, "the zoom with cells flying holds 60 FPS (avg %.2f ms)" % avg)
	_set_cfg("cell_fly_seconds", 0.5)
	var cap_cells: int = int(_cv("centrifuge_capacity_frames")) * int(_cv("grid_cols")) * int(_cv("grid_rows"))
	var guard: int = 0
	while int(cen.get("cells")) < cap_cells and guard < 4 and risen >= 0:
		# rows() also lists slots that already left (their collider nodes stay visible), so drag each row once, in order
		if int(cen.get("cells")) < cap_cells and risen >= 0 and FarmInput.capped(hive, risen) > 0:
			await fi.drag_rows(fi.rows(hc, cam))   # one zig-zag stroke over every row
			await _wait(0.25)
		await _wait(float(_cv("slide_seconds")) * 2.0 + 0.6)   # the next frame rises
		guard += 1
	await _wait(float(_cv("cell_fly_seconds")) + 0.5)
	eq(int(cen.get("cells")), cap_cells, "the bucket was filled to its capacity by real drags (%d cells); diag: [guard=%d risen=%d capped_left=%d rows=%d state=%s]" % [cap_cells, guard, risen, (FarmInput.capped(hive, risen) if risen >= 0 else -1), fi.rows(hc, cam).size(), str(cen.get("state"))])
	if risen >= 0:
		for rw in fi.rows(hc, cam):
			if FarmInput.capped(hive, risen) == 0:
				break
			await fi.drag_row(rw)   # the bucket is full: these cells fly to the pile
			await _wait(0.25)
			break
	await _fps("zoom, cells flying to the pile, bucket lid on", 1.5)

	# ---- 4. cranking, then bottling (farm view), desktop
	await fi.click_ctl(main.find_child("BackButton", true, false) as Control)
	await _wait(float(_cv("zoom_seconds")) + _lid_t() + float(_cv("slide_seconds")) + 0.8)
	var cicon: Control = main.find_child("CentrifugeIcon", true, false) as Control
	ck(cicon.is_visible_in_tree(), "Spin shows after Back (bucket full, lid on)")
	await fi.click_icon(cicon)
	# 0.2 item 9: Spin from the farm view pans to the second stop first; the crank starts when the pan ends (a press before that counts nothing)
	var cr_t0: float = _g
	var cr_state: int = int(cen.get_script().get_script_constant_map()["State"]["CRANKING"])
	while int(cen.get("state")) != cr_state and _g - cr_t0 < float(_cv("camera_pan_seconds")) + 4.0:
		await process_frame
	ck(int(cen.get("state")) == cr_state, "Spin started the crank after the pan to the second stop")
	await _frames(3)
	var spot: Vector2 = fi.free_spot(main)
	var rate: float = float(_cv("max_tap_rate"))
	var cranking: int = int(cen.get("state"))
	var need_turns: int = int(ceil(float(cap_cells * int(_cv("frame_jars"))) / float(int(_cv("grid_cols")) * int(_cv("grid_rows"))) * float(_cv("taps_per_jar"))))
	_hold_os(spot, true)   # a real hold: one turn on press, then max_tap_rate per second
	var crank_avg: float = await _fps_while("farm, cranking (real hold, melt and spin)", func() -> bool: return int(cen.get("state")) == cranking, (float(need_turns) / rate) + 3.0)
	_hold_os(spot, false)
	ck(crank_avg <= 1000.0 / 60.0 + 0.5, "the farm holds 60 FPS while cranking (avg %.2f ms)" % crank_avg)
	await _frames(5)
	await _shot("r4-m3-farm-done")
	_set_cfg("bottling_seconds_per_jar", 3.0)
	# 0.1.2: no Continue; bottling starts by itself after the extraction
	ck(main.find_child("ContinueButton", true, false) == null, "there is no ContinueButton (0.1.2 change 6)")
	var bottling: int = int(cen.get("state"))
	var bstates: Dictionary = cen.get_script().get_script_constant_map()["State"]
	var bt0: float = _g
	# DONE lasts one frame; the 5 frames and the shot above may already have seen the whole bottling (state EMPTY again), so accept both
	while bottling != int(bstates["BOTTLING"]) and bottling != int(bstates["EMPTY"]) and _g - bt0 < 5.0:
		await process_frame
		bottling = int(cen.get("state"))
	ck(bottling == int(bstates["BOTTLING"]) or bottling == int(bstates["EMPTY"]), "bottling started by itself, no input after the extraction (state %s)" % str(bstates.find_key(bottling)))
	var bot_avg: float = await _fps_while("farm, bottling (honey level dropping, jars filling)", func() -> bool: return int(cen.get("state")) == bottling, 6.0)
	ck(bot_avg <= 1000.0 / 60.0 + 0.5, "the farm holds 60 FPS while bottling (avg %.2f ms)" % bot_avg)


	# ---- 5. (0.1.1) 60 FPS with a FULL 5-frame bucket melting and a large pile: nothing is capped any more, so every cell is drawn
	var tw: float = _g
	while int(cen.get("state")) != int(cen.get_script().get_script_constant_map()["State"]["EMPTY"]) and _g - tw < 25.0:
		await process_frame
	# 0.1.2: when bottling ends the pile loads into the empty bucket by itself (7 cells here, lid goes on). CHEAT (test only, marked): empty the
	# bucket again so the 5-frame run starts from a known EMPTY centrifuge; the pile keeps its own cells.
	var empty_state: int = int(cen.get_script().get_script_constant_map()["State"]["EMPTY"])
	if int(cen.get("state")) != empty_state:
		print("MEASURE bucket held ", int(cen.get("cells")), " cells loaded from the pile after bottling (state ", int(cen.get("state")), "): emptied by hand for the 5-frame run")
		cen.set("cells", 0)
		cen.set("_landed", 0)
		cen.set("lid_open", true)
		cen.call("_set_state", empty_state)
	_set_cfg("centrifuge_capacity_frames", 5)
	_set_cfg("taps_per_jar", 4)
	var pile: Node = main.find_child("Pile", true, false)
	var cap5: int = 5 * int(_cv("grid_cols")) * int(_cv("grid_rows"))
	ck(int(cen.get("state")) == int(cen.get_script().get_script_constant_map()["State"]["EMPTY"]), "the centrifuge is EMPTY before the 5-frame run")
	var jars5: float = float(cap5 * int(_cv("frame_jars"))) / float(int(_cv("grid_cols")) * int(_cv("grid_rows")))
	cen.call("add_cells", cap5, jars5)
	cen.call("land_cells", cap5)
	pile.call("add", 600, 600.0 * 2.0 / 35.0)
	pile.call("land", 600)
	await _frames(10)
	await _fps("farm, full 5-frame bucket (175 cells) and a 600-cell pile, still", 3.0)
	cen.call("close_lid")
	await _frames(5)
	var cr5: int = int(cen.get("state"))
	var need5: int = int(ceil(float(cap5 * int(_cv("frame_jars"))) / float(int(_cv("grid_cols")) * int(_cv("grid_rows"))) * float(_cv("taps_per_jar"))))
	cen.call("begin_crank")
	var spot5: Vector2 = fi.free_spot(main)
	_hold_os(spot5, true)
	var melt_avg: float = await _fps_while("farm, 175 cells melting in the glass bucket (real hold), 600-cell pile", func() -> bool: return int(cen.get("state")) == int(cen.get_script().get_script_constant_map()["State"]["CRANKING"]), (float(need5) / float(_cv("max_tap_rate"))) + 3.0)
	_hold_os(spot5, false)
	ck(melt_avg <= 1000.0 / 60.0 + 0.5, "60 FPS with a full 5-frame bucket melting and a large pile (avg %.2f ms)" % melt_avg)
	var heap_n: int = 0
	var hr: Node = cen.find_child("HeapRoot", true, false)
	if hr != null:
		for ch in hr.get_children():
			if ch is Node3D and (ch as Node3D).is_visible_in_tree():
				heap_n += 1
	print("MEASURE heap nodes visible at the end of the melt test: ", heap_n, " (cells in bucket ", int(cen.get("cells")), ")")
	for k in _cfg_saved:
		_cfg().set(k, _cfg_saved[k])
	print("---- %d checks, %d failed" % [checks, fails])
	print("COMPLETED")
	quit(1 if fails > 0 else 0)


## Lid time of 0.1.1: the lift then the fall (lid_lift_seconds is absent from older configs: counts as 0).
func _lid_t() -> float:
	var lift: Variant = _cfg().get("lid_lift_seconds")
	return float(_cv("lid_drop_seconds")) + (float(lift) if lift != null else 0.0)
