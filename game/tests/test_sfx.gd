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
		eq(_sx_n(w, "sale_coins"), 1, "%s step Sell: sale_coins played once" % L)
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
	_sx_unwatch(w)
	e.call("reset")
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
