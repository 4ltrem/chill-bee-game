extends "res://tests/test_helpers_9.gd"

# Quinn: 0.3.2 item 7 (a preview on every upgrade row), written from game/specs/0.3.2-tests-and-quick-buy.md item 7 before the code.
# What a tile shows (the model) is the snapshot icons' line, not here. A tile is not interactive and nothing in it keeps running: no
# leave/come-back sequence; each test runs its look twice (open, close, open again). Taps are real mouse events.


## Shop, shop_layout 1: every row of every tab has a PreviewTile at its left, inside the row, 144 px, in the Build board style, not covered. Twice.
# goal T7.1
func t_preview_every_shop_row_has_tile_at_left_in_build_style_twice() -> void:
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	for run in [1, 2]:
		ck(await _pt_open_shop(m), "run %d step open: a real tap on ShopButton opens the sheet" % run)
		var seen: int = 0
		for key in _SHOP_TAB_IDS.keys():
			await _pt_tab(m, key)
			var rows: Array = _shop_rows(m)
			eq(rows.size(), (_SHOP_TAB_IDS[key] as Array).size(), "run %d step tab %s: the tab holds its rows" % [run, key])
			for row in rows:
				seen += 1
				eq(_pv_row_problems(row as Control, "run %d %s %s" % [run, key, str(row.name)]), [], "run %d step tab %s: %s has its tile" % [run, key, str(row.name)])
		eq(seen, QB_IDS.size(), "run %d step end: every one of the eight rows was checked" % run)
		await _pt_tab(m, "Bees")
		await _pt_close_shop(m)
	_fin()


## Shop: no row overlaps another and every row of every tab is whole on screen at 720 x 1280; the Hive tab shows its five. Twice.
# goal T7.1
func t_preview_shop_rows_no_overlap_every_tab_on_screen_hive_five_twice() -> void:
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	var vp: Rect2 = _vp()
	eq(vp.size, Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")), float(ProjectSettings.get_setting("display/window/size/viewport_height"))), "step start: the test screen is the project's size")
	for run in [1, 2]:
		ck(await _pt_open_shop(m), "run %d step open: the sheet opens" % run)
		for key in _SHOP_TAB_IDS.keys():
			await _pt_tab(m, key)
			var rows: Array = _shop_rows(m)
			eq(_pv_layout_problems(rows, "run %d tab %s" % [run, key]), [], "run %d step tab %s: rows apart and on screen" % [run, key])
			if key == "Hive":
				eq(rows.size(), (_SHOP_TAB_IDS["Hive"] as Array).size(), "run %d step tab Hive: all its rows show" % run)
		await _pt_tab(m, "Bees")
		await _pt_close_shop(m)
	_fin()


## Tools sheet, first zoom: the Heated Fork row has its tile, rows apart and on screen. Twice (close and open again).
# goal T7.1
func t_preview_tools_first_zoom_row_has_tile_twice() -> void:
	_portrait()
	var z: Dictionary = await _zoom_open_main()
	if z.is_empty():
		_fin()
		return
	var m: Node = z["m"]
	for run in [1, 2]:
		var lab: String = "run %d" % run
		await _tl_open_check(m, false, lab)
		var rows: Array = []
		for id in _tl_want_ids(false):
			rows.append(root.find_child("Row_%s" % id, true, false))
			eq(_pv_row_problems(rows[rows.size() - 1] as Control, "%s Row_%s" % [lab, id]), [], "%s step open: Row_%s has its tile" % [lab, id])
		eq(_pv_layout_problems(rows, lab), [], "%s step open: rows apart and on screen" % lab)
		await _tl_close_check(m, z["p"], lab)
	_fin()


## Tools sheet, second stop: the Gearing and Spigot Flow rows have their tiles, rows apart and on screen. Twice.
# goal T7.1
func t_preview_tools_second_stop_rows_have_tiles_twice() -> void:
	_portrait()
	var s: Dictionary = await _second_stop_with_capped()
	if s.is_empty():
		_fin()
		return
	var m: Node = s["m"]
	for run in [1, 2]:
		var lab: String = "run %d" % run
		await _wait(_zoom_settle())
		await _tl_open_check(m, true, lab)
		var rows: Array = []
		for id in _tl_want_ids(true):
			rows.append(root.find_child("Row_%s" % id, true, false))
			eq(_pv_row_problems(rows[rows.size() - 1] as Control, "%s Row_%s" % [lab, id]), [], "%s step open: Row_%s has its tile" % [lab, id])
		eq(_pv_layout_problems(rows, lab), [], "%s step open: rows apart and on screen" % lab)
		await _tl_close_check(m, s["p"], lab)
	_fin()


## The quick-buy bar has a PreviewTile at the bar's height, inside the bar, uncovered, showing the picture of the row it offers (the Shop row's tile), as every
## purchase moves the choice. Twice, from a new farm.
# goal T7.1
func t_preview_quickbuy_bar_shows_next_rows_preview_at_bar_height_twice() -> void:
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	for run in [1, 2]:
		e.call("reset")
		await _frames(3)
		_qb_money(1000000000)
		var png_steps: int = 0
		# Flight still has no PNG (spec item 14: no tile); Swarm has swarm_1..10.png since 0.3.6 item 8 ("The Shop row and the QuickBuy bar then show the icon of the level Buy gives"). Run until 3 rows with a picture were checked, capped
		var max_taps: int = QB_IDS.size() * 50
		for i in max_taps:
			var L: String = "run %d buy %d" % [run, i + 1]
			await _frames(3)
			if png_steps >= 3 and not _qb_shown(m):
				break
			var n: String = _qb_next()
			var bar: Control = _qb_bar(m)
			var tile: Control = _pv_tile(bar)
			ck(_qb_shown(m) and tile != null, "%s step before: the bar shows and has a PreviewTile (next=%s)" % [L, n])
			if tile == null or not _qb_shown(m):
				break
			if not _pv_has_png(m.find_child("Row_" + n, true, false)):
				# spec item 14: "a row without [a PNG] shows no tile (no white square)"; the bar's tile follows its row
				ck(not tile.is_visible_in_tree(), "%s step before: %s has no PNG, so the bar shows no tile" % [L, n])
				await _pt_tap(_qb_btn(m))
				continue
			png_steps += 1
			ck(tile.is_visible_in_tree(), "%s step before: the bar's tile shows" % L)
			var tr: Rect2 = tile.get_global_rect()
			var br: Rect2 = bar.get_global_rect()
			ck(br.grow(0.5).encloses(tr), "%s step before: the tile %s is inside the bar %s" % [L, str(tr), str(br)])
			var row_c: Control = bar.find_child("QuickBuyRow", true, false) as Control   # 0.3.5: the title line sits above the row, so the tile fills the row, not the bar
			near(tr.size.y, row_c.get_global_rect().size.y if row_c != null else br.size.y, 8.0, "%s step before: the tile is the row's height" % L)
			eq(_pt_covers(tile, tr.get_center()), [], "%s step before: nothing draws over the tile (seen)" % L)
			eq(_pv_tile(m.find_child("Row_" + n, true, false)) != null, true, "%s step before: the Shop row of %s has a tile to compare" % [L, n])
			var want: PackedByteArray = _pv_bytes(_pv_tile(m.find_child("Row_" + n, true, false)))
			ck(not want.is_empty() and _pv_bytes(tile) == want, "%s step before: the bar shows the picture of the %s row" % [L, n])
			await _pt_tap(_qb_btn(m))
			if png_steps >= 3:
				break
		ck(png_steps >= 3, "run %d step end: the bar was checked on at least 3 rows with a picture (got %d)" % [run, png_steps])
		await _frames(3)
	e.call("reset")
	_fin()
