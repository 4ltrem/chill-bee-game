extends "res://tests/test_rowdesc.gd"

# Quinn: the three 0.3.2 test lines that never got a 0.3.2 test (0.3.3 item 22): T10.1 (the Shop's Close has no text and its X draws inside it),
# T11.1 (no spinning with the lid off, after bottling with a pile) and T14.1 (every Shop row whose PNG exists shows it in its PreviewTile).
# Taps and holds are real mouse events pushed into the viewport; the model's own calls (begin_crank, tap, set_holding) are the Spin tap of spec item 11.
const LL_LID_SECONDS: float = 6.0   # lid lift and drop seconds for T11.1 only: the lid-off window then lasts about 12 s of game time
# Nothing here is a literal size or count: the bucket from the config, the viewport from the scene, the tabs and rows from the Shop.


## Open the Shop with a real tap, read ShopCloseButton, close it with a real tap on it. Twice.
## 0.3.2 item 10: "the button has no text: it shows an X drawn from two crossed ink strokes, centred in its 120 x 120 touch rect, and still closes the sheet".
# goal 0.3.2 T10.1
func t_shop_close_button_has_no_text_and_its_x_draws_inside_it_twice() -> void:
	for run in [1, 2]:
		var m: Node = await _pt_farm()
		if m == null:
			_fin()
			return
		var L: String = "run %d" % run
		ck(await _pt_open_shop(m), "%s step open: the Shop opened with a real tap" % L)
		var cb: Button = _nn(m, "ShopCloseButton") as Button
		ck(cb != null, "%s step open: ShopCloseButton exists" % L)
		if cb == null:
			_pt_drop(m)
			_fin()
			return
		eq(cb.text, "", "%s step text: the Close button has no text (a glyph drew as a box)" % L)
		var rect: Rect2 = cb.get_global_rect()
		var strokes: Array = []
		for n in cb.find_children("*", "Line2D", true, false):
			if (n as Line2D).is_visible_in_tree() and (n as Line2D).points.size() >= 2:
				strokes.append(n)
		ck(strokes.size() >= 2, "%s step strokes: at least two visible strokes draw the X (%d)" % [L, strokes.size()])
		var lo := Vector2(1.0e9, 1.0e9)
		var hi := Vector2(-1.0e9, -1.0e9)
		for s in strokes:
			var l2: Line2D = s
			var xf: Transform2D = l2.get_global_transform()
			var half: float = l2.width * 0.5 * xf.get_scale().x
			for pt in l2.points:
				var g: Vector2 = xf * pt
				ck(rect.grow(0.5).has_point(g - Vector2(half, half)) and rect.grow(0.5).has_point(g + Vector2(half, half)),
						"%s step inside: a stroke point %s with its half width %.1f is inside the button %s" % [L, str(g), half, str(rect)])
				lo = Vector2(minf(lo.x, g.x), minf(lo.y, g.y))
				hi = Vector2(maxf(hi.x, g.x), maxf(hi.y, g.y))
		if strokes.size() >= 2:
			ck(((lo + hi) * 0.5).distance_to(rect.get_center()) < 1.0, "%s step centred: the X is centred in the touch rect (X centre %s, rect centre %s)" % [L, str((lo + hi) * 0.5), str(rect.get_center())])
		await _pt_tap(cb)
		ck(not _tl_sheet_open(), "%s step close: a real tap on the Close button closes the sheet" % L)
		_pt_drop(m)
	_fin()


## A full bucket and a pile of the same size, bottled out: the pile loads into the empty bucket and the lid drops (FULL, lid not yet on). In that window a crank
## tap, a hold (real input) and a Spin (begin_crank) count no turn and start no spin; once the lid has landed the queued Spin starts and the next turn counts. Twice.
# goal 0.3.2 T11.1
func t_after_bottling_with_pile_spin_crank_tap_and_hold_do_nothing_until_lid_is_on_twice() -> void:
	for run in [1, 2]:
		var L: String = "run %d" % run
		# a long lid (restored by the teardown) so the lid-off window outlasts the frames the real input takes at any --time-scale
		_set_cfg("lid_lift_seconds", LL_LID_SECONDS)
		_set_cfg("lid_drop_seconds", LL_LID_SECONDS)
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
		var cap: int = _bucket_cells()
		_load_bucket(cen, cap)
		_land_lid(cen)
		pile.call("add", cap, _jars_of(cap))   # a pile as big as the bucket: the reload fills it and the lid drops again
		cen.call("begin_crank")
		eq(cen.get("state"), _st(cen, "CRANKING"), "%s step start: the first load cranks once its lid is on" % L)
		cen.set("crank_enabled", true)   # the crank counts turns at the farm view in this test; main re-sets it each frame, none passes before the turns are sent
		_crank_done(cen)
		ck(int(cen.get("state")) != _st(cen, "CRANKING"), "%s step crank: the first load was cranked out (state %s, turns %s)" % [L, str(cen.get("state")), str(cen.get("turns_counted"))])
		eq(pile.get("cells"), cap, "%s step pile: the pile holds its cells before bottling ends" % L)
		# not _bottle_out: with a pile the bucket reloads at once (never EMPTY), so that helper would keep advancing and drain the lid's landing clock
		var done_args: Array = []
		cen.connect("bottling_done", func(j: Variant) -> void: done_args.append(int(j)))
		_begin_bottling(cen)
		var t_end: float = float(cv("bottling_seconds_per_jar")) * (float(cen.get("jars")) + 4.0) + 5.0
		var t_now: float = 0.0
		while done_args.is_empty() and t_now < t_end:
			cen.call("advance", 0.05)
			t_now += 0.05
		var bt: Dictionary = {"done": done_args}
		eq((bt["done"] as Array).size(), 1, "%s step bottle: bottling_done fired once" % L)
		var diag: String = "state %s, lid_open %s, lid_on_left %s, pile %s, lid_motion null %s, in tree %s, lift %s drop %s fly %s, cells %s" % [str(cen.get("state")), str(cen.get("lid_open")), str(cen.get("_lid_on_left")), str(pile.get("cells")),
				str(cen.get("_lid_motion") == null), str((cen as Node).is_inside_tree()), str(cv("lid_lift_seconds")), str(cv("lid_drop_seconds")), str(cv("cell_fly_seconds")), str(cen.get("cells"))]
		eq(cen.get("state"), _st(cen, "FULL"), "%s step reload: bottling ended and the pile filled the bucket (FULL; %s)" % [L, diag])
		ck(not bool(cen.call("lid_is_on")), "%s step reload: the lid is not on yet, it is still dropping (%s)" % [L, diag])
		ck(float(cen.get("_lid_on_left")) > 0.0, "%s step reload: the lid has time left to land (%s)" % [L, diag])
		eq(pile.get("cells"), 0, "%s step reload: the pile went into the bucket" % L)
		# real input in the window: a crank tap, then a hold
		var turns0: int = int(cen.get("turns_counted"))   # the first load's turns stay in the counter until the next begin_crank resets it
		var spot: Vector2 = fi.free_spot(m)
		await fi.click_at(spot)
		fi.mouse_button(spot, true)
		await _frames(4)
		fi.mouse_button(spot, false)
		await _frames(2)
		ck(not bool(cen.call("lid_is_on")), "%s step window: the lid is still not on after the real input (the window is longer than the input)" % L)
		eq(cen.get("turns_counted"), turns0, "%s step tap and hold: no turn counted with the lid off" % L)
		eq(cen.get("holding"), false, "%s step hold: the hold did not take with the lid off" % L)
		near(float(cen.get("spin_speed")), 0.0, "%s step barrel: the barrel did not spin with the lid off" % L, 0.0001)
		# the model's own calls, the Spin tap of the spec
		cen.call("begin_crank")
		eq(cen.get("state"), _st(cen, "FULL"), "%s step Spin: a Spin tap with the lid off does not start the crank" % L)
		eq(cen.call("tap"), false, "%s step crank tap: tap() counts no turn with the lid off" % L)
		cen.call("set_holding", true)
		eq(cen.get("holding"), false, "%s step hold call: set_holding(true) does nothing with the lid off" % L)
		eq(cen.get("turns_counted"), turns0, "%s step window end: still no turn counted" % L)
		# the lid lands: the queued Spin starts and the next turn counts
		_land_lid(cen)
		ck(bool(cen.call("lid_is_on")), "%s step landed: the lid is on" % L)
		eq(cen.get("state"), _st(cen, "CRANKING"), "%s step landed: the queued Spin starts the crank" % L)
		cen.call("advance", _tap_gap())
		eq(cen.call("tap"), true, "%s step turn: a crank tap counts once the lid is on" % L)
		eq(cen.get("turns_counted"), 1, "%s step turn: one turn counted" % L)
		cen.call("set_holding", true)
		eq(cen.get("holding"), true, "%s step hold: a hold takes once the lid is on" % L)
		cen.call("set_holding", false)
		_pt_drop(m)
	_fin()


## Every Shop row of every tab whose PNG exists (<id>.png or <id>_<level>.png) shows a visible PreviewTile with that picture (same resource or same pixels). Twice.
## At least one row has a PNG, so the test cannot pass on an empty set.
# goal 0.3.2 T14.1
func t_every_shop_row_with_a_png_shows_it_in_its_preview_tile_twice() -> void:
	for run in [1, 2]:
		var m: Node = await _pt_farm()
		if m == null:
			_fin()
			return
		var L: String = "run %d" % run
		ck(await _pt_open_shop(m), "%s step open: the Shop opened with a real tap" % L)
		var with_png: int = 0
		for key in _SHOP_TAB_IDS.keys():
			await _pt_tab(m, key)
			for row in _shop_rows(m):
				var id: String = String(row.name).trim_prefix("Row_")
				var files: Array = [RC_ICONS + id + ".png"]
				for lv in range(1, 10):
					files.append(RC_ICONS + "%s_%d.png" % [id, lv])
				var existing: Array = files.filter(func(f: String) -> bool: return ResourceLoader.exists(f))
				if existing.is_empty():
					continue
				with_png += 1
				var tile: Control = _pv_tile(row)
				ck(tile != null and tile.is_visible_in_tree(), "%s step tab %s: Row_%s has a visible PreviewTile" % [L, key, id])
				if tile == null or not tile.is_visible_in_tree():
					continue
				var shows: bool = false
				for f in existing:
					if _rc_tile_shows(tile, f):
						shows = true
						break
				ck(shows, "%s step tab %s: Row_%s shows one of its PNGs %s" % [L, key, id, str(existing.map(func(f: String) -> String: return f.get_file()))])
		ck(with_png > 0, "%s step count: at least one Shop row has a PNG (%d)" % [L, with_png])
		await _pt_tab(m, "Bees")
		await _pt_close_shop(m)
		_pt_drop(m)
	_fin()
