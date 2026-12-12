extends "res://tests/test_patch_number.gd"

# Quinn: post-final play-test row 20 (0.3.5; _meta/drafts/0.3.5/playtest-notes.md): "after several harvests the Spin icon disappears and the combs stop going
# from the ground pile into the bucket". Rule (spec 0.1.4 item 7, main.gd load_pile): when bottling finishes the pile loads the open, empty bucket by itself,
# so a pile with cells and a bucket in EMPTY/LOADING must end loaded (FULL, Spin back). Run at --time-scale 5 (the designer's speed).
# Drives the real loop: bottling_done (natural) -> load_pile -> crank (auto at the second stop, else a real tap on the Spin icon) -> spigot -> bottling_done,
# six spins, pile always non-empty, extra combs dropped on the pile mid-spin on odd rounds (the harvest keeps adding). Each step is logged with print().


func _ll_row(i: int, step: String, m: Node, cen: Node, pile: Node, icon: Control) -> String:
	var row: String = "LL r%d %-8s state=%s lid_open=%s bucket=%d pile=%d spin_visible=%s second_stop=%s zoom=%d" % [i, step, str(cen.get("state")),
			str(cen.get("lid_open")), int(cen.get("cells")), int(pile.get("cells")), str(icon.is_visible_in_tree()), str(m.call("at_second_stop")), int(m.get("zoom"))]
	print(row)
	return row


## Row 20: six spins with the pile non-empty; after every bottling_done the pile must load the bucket (never EMPTY/LOADING-with-lid-closed with cells waiting).
func t_row20_pile_reloads_bucket_after_every_spin_at_speed() -> void:
	var m: Node = await _mk_main()
	if m == null:
		_fin()
		return
	var p: Dictionary = _parts(m)
	if p.is_empty():
		_fin()
		return
	var cen: Node = p["Centrifuge"]
	var pile: Node = p["Pile"]
	var icon: Control = p["CentrifugeIcon"] as Control
	var cap: int = _bucket_cells()
	var spins: int = 6
	var settle: float = float(cv("cell_fly_seconds")) + _lid_t() + float(cv("camera_pan_seconds")) + float(cv("pile_load_stagger_seconds")) * 10.0 + 3.0
	var empty: int = _st(cen, "EMPTY")
	var loading: int = _st(cen, "LOADING")
	var full: int = _st(cen, "FULL")
	var cranking: int = _st(cen, "CRANKING")
	var done: int = _st(cen, "DONE")
	pile.call("add", cap * (spins + 2), float(cv("frame_jars")) * float(spins + 2))
	pile.call("land", cap * (spins + 2))
	eq(cen.get("state"), empty, "step start: the bucket is empty")
	ck(bool(cen.get("lid_open")), "step start: the bucket is open")
	cen.emit_signal("bottling_done", 0)   # as after a pour: the pile loads the empty bucket
	var log: Array[String] = []
	# follow the real auto-flow frame by frame (the game itself goes DONE -> BOTTLING and reloads the pile); log every state change, check the invariant each frame
	var finished: Array = [0]
	cen.connect("bottling_done", func(_j: Variant) -> void: finished[0] = int(finished[0]) + 1)
	var last: int = -1
	var since: float = 0.0           # game seconds in the current state
	var stuck: bool = false
	var tapped_at: int = -1
	var added_at: int = -1
	var t0: int = _gms()
	var budget: float = float(spins) * (settle * 2.0 + float(cv("bottling_seconds_per_jar")) * (float(cap) + 4.0) + 20.0)
	while int(finished[0]) < spins and float(_gms() - t0) < budget * 1000.0 and not stuck:
		await process_frame
		var s: int = int(cen.get("state"))
		var dt: float = float(_gms() - t0) / 1000.0
		if s != last:
			log.append(_ll_row(int(finished[0]) + 1, "s%d" % s, m, cen, pile, icon))
			last = s
			since = dt
		var round_no: int = int(finished[0]) + 1
		if s == done:
			_begin_bottling(cen)   # only from DONE (the game bottles by itself; a still-DONE bucket needs the spigot)
		elif s == cranking:
			if bool(cen.get("crank_enabled")):
				_crank_done(cen)
			if round_no % 2 == 1 and added_at != round_no:
				added_at = round_no   # the harvest keeps adding while the bucket spins
				pile.call("add", 3, float(cv("frame_jars")))
				pile.call("land", 3)
		elif s == full and tapped_at != round_no and dt - since > settle:
			tapped_at = round_no   # no auto-crank: the Spin icon must show, and a real tap starts it
			log.append(_ll_row(round_no, "no-auto", m, cen, pile, icon))
			ck(icon.is_visible_in_tree(), "round %d step spin: bucket FULL and the Spin icon shows (row 20) | log=%s" % [round_no, str(log)])
			if icon.is_visible_in_tree():
				await fi.tap_at(icon.get_global_rect().get_center())
		# the invariant: combs on the pile and the bucket EMPTY, or LOADING with the lid closed, must not last
		var idle: bool = int(pile.get("cells")) > 0 and (s == empty or (s == loading and not bool(cen.get("lid_open"))))
		if idle and dt - since > settle:
			stuck = true
	ck(not stuck, "step reload: pile has cells but the bucket stayed %s for over %.1f s, lid_open=%s, Spin visible=%s (row 20) | log=%s" % [str(cen.get("state")), settle, str(cen.get("lid_open")), str(icon.is_visible_in_tree()), str(log)])
	eq(int(finished[0]), spins, "step end: %d spins finished with the pile never leaving the bucket idle | log=%s" % [spins, str(log)])
	_fin()
