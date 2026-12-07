extends "res://tests/test_audio.gd"

# Quinn: 0.3.4 item 3 (one SFX player fed by the existing signals), written from game/specs/0.3.4-audio.md, contract line T3.1.
# Spec names used: the node SfxPlayer (child of main), SfxPlayer.played / clear_played(), config sfx_presets[id].min_gap,
# sfx_drive_off_delay, sfx_thump_after_dig. Every number is read from the config. Every press is a real mouse event (farm_input.gd).
# The ids played are logged by a per-frame watcher (process_frame), so a time between two ids is read in game time, not wall time.

const SX_DRAG_CELLS: int = 3        # the contract line: "a real drag that uncaps 3 cells"
const SX_CLOCK_TOL: float = 0.005   # game-clock rounding (ms) between the player's clock and the watcher's

var _sx_watches: Array = []


func _cleanup() -> void:
	super._cleanup()
	for w in _sx_watches:
		_sx_unwatch(w)
	_sx_watches.clear()


## A watcher on SfxPlayer.played: every frame, each id new since the last look is logged with the game time (ms) of that frame.
func _sx_watch(sfx: Node) -> Dictionary:
	var w: Dictionary = {"sfx": sfx, "seen": 0, "log": [], "last_ms": _gms(), "step": 0.0}
	var cb: Callable = func() -> void: _sx_poll(w)
	w["cb"] = cb
	process_frame.connect(cb)
	_sx_watches.append(w)
	return w


func _sx_unwatch(w: Dictionary) -> void:
	if w.has("cb") and process_frame.is_connected(w["cb"]):
		process_frame.disconnect(w["cb"])


func _sx_poll(w: Dictionary) -> void:
	var sfx: Object = w["sfx"]
	if not is_instance_valid(sfx):
		return
	var now: int = _gms()
	w["step"] = maxf(float(w["step"]), float(now - int(w["last_ms"])) / 1000.0)
	w["last_ms"] = now
	var played: Array = sfx.get("played")
	if int(w["seen"]) > played.size():
		w["seen"] = 0
	for i in range(int(w["seen"]), played.size()):
		(w["log"] as Array).append([String(played[i]), now])
	w["seen"] = played.size()


## Empty both the player's list and the watcher's log (the longest frame step is forgotten too).
func _sx_clear(w: Dictionary) -> void:
	(w["sfx"] as Node).call("clear_played")
	w["seen"] = 0
	w["log"] = []
	w["step"] = 0.0
	w["last_ms"] = _gms()


func _sx_n(w: Dictionary, id: String) -> int:
	var n: int = 0
	for e in (w["log"] as Array):
		if e[0] == id:
			n += 1
	return n


## Game seconds of each play of `id`, in order.
func _sx_times(w: Dictionary, id: String) -> Array:
	var out: Array = []
	for e in (w["log"] as Array):
		if e[0] == id:
			out.append(float(e[1]) / 1000.0)
	return out


## Index in the log of the first play of `id`, -1 when it never played.
func _sx_idx(w: Dictionary, id: String) -> int:
	var entries: Array = w["log"]
	for i in entries.size():
		if entries[i][0] == id:
			return i
	return -1


func _sx_min_gap(id: String) -> float:
	var presets: Variant = cv("sfx_presets")
	if presets is Dictionary and (presets as Dictionary).has(id):
		return float(((presets as Dictionary)[id] as Dictionary).get("min_gap", 0.0))
	ck(false, "config sfx_presets has no entry '%s' (spec: one entry per id of item 1's table)" % id)
	return 0.0


## No two plays of `id` closer than its preset's min_gap (a second play inside it is dropped).
func _sx_gaps(w: Dictionary, id: String, label: String) -> void:
	var ts: Array = _sx_times(w, id)
	var gap: float = _sx_min_gap(id)
	for i in range(1, ts.size()):
		ck(float(ts[i]) - float(ts[i - 1]) >= gap - SX_CLOCK_TOL, "%s: two %s plays %.3f s apart, inside min_gap %.3f" % [label, id, float(ts[i]) - float(ts[i - 1]), gap])


## A real drag along the first three cells of a row uncaps them: uncap_pop plays at least once, never more than once per min_gap and never
## more often than a cell scraped; each cell landing plays bucket_land (min_gap too), after the first uncap_pop. The second drag (next row) matches.
# goal T3.1
func t_sfx_real_drag_over_three_cells_uncap_pops_gapped_and_cells_land_twice() -> void:
	_portrait()
	var z: Dictionary = await _zoom_open_main()
	if z.is_empty():
		_fin()
		return
	var m: Node = z["m"]
	var hc: Node = _nn(m, "Honeycomb")
	var sfx: Node = _nn(m, "SfxPlayer")
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	if hc == null or sfx == null or cam == null:
		_fin()
		return
	var w: Dictionary = _sx_watch(sfx)
	var scraped: Array = []
	hc.connect("cell_scraped", func(_c: Variant, _v: Variant, _p: Variant) -> void: scraped.append(_gms()))
	var all_rows: Array = fi.rows(hc, cam)
	# Only rows long enough for the drag: a short end row (2 cells) can never uncap SX_DRAG_CELLS.
	var rows: Array = all_rows.filter(func(r: Variant) -> bool: return (r as Array).size() >= SX_DRAG_CELLS)
	ck(rows.size() >= 2, "the frame has at least two rows of %d+ cells to drag over twice (%d of %d rows)" % [SX_DRAG_CELLS, rows.size(), all_rows.size()])
	var fly: float = float(cv("cell_fly_seconds"))
	for run in [1, 2]:
		var L: String = "run %d" % run
		if rows.size() < run:
			break
		scraped.clear()
		_sx_clear(w)
		await fi.drag_row((rows[run - 1] as Array).slice(0, SX_DRAG_CELLS))
		ck(scraped.size() >= SX_DRAG_CELLS, "%s step drag: the real drag uncapped %d cells (got %d)  diag: rows=%d row_cells=%d first_row_cells=%d scraped_at_ms=%s hc_cam=%s" % [L, SX_DRAG_CELLS, scraped.size(), rows.size(), (rows[run - 1] as Array).size(), (rows[0] as Array).size(), str(scraped), str(cam.global_position)])
		await _wait(fly + 0.5)
		var pops: int = _sx_n(w, "uncap_pop")
		ck(pops >= 1, "%s step drag: uncap_pop played at least once" % L)
		ck(pops <= scraped.size(), "%s step drag: no more uncap_pops (%d) than cells uncapped (%d)" % [L, pops, scraped.size()])
		_sx_gaps(w, "uncap_pop", L + " step drag")
		var lands: int = _sx_n(w, "bucket_land")
		ck(lands >= 1, "%s step land: bucket_land played when a cell landed" % L)
		ck(lands <= scraped.size(), "%s step land: no more bucket_lands (%d) than cells flown (%d)" % [L, lands, scraped.size()])
		_sx_gaps(w, "bucket_land", L + " step land")
		ck(_sx_idx(w, "uncap_pop") >= 0 and _sx_idx(w, "uncap_pop") < _sx_idx(w, "bucket_land"), "%s step order: the first uncap_pop comes before the first bucket_land" % L)
	_sx_unwatch(w)
	_fin()


## Bottling a jar adds lid_pop; the jar landing (truck bed or crate) adds jar_clink after it (min_gap kept). The second bottling matches the first.
# goal T3.1
func t_sfx_bottling_plays_lid_pop_then_jar_clink_on_landing_twice() -> void:
	_portrait()
	var spj: float = float(cv("bottling_seconds_per_jar"))
	var fly: float = float(cv("jar_fly_seconds"))
	var rig: Dictionary = await _bottling_rig(fly, spj)
	if rig.is_empty():
		_fin()
		return
	var c: Node = rig["c"]
	var sfx: Node = _nn(rig["m"], "SfxPlayer")
	if sfx == null:
		_fin()
		return
	var w: Dictionary = _sx_watch(sfx)
	var empty: int = _st(c, "EMPTY")
	var jars_n: int = int(floorf(_jars_of(_cpf()) + 0.000001))
	for run in [1, 2]:
		var L: String = "run %d" % run
		var bottled: Array = []
		var cb: Callable = func(n: Variant) -> void: bottled.append(int(n))
		c.connect("jar_bottled", cb)
		_sx_clear(w)
		await _crank_unaided(c)
		var done: bool = await _until(func() -> bool: return int(c.get("state")) == empty and bottled.size() > 0, (spj + 2.0 * fly) * float(maxi(jars_n, 1)) + 8.0)
		await _wait(fly + 0.8)
		c.disconnect("jar_bottled", cb)
		ck(done and bottled.size() >= 1, "%s step bottle: a jar was bottled" % L)
		var lids: int = _sx_n(w, "lid_pop")
		var clinks: int = _sx_n(w, "jar_clink")
		ck(lids >= 1 and lids <= bottled.size(), "%s step bottle: lid_pop played for the bottled jars (%d plays, %d bottled)" % [L, lids, bottled.size()])
		ck(clinks >= 1 and clinks <= bottled.size(), "%s step land: jar_clink played when the full jar landed (%d plays, %d bottled)" % [L, clinks, bottled.size()])
		ck(_sx_idx(w, "lid_pop") >= 0 and _sx_idx(w, "lid_pop") < _sx_idx(w, "jar_clink"), "%s step order: lid_pop comes before jar_clink" % L)
		_sx_gaps(w, "lid_pop", L + " step bottle")
		_sx_gaps(w, "jar_clink", L + " step land")
	_sx_unwatch(w)
	_fin()


## A real tap on Sell adds sale_coins once, truck_start, then truck_drive_off sfx_drive_off_delay later (+-0.1 s, plus one frame of sampling).
## The truck comes home and the second sale matches the first.
# goal T3.1
func t_sfx_sale_plays_coins_once_then_truck_start_then_drive_off_after_delay_twice() -> void:
	_portrait()
	var m: Node = await _mk_main()
	if m == null:
		_fin()
		return
	var p: Dictionary = _parts(m)
	var sfx: Node = _nn(m, "SfxPlayer")
	if p.is_empty() or sfx == null:
		_fin()
		return
	var e: Node = _eco()
	var tk: Node = p["Truck"]
	var delay: float = float(cv("sfx_drive_off_delay"))
	var w: Dictionary = _sx_watch(sfx)
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		var n: int = 0
		while not bool(tk.call("can_sell")) and n < 1000:
			tk.call("receive_jar")
			n += 1
		await _frames(4)
		var sell: Control = p["SellIcon"] as Control
		ck(bool(tk.call("can_sell")) and sell.is_visible_in_tree(), "%s step start: the truck is full and home, Sell shows" % L)
		_sx_clear(w)
		await fi.tap_at(sell.get_global_rect().get_center())
		await _wait(delay + 1.5)
		ck(bool(tk.get("away")), "%s step Sell: the truck left" % L)
		eq(_sx_n(w, "sale_coins"), 0, "%s step Sell: sale_coins does not play at the sale, only when the coins land (0.3.5 row 8)" % L)
		eq(_sx_n(w, "truck_start"), 1, "%s step Sell: truck_start played once" % L)
		eq(_sx_n(w, "truck_drive_off"), 1, "%s step Sell: truck_drive_off played once" % L)
		var a: int = _sx_idx(w, "truck_start")
		var b: int = _sx_idx(w, "truck_drive_off")
		ck(a >= 0 and b > a, "%s step order: truck_start comes before truck_drive_off" % L)
		var ts: Array = _sx_times(w, "truck_start")
		var td: Array = _sx_times(w, "truck_drive_off")
		if ts.size() == 1 and td.size() == 1:
			near(float(td[0]) - float(ts[0]), delay, 0.1 + float(w["step"]), "%s step delay: truck_drive_off comes sfx_drive_off_delay after truck_start" % L)
		await _pt_tap(p["SummaryOkButton"] as Control)
		ck(await _until(func() -> bool: return not bool(tk.get("away")), 120.0), "%s step home: the truck came back" % L)
		await _wait(float(cv("sale_coin_fly_seconds")) + 0.5)
		eq(_sx_n(w, "sale_coins"), 1, "%s step landing: sale_coins played once, after the return (row 8)" % L)
		eq(_sx_n(w, "truck_arrive"), 1, "%s step return: truck_arrive played once (row 9)" % L)
		var tra: Array = _sx_times(w, "truck_arrive")
		var scs: Array = _sx_times(w, "sale_coins")
		if tra.size() == 1 and scs.size() == 1:
			ck(float(tra[0]) < float(scs[0]), "%s step order: truck_arrive (return leg) comes before sale_coins (landing)" % L)
	_sx_unwatch(w)
	e.call("reset")
	_fin()


## 0.3.5 play-test rows 3, 8, 9 helper: a main whose truck is driven by hand (no _process), loaded full and sold. Returns {"m","tk","sfx","e","amount"}
## with the truck away (departure done), or {} when the farm is missing.
func _pr_sold_truck(m: Node) -> Dictionary:
	if m == null:
		return {}
	var p: Dictionary = _parts(m)
	var sfx: Node = _nn(m, "SfxPlayer")
	if p.is_empty() or sfx == null:
		return {}
	var tk: Node = p["Truck"]
	tk.set_process(false)
	var e: Node = _eco()
	e.call("reset")
	var n: int = 0
	while not bool(tk.call("can_sell")) and n < 1000:
		tk.call("receive_jar")
		n += 1
	await _frames(4)
	sfx.call("clear_played")   # run 2 must not see run 1's plays
	var amount: int = int(tk.call("sell"))
	var k: int = 0
	while not bool(tk.get("away")) and k < 200:
		tk.call("advance", 0.1)
		await _frames(1)
		k += 1
	return {"m": m, "tk": tk, "sfx": sfx, "e": e, "amount": amount}


## Row 3: Economy.money is unchanged at the Sell tap, the truck holds the amount and shows a coin stack on its bed while away (grows with the amount,
## capped by truck_coin_stack_max), and the money rises by the amount on the return, the stack hidden again. Twice.
func t_truck_sale_money_waits_for_return_with_coin_stack_on_bed_twice() -> void:
	var m: Node = await _mk_main()
	for run in [1, 2]:
		var L: String = "run %d" % run
		var r: Dictionary = await _pr_sold_truck(m)
		if r.is_empty():
			_fin()
			return
		var tk: Node = r["tk"]
		var e: Node = r["e"]
		var amount: int = int(r["amount"])
		ck(amount > 0, "%s step sale: the sale has an amount" % L)
		eq(int(e.get("money")), 0, "%s step away: money is unchanged while the truck is away" % L)
		eq(int(tk.get("held_money")), amount, "%s step away: the truck holds the sale amount" % L)
		var want: int = mini(maxi(ceili(float(amount) / float(maxi(int(cv("truck_coin_value")), 1))), 1), int(cv("truck_coin_stack_max")))
		var stack: Node = tk.find_child("CoinStack", true, false)
		ck(stack != null, "%s step away: the truck has a CoinStack" % L)
		if stack != null:
			eq(_coins_up(stack), 0, "%s step leaving: no coins while the truck leaves" % L)
			tk.set("trip_elapsed", float(tk.call("return_leg_start")) - 0.2)
			tk.call("advance", 0.05)
			eq(_coins_up(stack), 0, "%s step away: no coins before the return leg" % L)
			tk.call("advance", 0.3)
			eq(_coins_up(stack), want, "%s step return leg: the coin stack shows %d coin meshes for %d (capped)" % [L, want, amount])
		tk.set("trip_elapsed", float(tk.call("trip_seconds")) - 0.05)
		tk.call("advance", 0.1)
		ck(not bool(tk.get("away")), "%s step return: the truck is home" % L)
		eq(int(e.get("money")), amount, "%s step return: money rose by the held amount" % L)
		eq(int(tk.get("held_money")), 0, "%s step return: nothing is held any more" % L)
		if stack != null:
			var left: int = 0
			for c in stack.get_children():
				if (c as Node3D).visible:
					left += 1
			eq(left, 0, "%s step return: the coin stack is hidden again" % L)
		e.call("reset")
	_fin()


## 12/6 play-test: the sold jars stay on the bed for the drive out (they vanished as the summary closed) and give way to the coin stack on the return leg.
func t_truck_sold_jars_ride_out_on_the_bed_until_the_return_leg_twice() -> void:
	var m: Node = await _mk_main()
	for run in [1, 2]:
		var L: String = "run %d" % run
		var r: Dictionary = await _pr_sold_truck(m)
		if r.is_empty():
			_fin()
			return
		var tk: Node = r["tk"]
		var bed: Node = tk.find_child("BedJars", true, false)
		ck(bed != null, "%s: the truck has BedJars" % L)
		if bed == null:
			_fin()
			return
		ck(bool(tk.get("away")), "%s step leaving: the truck has left" % L)   # _pr_sold_truck advances until away
		var sold: int = int(tk.get("trip_jars"))
		ck(sold > 0, "%s step leaving: the trip carries the sold jars (%d)" % [L, sold])
		eq(_coins_up(bed), mini(sold, bed.get_child_count()), "%s step leaving: the sold jars are still on the bed" % L)
		tk.set("trip_elapsed", float(tk.call("return_leg_start")) - 0.2)
		tk.call("advance", 0.05)
		eq(_coins_up(bed), mini(sold, bed.get_child_count()), "%s step away: still on the bed before the return leg" % L)
		tk.call("advance", 0.3)
		eq(_coins_up(bed), 0, "%s step return leg: the bed is empty (the coin stack replaces the jars)" % L)
		tk.set("trip_elapsed", float(tk.call("trip_seconds")) - 0.05)
		tk.call("advance", 0.1)
		r["e"].call("reset")
	_fin()


## 12/6 play-test: the sale coins land on the coin icon (MoneyGlyph) left of the money, not on the number.
func t_sale_coins_fly_to_the_coin_icon_twice() -> void:
	_set_cfg("juice_enabled", true)
	var m: Node = await _mk_main()
	for run in [1, 2]:
		var L: String = "run %d" % run
		var r: Dictionary = await _pr_sold_truck(m)
		if r.is_empty():
			break
		var tk: Node = r["tk"]
		var icon: Control = _nn(m, "MoneyGlyph") as Control
		ck(icon != null, "%s: MoneyGlyph exists" % L)
		tk.set("trip_elapsed", float(tk.call("trip_seconds")) - 0.05)
		tk.call("advance", 0.1)
		var coin: Control = null
		var waited: float = 0.0
		while waited < 3.0:
			for c in m.find_children("SaleCoin*", "", true, false):
				if (c as Control).visible:
					coin = c as Control
			if coin != null:
				break
			await _frames(1)
			waited += 0.016
		ck(coin != null, "%s step return: a sale coin flies" % L)
		if coin != null and icon != null:
			var target: Vector2 = icon.get_global_rect().get_center()
			var last: Vector2 = coin.get_global_rect().get_center()
			var t: float = 0.0
			while coin.visible and t < 4.0:
				last = coin.get_global_rect().get_center()
				await _frames(1)
				t += 0.016
			ck(last.distance_to(target) <= 24.0, "%s step land: the coin's last spot %s is on the coin icon %s" % [L, last, target])
		r["e"].call("reset")
	_set_cfg("juice_enabled", false)
	_fin()


func _coins_up(stack: Node) -> int:
	var n: int = 0
	for c in stack.get_children():
		if (c as Node3D).visible:
			n += 1
	return n


## Row 16: truck_arrive starts faint and is louder near arrival (volume follows the return leg's progress). Twice.
func t_truck_arrive_volume_rises_over_the_return_leg_twice() -> void:
	var m: Node = await _mk_main()
	for run in [1, 2]:
		var L: String = "run %d" % run
		var r: Dictionary = await _pr_sold_truck(m)
		if r.is_empty():
			_fin()
			return
		var tk: Node = r["tk"]
		var sfx: Node = r["sfx"]
		tk.set("trip_elapsed", float(tk.call("return_leg_start")) - 0.05)
		tk.call("advance", 0.1)
		await _frames(2)
		var player: AudioStreamPlayer = sfx.get("_arrive_player") as AudioStreamPlayer
		ck(player != null, "%s step start: truck_arrive has a player" % L)
		if player != null:
			var early: float = player.volume_db
			tk.set("trip_elapsed", float(tk.call("trip_seconds")) - 0.1)
			await _frames(2)
			ck(player.volume_db > early + 10.0, "%s step near arrival: louder (%.1f dB) than at the start (%.1f dB)" % [L, player.volume_db, early])
		_eco().call("reset")
	_fin()


## Row 4: a coin glyph (CoinIcon) sits left of MoneyLabel in the same row, on its vertical span.
func t_money_counter_has_coin_icon_left_of_the_label_twice() -> void:
	var m: Node = await _mk_main()
	if m == null:
		_fin()
		return
	for run in [1, 2]:
		var L: String = "run %d" % run
		await _frames(4)
		var icon: Control = _nn(m, "MoneyGlyph") as Control
		var label: Control = _nn(m, "MoneyLabel") as Control
		ck(icon != null and label != null, "%s step find: MoneyGlyph and MoneyLabel exist" % L)
		if icon != null and label != null:
			var a: Rect2 = icon.get_global_rect()
			var b: Rect2 = label.get_global_rect()
			ck(icon.is_visible_in_tree(), "%s step shown: the coin icon is visible" % L)
			ck(a.end.x <= b.position.x + 0.5, "%s step order: the icon's right edge (%.1f) is left of the label's left edge (%.1f)" % [L, a.end.x, b.position.x])
			ck(a.position.y < b.end.y and a.end.y > b.position.y, "%s step row: the icon shares the label's row" % L)
	_fin()


## Row 8: sale_coins does not play at the sale; it plays once when the coins land after the truck returns. Twice.
func t_sale_coins_plays_on_landing_not_at_the_sale_twice() -> void:
	_set_cfg("juice_enabled", true)   # tests run juice off (test_base.gd:415), where no coins fly and the sound plays at once; this one needs the flight
	var m: Node = await _mk_main()
	for run in [1, 2]:
		var L: String = "run %d" % run
		var r: Dictionary = await _pr_sold_truck(m)
		if r.is_empty():
			_fin()
			return
		var tk: Node = r["tk"]
		var sfx: Node = r["sfx"]
		var played: Array = sfx.get("played")
		eq(played.count("sale_coins"), 0, "%s step sold: no sale_coins at the sale" % L)
		tk.set("trip_elapsed", float(tk.call("trip_seconds")) - 0.05)
		tk.call("advance", 0.1)
		await _frames(2)
		eq((sfx.get("played") as Array).count("sale_coins"), 0, "%s step return: not yet when the truck arrives (the coins are still flying)" % L)
		await _wait(float(cv("sale_coin_fly_seconds")) + 0.5)
		eq((sfx.get("played") as Array).count("sale_coins"), 1, "%s step landing: sale_coins played once as the coins landed" % L)
		_eco().call("reset")
	_fin()


## Row 9: truck_arrive plays once as the truck starts its return leg (not at the departure, not again on arrival). Twice.
func t_truck_arrive_plays_once_at_the_start_of_the_return_leg_twice() -> void:
	var m: Node = await _mk_main()
	for run in [1, 2]:
		var L: String = "run %d" % run
		var r: Dictionary = await _pr_sold_truck(m)
		if r.is_empty():
			_fin()
			return
		var tk: Node = r["tk"]
		var sfx: Node = r["sfx"]
		eq((sfx.get("played") as Array).count("truck_arrive"), 0, "%s step away: no truck_arrive at the departure" % L)
		tk.set("trip_elapsed", float(tk.call("return_leg_start")) - 0.2)
		tk.call("advance", 0.05)
		eq((sfx.get("played") as Array).count("truck_arrive"), 0, "%s step outbound: none before the return leg" % L)
		tk.call("advance", 0.3)
		eq((sfx.get("played") as Array).count("truck_arrive"), 1, "%s step return leg: truck_arrive played once" % L)
		tk.set("trip_elapsed", float(tk.call("trip_seconds")) - 0.05)
		tk.call("advance", 0.1)
		eq((sfx.get("played") as Array).count("truck_arrive"), 1, "%s step arrival: not played again" % L)
		_eco().call("reset")
	_fin()


## Row 12: buy_upgrade pitches up with the bought level (1 + sfx_upgrade_pitch_step x level, capped at sfx_upgrade_pitch_max). Twice.
func t_buy_upgrade_pitch_rises_with_level_and_caps_twice() -> void:
	var m: Node = await _mk_main()
	var sfx: Node = _nn(m, "SfxPlayer") if m != null else null
	if sfx == null:
		_fin()
		return
	for run in [1, 2]:
		var L: String = "run %d" % run
		var step: float = float(cv("sfx_upgrade_pitch_step"))
		var cap: float = float(cv("sfx_upgrade_pitch_max"))
		near(float(sfx.call("upgrade_pitch", 1)), 1.0 + step, 0.0001, "%s step formula: level 1 = 1 + step" % L)
		ck(float(sfx.call("upgrade_pitch", 3)) > float(sfx.call("upgrade_pitch", 1)), "%s step formula: level 3 pitches above level 1" % L)
		near(float(sfx.call("upgrade_pitch", 1000)), cap, 0.0001, "%s step cap: a huge level is capped at sfx_upgrade_pitch_max" % L)
		var e: Node = _eco()
		var pitches: Array = []
		for level in [1, int(ceil((cap - 1.0) / maxf(step, 0.0001))) + 2]:
			e.set("buying", true)
			e.emit_signal("upgrade_changed", "flight", level)
			e.set("buying", false)
			var best: float = 0.0
			for c in sfx.get_children():
				if c is AudioStreamPlayer and c.has_meta("sfx_id") and String(c.get_meta("sfx_id")) == "buy_upgrade":
					best = maxf(best, (c as AudioStreamPlayer).pitch_scale)
					(c as AudioStreamPlayer).set_meta("sfx_id", "read")   # read once: the next level's reading sees only its own player
			pitches.append(best)
		ck(float(pitches[0]) > 0.0 and float(pitches[1]) > float(pitches[0]) + 0.1, "%s step played: the high level sounds higher than level 1 (%s)" % [L, str(pitches)])
	_fin()


## A real tap on Buy in a Shop row adds buy_upgrade and not ui_tap; a level set the way the Dev panel sets it (Economy.set_level) adds neither.
# goal T3.1
func t_sfx_shop_buy_plays_buy_upgrade_not_ui_tap_and_dev_level_set_plays_neither_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	var sfx: Node = _nn(m, "SfxPlayer")
	if sfx == null:
		_fin()
		return
	var w: Dictionary = _sx_watch(sfx)
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		_cb_rich()
		ck(await _pt_open_shop(m), "%s step open: the Shop opens" % L)
		await _pt_tab(m, "Bees")
		var row: Control = m.find_child("Row_swarm", true, false) as Control
		var buy: Button = _row_buy(row) if row != null else null
		ck(buy != null and buy.is_visible_in_tree() and not buy.disabled, "%s step open: the swarm row has an enabled Buy" % L)
		if buy == null:
			continue
		var lvl: int = int(e.call("level", "swarm"))
		_sx_clear(w)
		await _pt_tap(buy)
		eq(int(e.call("level", "swarm")), lvl + 1, "%s step Buy: the level went up" % L)
		eq(_sx_n(w, "buy_upgrade"), 1, "%s step Buy: buy_upgrade played once" % L)
		eq(_sx_n(w, "ui_tap"), 0, "%s step Buy: ui_tap did not play for a Buy" % L)
		await _pt_close_shop(m)
		_sx_clear(w)
		e.call("set_level", "swarm", lvl + 2)
		await _frames(3)
		eq(_sx_n(w, "buy_upgrade"), 0, "%s step Dev: a level set from the Dev panel adds no buy_upgrade" % L)
		eq(_sx_n(w, "ui_tap"), 0, "%s step Dev: a level set from the Dev panel adds no ui_tap" % L)
	_sx_unwatch(w)
	e.call("reset")
	_fin()


## A real tap on the quick-buy bar's button adds buy_upgrade and not ui_tap (spec: "a Buy succeeds in the Shop, Tools or the quick-buy bar").
# goal T3.1
func t_sfx_quickbuy_press_plays_buy_upgrade_not_ui_tap_twice() -> void:
	var m: Node = await _qb_farm("en")
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	var sfx: Node = _nn(m, "SfxPlayer")
	if sfx == null:
		_fin()
		return
	var w: Dictionary = _sx_watch(sfx)
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		_cb_rich()
		ck(await _until(func() -> bool: return _qb_shown(m), 3.0), "%s step start: the quick-buy bar shows" % L)
		var btn: Control = _qb_btn(m) as Control
		if btn == null:
			continue
		var money0: int = int(e.get("money"))
		_sx_clear(w)
		await _pt_tap(btn)
		ck(int(e.get("money")) < money0, "%s step press: the quick-buy bought something" % L)
		eq(_sx_n(w, "buy_upgrade"), 1, "%s step press: buy_upgrade played once" % L)
		eq(_sx_n(w, "ui_tap"), 0, "%s step press: ui_tap did not play for a quick-buy" % L)
	_sx_unwatch(w)
	e.call("reset")
	_fin()


## Planting a patch (a real Buy on the plant row) adds patch_dig once, then patch_thump once, sfx_thump_after_dig later (+-0.1 s, plus one frame of sampling).
# goal T3.1
func t_sfx_planting_plays_patch_dig_then_patch_thump_after_delay_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	var slots: Node = _nn(m, "PatchSlots")
	var sfx: Node = _nn(m, "SfxPlayer")
	if slots == null or sfx == null:
		_fin()
		return
	var delay: float = float(cv("sfx_thump_after_dig"))
	var w: Dictionary = _sx_watch(sfx)
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		_cb_rich()
		ck(await _pt_open_shop(m), "%s step open: the Shop opens" % L)
		var before: int = int(slots.call("planted_count"))
		_sx_clear(w)
		ck(await _cb_buy_patch_in_shop(m), "%s step buy: a real tap on the plant row's Buy" % L)
		eq(int(slots.call("planted_count")), before + 1, "%s step buy: one more patch planted" % L)
		await _wait(delay + 1.0)
		eq(_sx_n(w, "patch_dig"), 1, "%s step plant: patch_dig played once" % L)
		eq(_sx_n(w, "patch_thump"), 1, "%s step plant: patch_thump played once" % L)
		var a: int = _sx_idx(w, "patch_dig")
		var b: int = _sx_idx(w, "patch_thump")
		ck(a >= 0 and b > a, "%s step order: patch_dig comes before patch_thump" % L)
		var td: Array = _sx_times(w, "patch_dig")
		var tt: Array = _sx_times(w, "patch_thump")
		if td.size() == 1 and tt.size() == 1:
			near(float(tt[0]) - float(td[0]), delay, 0.1 + float(w["step"]), "%s step delay: patch_thump comes sfx_thump_after_dig after patch_dig" % L)
		await _pt_close_shop(m)
	_sx_unwatch(w)
	e.call("reset")
	_fin()


## A new hint step adds hint_appear once; the same step staying up adds no more. Each launch starts the same way (twice).
# goal T3.1
func t_sfx_hint_appear_plays_once_per_new_step_twice() -> void:
	for run in [1, 2]:
		var L: String = "run %d" % run
		var m: Node = await _hi_launch()
		if m == null:
			_fin()
			return
		var sfx: Node = _nn(m, "SfxPlayer")
		if sfx == null:
			_fin()
			return
		var played: Array = sfx.get("played")
		ck(await _until(func() -> bool: return _hi_key() == "hint_habitat", 3.0), "%s step launch: the first step shows (got '%s')" % [L, _hi_key()])
		eq(played.count("hint_appear"), 1, "%s step first: the first step added hint_appear once" % L)
		sfx.call("clear_played")
		await _hi_dismiss_habitat()
		var is_new: Callable = func() -> bool:
			var k: String = _hi_key()
			return k != "" and k != "hint_habitat" and not k.begins_with("?")
		var moved: bool = await _until(is_new, 4.0)
		await _frames(2)
		ck(moved, "%s step next: a new step shows after the first is tapped (got '%s')" % [L, _hi_key()])
		eq(played.count("hint_appear"), 1, "%s step next: the new step added hint_appear once" % L)
		var key: String = _hi_key()
		await _wait(2.0)
		if _hi_key() == key:
			eq(played.count("hint_appear"), 1, "%s step stay: the same step staying up added no more" % L)
		_pt_drop(m)
		_hi_cache.clear()
	_fin()


## Opening the Shop adds panel_open, closing it panel_close, in that order and once each (real taps on ShopButton and Close). Twice.
# goal T3.1
func t_sfx_shop_open_close_plays_panel_open_then_panel_close_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var sfx: Node = _nn(m, "SfxPlayer")
	if sfx == null:
		_fin()
		return
	var w: Dictionary = _sx_watch(sfx)
	for run in [1, 2]:
		var L: String = "run %d" % run
		_sx_clear(w)
		ck(await _pt_open_shop(m), "%s step open: the Shop opens" % L)
		eq(_sx_n(w, "panel_open"), 1, "%s step open: panel_open played once" % L)
		eq(_sx_n(w, "panel_close"), 0, "%s step open: no panel_close yet" % L)
		await _pt_close_shop(m)
		ck(not _tl_sheet_open(), "%s step close: the Shop closed" % L)
		eq(_sx_n(w, "panel_open"), 1, "%s step close: still one panel_open" % L)
		eq(_sx_n(w, "panel_close"), 1, "%s step close: panel_close played once" % L)
		ck(_sx_idx(w, "panel_open") >= 0 and _sx_idx(w, "panel_open") < _sx_idx(w, "panel_close"), "%s step order: panel_open before panel_close" % L)
	_sx_unwatch(w)
	_fin()


## A real tap on the Settings gear adds ui_tap (once for the one press) and its sheet adds panel_open; the Close tap adds ui_tap and panel_close. Twice.
# goal T3.1
func t_sfx_settings_tap_plays_ui_tap_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var sfx: Node = _nn(m, "SfxPlayer")
	if sfx == null:
		_fin()
		return
	var w: Dictionary = _sx_watch(sfx)
	for run in [1, 2]:
		var L: String = "run %d" % run
		_sx_clear(w)
		ck(await _au_open(m), "%s step gear: Settings opens" % L)
		eq(_sx_n(w, "ui_tap"), 1, "%s step gear: the gear press played ui_tap once" % L)
		eq(_sx_n(w, "panel_open"), 1, "%s step gear: the Settings sheet played panel_open once" % L)
		await _au_close(m)
		eq(_sx_n(w, "ui_tap"), 2, "%s step Close: the Close press played ui_tap too" % L)
		eq(_sx_n(w, "panel_close"), 1, "%s step Close: panel_close played once" % L)
	_sx_unwatch(w)
	_fin()


## The victory overlay showing adds victory once; the real tap on its button closes it, and `thriving` again adds no second one. A new farm plays it again.
# goal T3.1
func t_sfx_victory_plays_once_per_farm_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var o: Node = _vic_overlay(m)
	var sfx: Node = _nn(m, "SfxPlayer")
	var btn: Button = o.find_child("VictoryButton", true, false) as Button if o != null else null
	if o == null or sfx == null or btn == null:
		ck(false, "VictoryOverlay with VictoryButton exists in main.tscn")
		_fin()
		return
	var delay: float = float(cv("victory_delay_seconds"))
	var w: Dictionary = _sx_watch(sfx)
	for run in [1, 2]:
		var L: String = "run %d" % run
		_sx_clear(w)
		_vic_thrive()
		ck(await _until(func() -> bool: return _vic_shown(o), delay * 3.0 + 2.0), "%s step show: the overlay shows" % L)
		await _frames(2)
		eq(_sx_n(w, "victory"), 1, "%s step show: victory played once" % L)
		await fi.tap_at(btn.get_global_rect().get_center())
		await _frames(3)
		e_thrive_again_once(o)
		await _wait(delay * 1.5 + 1.0)
		eq(_sx_n(w, "victory"), 1, "%s step once: no second victory for the same farm" % L)
		_eco().call("reset")
		await _frames(3)
	_sx_unwatch(w)
	_fin()
