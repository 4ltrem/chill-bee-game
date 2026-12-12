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


func _ll_row2(tag: String, m: Node, cen: Node, pile: Node, icon: Control) -> String:
	var row: String = "LL2 %-9s state=%s lid_open=%s lid_on=%s crank_enabled=%s paused=%s bucket=%d pile=%d spin_visible=%s second_stop=%s" % [tag, str(cen.get("state")),
			str(cen.get("lid_open")), str(cen.call("lid_is_on")), str(cen.get("crank_enabled")), str(m.get("_crank_paused")), int(cen.get("cells")),
			int(pile.get("cells")), str(icon.is_visible_in_tree()), str(m.call("at_second_stop"))]
	print(row)
	return row


## Row 20, designer's reading ("zoomed out but the centrifuge is still in extraction mode"): spin mode at the second stop, bottling_done reloads the bucket (FULL) while
## the lid is still landing, and Back is pressed in that window. A: in the farm view no crank turn may count (a queued crank must not start unpaused). B: crank it to done there,
## let bottling finish; the bucket FULL again must show the Spin icon.
func t_row20_back_while_reloaded_lid_lands_leaves_no_live_crank_and_spin_returns() -> void:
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
	var back: Control = p["BackButton"] as Control
	var cap: int = _bucket_cells()
	var settle: float = float(cv("cell_fly_seconds")) + _lid_t() + float(cv("camera_pan_seconds")) + float(cv("pile_load_stagger_seconds")) * 10.0 + 3.0
	var full: int = _st(cen, "FULL")
	var cranking: int = _st(cen, "CRANKING")
	var log: Array[String] = []
	pile.call("add", cap * 6, float(cv("frame_jars")) * 6.0)
	pile.call("land", cap * 6)
	cen.emit_signal("bottling_done", 0)   # as after a pour: the pile loads the empty bucket
	ck(await _until(func() -> bool: return cen.get("state") == full, settle), "step load: the bucket is FULL on the farm view")
	await _wait(_lid_t() + float(cv("cell_fly_seconds")) + 1.0)
	log.append(_ll_row2("full", m, cen, pile, icon))
	ck(icon.is_visible_in_tree(), "step spin: the Spin icon shows on the farm view | log=%s" % str(log))
	if not icon.is_visible_in_tree():
		_fin()
		return
	await fi.tap_at(icon.get_global_rect().get_center())   # real tap: pans to the second stop, cranks there (spin mode)
	ck(await _until(func() -> bool: return cen.get("state") == cranking and bool(cen.get("crank_enabled")), settle), "step spin: cranking at the second stop | log=%s" % str(log))
	_crank_done(cen)
	_begin_bottling(cen)
	# the window: bottling is over, the pile reloaded the bucket (FULL), spin mode at the second stop, the lid not on yet
	var window: bool = await _until(func() -> bool: return cen.get("state") == full and bool(m.call("at_second_stop")) and not bool(cen.call("lid_is_on")), float(cv("bottling_seconds_per_jar")) * (float(cap) + 4.0) + settle + 10.0)
	log.append(_ll_row2("window", m, cen, pile, icon))
	ck(window, "step window: the reloaded bucket is FULL at the second stop with the lid still landing | log=%s" % str(log))
	if not window:
		_fin()
		return
	await fi.tap_at(back.get_global_rect().get_center())   # real Back press in the window
	log.append(_ll_row2("back", m, cen, pile, icon))
	# A: follow every state change until the camera is on the farm view and the lid has landed
	var last: int = -1
	var t0: int = _gms()
	var live: bool = false
	while float(_gms() - t0) < settle * 1000.0:
		await process_frame
		var s: int = int(cen.get("state"))
		if s != last:
			last = s
			log.append(_ll_row2("s%d" % s, m, cen, pile, icon))
		if s == cranking and bool(cen.get("crank_enabled")) and not bool(m.call("at_second_stop")):
			live = true   # a crank counting turns in the farm view
			break
	ck(not live, "A: a crank started unpaused in the farm view after Back (extraction mode off the second stop); a paused one must show Spin | log=%s" % str(log))
	if int(cen.get("state")) == cranking and not bool(cen.get("crank_enabled")):
		ck(icon.is_visible_in_tree(), "A: the crank is paused, so the Spin icon shows | log=%s" % str(log))
	# B: crank it to done in the farm view (whatever the state allows), let bottling finish; the bucket FULL again shows Spin
	var bottled: Array = [0]
	cen.connect("bottling_done", func(_j: Variant) -> void: bottled[0] = int(bottled[0]) + 1)
	if int(cen.get("state")) == full or (int(cen.get("state")) == cranking and not bool(cen.get("crank_enabled"))):
		# after the fix Back cancels the queued crank: the bucket stays FULL on the farm view with Spin showing; start the crank the real way
		log.append(_ll_row2("b-tap", m, cen, pile, icon))
		ck(icon.is_visible_in_tree(), "B: the bucket is FULL on the farm view so the Spin icon shows before the tap | log=%s" % str(log))
		await fi.tap_at(icon.get_global_rect().get_center())
		ck(await _until(func() -> bool: return cen.get("state") == cranking and bool(cen.get("crank_enabled")), settle), "B: tapping Spin cranks at the second stop | log=%s" % str(log))
	if int(cen.get("state")) == cranking and bool(cen.get("crank_enabled")):
		_crank_done(cen)
	_begin_bottling(cen)
	var budget: float = float(cv("bottling_seconds_per_jar")) * (float(cap) + 4.0) + settle * 2.0 + 10.0
	# bottling_done fires once the jars are poured; then the pile refills the bucket (FULL). No need to catch EMPTY between frames.
	var reached_full: bool = await _until(func() -> bool:
		if cen.get("state") == _st(cen, "DONE"):
			_begin_bottling(cen)
		return int(bottled[0]) > 0 and cen.get("state") == full, budget)
	log.append(_ll_row2("b-refill", m, cen, pile, icon))
	if reached_full:
		await _wait(settle)   # the lid lands, any crank the game starts by itself settles
	log.append(_ll_row2("b-end", m, cen, pile, icon))
	var sf: Variant = cen.get("state")
	ck(reached_full, "B: bottling finished and the pile refilled the bucket | log=%s" % str(log))
	ck(sf != full or icon.is_visible_in_tree(), "B: the bucket is FULL on the farm view but the Spin icon is hidden | log=%s" % str(log))
	ck(not (sf == cranking and bool(cen.get("crank_enabled")) and not bool(m.call("at_second_stop"))), "B: still in extraction mode in the farm view, cranking unpaused with Spin hidden | log=%s" % str(log))
	_fin()
