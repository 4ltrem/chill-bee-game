extends "res://tests/test_hive.gd"

# Quinn: centrifuge tests, split from run_tests.gd 2026-11-05 (names unchanged). Each file extends the one before it.

# Done when, bucket: "cells go to the bucket until 2 x 35"; states EMPTY -> LOADING; capacity read live.
func t_bucket_capacity_and_states() -> void:
	var c: Object = await _mk_cen()
	if c == null:
		_fin()
		return
	var cap: int = _bucket_cells()
	eq(c.get("state"), _st(c, "EMPTY"), "starts EMPTY")
	ck(c.call("has_room"), "EMPTY has room")
	eq(c.call("room_cells"), cap, "room_cells = centrifuge_capacity_frames x cells_per_frame (70)")
	eq(c.get("lid_open"), true, "EMPTY: lid off")
	eq(c.get("cells"), 0, "no cells yet")
	c.call("add_cells", 1, _jars_of(1))
	eq(c.get("state"), _st(c, "LOADING"), "one cell in, room left: LOADING")
	eq(c.call("room_cells"), cap - 1, "room_cells counts down")
	eq(c.get("lid_open"), true, "LOADING: lid still off")
	ck(c.call("has_room"), "LOADING has room")
	c.call("add_cells", cap - 1, _jars_of(cap - 1))
	eq(c.get("cells"), cap, "bucket holds cap cells")
	eq(c.call("room_cells"), 0, "no room left")
	ck(not c.call("has_room"), "full bucket has no room")
	near(float(c.get("jars")), _jars_of(cap), 1e-6, "jars = 4 for 70 cells")
	# the capacity is read live (Dev mode)
	var c2: Object = await _mk_cen()
	_set_cfg("centrifuge_capacity_frames", 1)
	eq(c2.call("room_cells"), _cpf(), "room_cells follows centrifuge_capacity_frames live")
	_fin()


# Done when, lid: close_lid() -> FULL, lid_open false, lid_moved(false); then begin_crank -> CRANKING.
func t_lid_close_and_signal() -> void:
	var c: Object = await _mk_cen()
	if c == null:
		_fin()
		return
	var seen: Array = []
	c.connect("lid_moved", func(o: Variant) -> void: seen.append(bool(o)))
	c.call("add_cells", _cpf(), _jars_of(_cpf()))
	c.call("close_lid")
	eq(c.get("lid_open"), false, "lid on after close_lid()")
	eq(c.get("state"), _st(c, "FULL"), "a part-full bucket with its lid on waits as FULL (Spin shows)")
	ck(seen.size() > 0 and seen[seen.size() - 1] == false, "lid_moved(false) emitted (got %s)" % str(seen))
	eq(c.get("cells"), _cpf(), "closing the lid keeps the cells")
	_land_lid(c)   # spec 0.3.2 item 11: cranking starts only once the lid is fully on
	c.call("begin_crank")
	eq(c.get("state"), _st(c, "CRANKING"), "begin_crank -> CRANKING")
	_fin()


# Done when, crank: ceil(jars x taps_per_jar) turns; 16 turns for 4 jars. Uses the integer cell count.
func t_turns_per_jar() -> void:
	var per_jar: int = int(cv("taps_per_jar"))
	var cases: Array = [_bucket_cells(), _cpf(), _cpf() + 1, 1]   # 4 jars, 2 jars, 2.057 jars, 2/35 jar
	for cells in cases:
		var c: Object = await _mk_cen()
		if c == null:
			_fin()
			return
		var want: int = _turns_for(cells)
		var done: Array = [0]
		c.connect("extraction_done", func() -> void: done[0] += 1)
		_to_cranking(c, cells)
		var cranking: int = _st(c, "CRANKING")
		var sent: int = 0
		while int(c.get("state")) == cranking and sent < want + 6:
			if not c.call("tap"):
				ck(false, "%d cells: a spaced tap was not counted" % cells)
			c.call("advance", _tap_gap())
			sent += 1
		eq(sent, want, "%d cells (%s jars): ceil(jars x taps_per_jar) turns" % [cells, str(_jars_of(cells))])
		_ext(c, "%d cells: DONE after the last turn" % cells)
		eq(done[0], 1, "%d cells: extraction_done once" % cells)
	var c4: Object = await _mk_cen()
	_to_cranking(c4)
	var n4: int = 0
	var cranking4: int = _st(c4, "CRANKING")
	while int(c4.get("state")) == cranking4 and n4 < 200:
		c4.call("tap")
		c4.call("advance", _tap_gap())
		n4 += 1
	eq(n4, int(roundf(_jars_of(_bucket_cells()))) * per_jar, "4 jars take 4 x taps_per_jar turns (16 at the defaults)")
	_fin()


# Contract: crank_enabled false (the zoom) stops every turn; true again counts.
func t_crank_enabled_flag() -> void:
	var c: Object = await _mk_cen()
	if c == null:
		_fin()
		return
	ck("crank_enabled" in c, "centrifuge.gd has crank_enabled (spec: Contract)")
	if not ("crank_enabled" in c):
		_fin()
		return
	eq(c.get("crank_enabled"), true, "crank_enabled defaults to true on the farm")
	_to_cranking(c)
	c.set("crank_enabled", false)
	ck(not c.call("tap"), "tap() ignored while crank_enabled is false")
	c.call("advance", 1.0)
	ck(not c.call("tap"), "still ignored a second later")
	c.call("set_holding", true)
	for i in 120:
		c.call("advance", 1.0 / 60.0)
	c.call("set_holding", false)
	eq(c.get("turns_counted"), 0, "no turn counted: not by tap, not by hold, while disabled")
	eq(c.get("state"), _st(c, "CRANKING"), "still CRANKING (cranking just stopped counting)")
	c.set("crank_enabled", true)
	c.call("advance", 1.0)
	ck(c.call("tap"), "tap() counts again once enabled")
	eq(c.get("turns_counted"), 1, "one turn counted")
	_fin()


# Table of states: crank input counts only in CRANKING (and then only unless zoomed). Real input in every state.
func t_crank_ignored_outside_cranking() -> void:
	var c: Object = await _mk_cen()
	if c == null:
		_fin()
		return
	var gap: float = _tap_gap()
	var n: int = _turns_for(_bucket_cells())
	var burst: int = n * 3
	for i in burst:   # EMPTY
		c.call("tap")
		_real_click(EMPTY_SPOT)
		c.call("advance", gap)
	eq(c.get("turns_counted"), 0, "EMPTY: input counted nothing")
	eq(c.get("state"), _st(c, "EMPTY"), "EMPTY unchanged by input")
	c.call("add_cells", _cpf(), _jars_of(_cpf()))   # LOADING
	for i in burst:
		c.call("tap")
		_real_click(EMPTY_SPOT)
		c.call("advance", gap)
	eq(c.get("turns_counted"), 0, "LOADING: input counted nothing")
	eq(c.get("state"), _st(c, "LOADING"), "LOADING unchanged by input")
	c.call("add_cells", _bucket_cells() - _cpf(), _jars_of(_bucket_cells() - _cpf()))
	c.call("close_lid")   # FULL
	for i in burst:
		c.call("tap")
		_real_click(EMPTY_SPOT)
		c.call("advance", gap)
	eq(c.get("turns_counted"), 0, "FULL: input counted nothing")
	eq(c.get("state"), _st(c, "FULL"), "FULL unchanged by input (begin_crank starts cranking, not a tap)")
	c.call("begin_crank")   # CRANKING: positive control
	var cranking: int = _st(c, "CRANKING")
	for i in n + 5:
		if int(c.get("state")) != cranking:
			break
		_real_click(EMPTY_SPOT)
		c.call("advance", gap)
	_ext(c, "CRANKING: real clicks counted and finished the bucket (positive control)")
	var turns: Variant = c.get("turns_counted")
	for i in burst:   # DONE
		c.call("tap")
		_real_click(EMPTY_SPOT)
		c.call("advance", gap)
	_ext(c, "DONE unchanged by input")
	eq(c.get("turns_counted"), turns, "DONE: no extra turn")
	_begin_bottling(c)   # BOTTLING
	var bottling: int = _st(c, "BOTTLING")
	for i in 3:
		c.call("tap")
		_real_click(EMPTY_SPOT)
		c.call("advance", gap)
	eq(c.get("state"), bottling, "BOTTLING unchanged by input")
	eq(c.get("turns_counted"), turns, "BOTTLING: no extra turn")
	_fin()


func t_real_mouse_taps_crank() -> void:
	var c: Object = await _mk_cen()
	if c == null:
		_fin()
		return
	_to_cranking(c)
	var gap: float = _tap_gap()
	var n: int = _turns_for(_bucket_cells())
	var cranking: int = _st(c, "CRANKING")
	var sent: int = 0
	while int(c.get("state")) == cranking and sent < n * 2:
		_real_click(EMPTY_SPOT)
		c.call("advance", gap)
		sent += 1
	eq(sent, n, "exactly ceil(jars x taps_per_jar) real clicks finish the bucket")
	_ext(c, "DONE")
	var c2: Object = await _mk_cen()
	_to_cranking(c2)
	for i in 15:
		_real_click(EMPTY_SPOT)
	ck(not c2.call("tap"), "15 real clicks in zero time were already counted once, so a 16th tap is capped")
	_fin()


func t_real_touch_taps_crank() -> void:
	var c: Object = await _mk_cen()
	if c == null:
		_fin()
		return
	_to_cranking(c)
	var gap: float = _tap_gap()
	var n: int = _turns_for(_bucket_cells())
	var cranking: int = _st(c, "CRANKING")
	var sent: int = 0
	while int(c.get("state")) == cranking and sent < n * 2:
		var down := InputEventScreenTouch.new()
		down.index = 0
		down.pressed = true
		down.position = EMPTY_SPOT * _to_window()
		root.push_input(down)
		var up := InputEventScreenTouch.new()
		up.index = 0
		up.pressed = false
		up.position = down.position
		root.push_input(up)
		c.call("advance", gap)
		sent += 1
	_ext(c, "touch taps finished the bucket (%d sent)" % sent)
	_fin()


func t_button_press_is_not_a_crank() -> void:
	var c: Object = await _mk_cen()
	if c == null:
		_fin()
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	var btn := Button.new()
	btn.position = Vector2(100.0, 900.0)
	btn.size = Vector2(300.0, 150.0)
	btn.text = "Upgrade"
	layer.add_child(btn)
	root.add_child(layer)
	_to_free.append(layer)
	await process_frame
	_to_cranking(c)
	var gap: float = _tap_gap()
	var n: int = _turns_for(_bucket_cells())
	var on_button: Vector2 = btn.get_global_rect().get_center()
	for i in n * 2:
		_real_click(on_button)
		c.call("advance", gap)
	eq(c.get("state"), _st(c, "CRANKING"), "clicks on a button did not crank")
	eq(c.get("turns_counted"), 0, "no turns from button clicks")
	var cranking: int = _st(c, "CRANKING")
	for i in n * 2:
		if int(c.get("state")) != cranking:
			break
		_real_click(EMPTY_SPOT)
		c.call("advance", gap)
	_ext(c, "clicks off the button finish the bucket (positive control)")
	_fin()


## Bucket one cell short of full, one stroke scrapes 3 cells: the first fills the bucket (lid goes on), the other two go to the pile.
# regression: main.gd _on_cell_scraped checks accepts_cells() per cell
func t_scrape_overflow_fills_bucket_then_pile_gets_the_rest_twice() -> void:
	var stroke: int = 3   # more cells than the one place left
	for run in [1, 2]:
		var L: String = "run %d" % run
		var m: Node = await _mk_main(true)
		if m == null:
			_fin()
			return
		var c: Node = _nn(m, "Centrifuge")
		var pile: Node = _nn(m, "Pile")
		var hc: Node = _nn(m, "Honeycomb")
		if c == null or pile == null or hc == null:
			_fin()
			return
		var cap: int = _bucket_cells()
		ck((hc.get("cells") as PackedByteArray).size() >= stroke, "%s step open: the comb has at least %d cells" % [L, stroke])
		c.call("add_cells", cap - 1, _jars_of(cap - 1))
		var pile_before: int = int(pile.get("cells"))
		eq(c.get("cells"), cap - 1, "%s step fill: the bucket is one cell short of full" % L)
		ck(bool(c.call("accepts_cells")), "%s step fill: it still accepts a cell" % L)
		for i in stroke:
			hc.emit_signal("cell_scraped", i, _jars_of(1), Vector3.ZERO)
		eq(c.get("cells"), cap, "%s step stroke: the bucket holds exactly its capacity" % L)
		eq(int(pile.get("cells")) - pile_before, stroke - 1, "%s step stroke: the pile gained the cells that did not fit" % L)
	_fin()


# play-test 12/6 row 7: the honey/melt fill follows the spin's time, not only whole turns. A held crank accrues max_tap_rate turns a
# second, so half a turn's time in must show half a turn of fill at every Gearing level, and the fill is 1 exactly when DONE starts.
func t_melt_fill_tracks_held_spin_time_at_every_gearing_level_twice() -> void:
	for level in [0, int(cv("gearing_max_level"))]:
		var c: Object = await _mk_cen()
		if c == null:
			_fin()
			return
		c.set("gearing_level_override", level)
		_to_cranking(c, _cpf())
		c.set("crank_enabled", true)
		c.call("set_holding", true)
		var need: int = int(c.call("turns_needed"))
		ck(need >= 1, "gearing %d: the spin needs at least one turn (%d)" % [level, need])
		c.call("advance", 0.5 / float(cv("max_tap_rate")))
		near(float(c.call("melt_fraction")), 0.5 / float(need), 0.0001, "gearing %d: half a turn of hold shows half a turn of fill (need %d turns)" % [level, need])
		var cranking: int = _st(c, "CRANKING")
		var guard: int = 0
		while int(c.get("state")) == cranking and guard < 2000:
			var before: float = float(c.call("melt_fraction"))
			c.call("advance", 0.5 / float(cv("max_tap_rate")))
			ck(float(c.call("melt_fraction")) >= before - 0.000001, "gearing %d: the fill never falls during the spin" % level)
			guard += 1
		eq(float(c.call("melt_fraction")), 1.0, "gearing %d: the fill is full when the spin is done" % level)
	_fin()


# play-test 12/6 round 2 row 7b: the heap's drawn volume (cell scale cubed) falls as 1 - melt, in step with the honey's linear rise.
func t_heap_volume_falls_in_step_with_melt_fraction_twice() -> void:
	for run in [1, 2]:
		var c: Object = await _mk_cen()
		if c == null:
			_fin()
			return
		_to_cranking(c, _cpf())
		c.set("_landed", int(c.get("cells")))   # the heap draws landed cells only; _to_cranking loads them without flights
		c.set("crank_enabled", true)
		c.call("set_holding", true)
		for step in [0.25, 0.5]:
			var need: float = float(c.call("turns_needed"))   # step is a target melt: advance by the hold time that takes the fill there
			c.call("advance", maxf(step - float(c.call("melt_fraction")), 0.0) * need / float(cv("max_tap_rate")))
			c.call("_update_heap")
			var melt: float = float(c.call("melt_fraction"))
			var heap: Array = c.get("_heap")
			ck(heap.size() > 0 and melt > 0.0 and melt < 1.0, "run %d step %.2f: cells drawn while melting (melt %.3f)" % [run, step, melt])
			if heap.size() > 0:
				var s: float = (heap[0] as Node3D).scale.x
				near(s * s * s, 1.0 - melt, 0.01, "run %d step %.2f: heap volume %.3f matches 1 - melt %.3f" % [run, step, s * s * s, 1.0 - melt])
	_fin()


# play-test 12/6 round 2 row 13: the pour stream shows only while a jar fills, the jar sits spigot_jar_drop lower, and the bucket's honey
# drops by exactly the fraction the jar shows.
func t_pour_stream_only_while_filling_and_bucket_drops_with_jar_twice() -> void:
	for run in [1, 2]:
		var c: Object = await _mk_cen()
		if c == null:
			_fin()
			return
		_to_cranking(c, _cpf() * 2)
		_crank_done(c)
		_begin_bottling(c)
		var jar: Node3D = c.get("_spigot_jar") as Node3D
		var base: Vector3 = c.get("_spigot_jar_base")
		var drop: float = float(cv("spigot_jar_drop"))
		ck(drop > 0.0, "run %d: spigot_jar_drop is a positive tunable (%.2f)" % [run, drop])
		c.call("_update_spigot_jar", 0.0)
		ck(not bool(c.call("pour_stream_visible")), "run %d: no stream while the jar is still flying in" % run)
		var saw_stream: bool = false
		var guard: int = 0
		while int(c.get("state")) == _st(c, "BOTTLING") and guard < 4000:
			c.call("advance", 0.02)
			c.call("_update_spigot_jar", 0.0)
			guard += 1
			var f: float = float(c.call("spigot_jar_fraction"))
			var stream: Node3D = c.find_child("PourStream", true, false) as Node3D
			if f > 0.1 and f < 0.9:
				saw_stream = true
				# main sets external_jars (main.gd:139): jar_flight.gd draws the one stream (t_one_pour_stream_over_visible_jar_from_spigot_height_twice)
				ck(stream == null or not stream.visible, "run %d: the centrifuge's own stream stays hidden with external jars (fraction %.2f)" % [run, f])
				var gone: float = float(c.get("jars_total")) - float(c.get("jars_bottled")) - float(c.call("honey_jars"))
				near(gone, f, 0.002, "run %d: the bucket has given up exactly the jar's fraction %.3f (took %.3f)" % [run, f, gone])
				near(jar.position.y, base.y - drop, 0.0001, "run %d: the jar sits spigot_jar_drop below the scene's spot" % run)
			elif f < 0.0 and stream != null:
				ck(not stream.visible, "run %d: no stream with no jar at the spigot" % run)
		ck(saw_stream, "run %d: a jar filled at the spigot" % run)
	_eco().call("reset")
	_fin()


# play-test 12/6 round 2 row 13c: centrifuge_raise lifts the spigot (and the rest of the machine) but not the jar, whose base stays on the ground.
func t_centrifuge_raise_lifts_spigot_and_keeps_jar_on_ground_twice() -> void:
	for run in [1, 2]:
		var c: Object = await _mk_cen()
		if c == null:
			_fin()
			return
		var sp: Node3D = (c as Node).find_child("Spigot", true, false) as Node3D
		var jar: Node3D = c.get("_spigot_jar") as Node3D
		var base: Vector3 = c.get("_spigot_jar_base")
		ck(sp != null and jar != null, "run %d: the centrifuge has a Spigot and a SpigotJar" % run)
		if sp == null or jar == null:
			_fin()
			return
		var want: float = 0.3
		_set_cfg("centrifuge_raise", 0.0)
		c.call("_apply_raise")
		c.call("_update_spigot_jar", 0.0)
		var sp0: float = sp.global_position.y
		var jar0: float = jar.global_position.y
		_set_cfg("centrifuge_raise", want)
		c.call("_apply_raise")
		c.call("_update_spigot_jar", 0.0)
		near(sp.global_position.y - sp0, want, 0.0001, "run %d: the spigot sits centrifuge_raise higher (%.3f)" % [run, sp.global_position.y - sp0])
		near(jar.global_position.y, jar0, 0.0001, "run %d: the jar's base stays on the ground (moved %.4f)" % [run, jar.global_position.y - jar0])
		var sy: float = (c as Node3D).global_transform.basis.get_scale().y
		near(jar.position.y, base.y - float(cv("spigot_jar_drop")), 0.0001, "run %d: the jar keeps its own spot (scale %.2f)" % [run, sy])
	_fin()


# play-test 12/6 row 6: a press that outlives its frame (the frame sinks, the next rises) keeps moving the fork and a release returns it.
func t_fork_follows_finger_while_comb_inactive_and_release_returns_it_twice() -> void:
	for run in [1, 2]:
		var hc := Honeycomb.new()
		root.add_child(hc)
		var cam := Camera3D.new()
		root.add_child(cam)
		cam.global_position = Vector3(0.0, 10.0, 0.0)
		cam.look_at(Vector3.ZERO, Vector3.FORWARD)
		cam.current = true
		var pts: Array = []
		var ended: Array = [0]
		hc.drag_point.connect(func(p: Vector3) -> void: pts.append(p))
		hc.drag_ended.connect(func() -> void: ended[0] += 1)
		var centre: Vector2 = root.get_viewport().get_visible_rect().get_center()
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.position = centre
		hc._unhandled_input(press)
		hc.active = false   # the frame sinks while the press is held
		pts.clear()
		var move := InputEventMouseMotion.new()
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		move.position = centre + Vector2(40.0, 30.0)
		hc._unhandled_input(move)
		ck(pts.size() >= 1, "run %d: the fork still follows the finger while the comb is inactive (%d drag points)" % [run, pts.size()])
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.pressed = false
		up.position = move.position
		hc._unhandled_input(up)
		eq(ended[0], 1, "run %d: the release of a press that outlived its frame ends the drag (the fork returns)" % run)
		cam.current = false
		hc.queue_free()
		cam.queue_free()
		await process_frame
	_fin()


# ---------------------------------------------------------------- bottling
