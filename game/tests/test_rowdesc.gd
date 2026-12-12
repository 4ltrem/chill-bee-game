extends "res://tests/test_helpers_12.gd"

# Quinn: 0.3.3 item 12 (what each upgrade does, on its row: RowDesc and RowNote), written from game/specs/0.3.3-playtest-fixes.md item 12 before the code.
# A row's text is a look, not something that keeps running: no leave/come-back sequence beyond closing and opening the sheet; each test runs its look twice.
# Taps are real mouse events. Open questions (spec silent, no test): see the report.


## Every Shop row of every tab (the eight) has a non-empty RowDesc and RowNote in English and in French, shown, uncovered, 24 / 22 px; the French differs from the English.
# goal T12.1
func t_rowdesc_every_shop_row_has_desc_and_note_en_fr_twice() -> void:
	for run in [1, 2]:
		var texts: Dictionary = {}
		for lang in ["en", "fr"]:
			var L: String = "run %d %s" % [run, lang]
			_rd_distinct_cfg()
			var m: Node = await _qb_farm(lang)
			if m == null:
				_fin()
				return
			var visit: Callable = func(tab: String, r: Node) -> void:
				var row: Control = r as Control
				var id: String = _rd_row_id(row)
				eq(_rd_problems(row, "%s tab %s" % [L, tab]), [], "%s step tab %s: Row_%s has its description and note" % [L, tab, id])
				var d: Label = _rd_lab(row, "RowDesc")
				var n: Label = _rd_lab(row, "RowNote")
				texts[lang + id] = [d.text if d != null else "", n.text if n != null else ""]
			var count: int = await _rd_shop_rows(m, visit)
			eq(count, QB_IDS.size(), "%s step open: the Shop shows every row over its tabs" % L)
			await _pt_close_shop(m)
			_pt_drop(m)
		for id in QB_IDS:
			if texts.has("en" + id) and texts.has("fr" + id):
				ck(texts["en" + id][0] != texts["fr" + id][0], "run %d step French: the description of %s is translated (%s)" % [run, id, str(texts["fr" + id][0])])
				ck(texts["en" + id][1] != texts["fr" + id][1], "run %d step French: the note of %s is translated (%s)" % [run, id, str(texts["fr" + id][1])])
	_fin()


## The Tools sheet rows (Heated Fork at the first zoom; Gearing and Spigot Flow at the second stop) have RowDesc and RowNote in English and French. Twice (close, open again).
# goal T12.1
func t_rowdesc_tools_rows_have_desc_and_note_en_fr_twice() -> void:
	for lang in ["en", "fr"]:
		for second in [false, true]:
			var L: String = "%s %s" % [lang, "second stop" if second else "first zoom"]
			_rd_distinct_cfg()
			_pt_lang(lang)
			var s: Dictionary = {}
			if second:
				s = await _second_stop_with_capped()
			else:
				s = await _zoom_open_main()
			if s.is_empty():
				_fin()
				return
			for run in [1, 2]:
				var lab: String = "%s run %d" % [L, run]
				if second:
					await _wait(_zoom_settle())
				await _tl_open_check(s["m"], second, lab)
				for id in _tl_want_ids(second):
					var row: Control = root.find_child("Row_%s" % id, true, false) as Control
					ck(row != null, "%s step open: Row_%s exists" % [lab, id])
					if row != null:
						eq(_rd_problems(row, lab), [], "%s step open: Row_%s has its description and note" % [lab, id])
				await _tl_close_check(s["m"], s["p"], lab)
			_pt_drop(s["m"])
	_fin()


## Each note's number comes from the config: Worker Swarm at swarm_fill_bonus_per_level 0.2 reads "+20%", at 0.35 "+35%" (a new scene each); every other row shows its own config number
## (set to distinct values), in English and French; Auto-Sell's note carries no number.
# goal T12.1
func t_rownote_number_read_from_config_swarm_20_percent_and_every_row_twice() -> void:
	for run in [1, 2]:
		for swarm_value in [0.2, 0.35]:
			var pct: String = "+%d%%" % roundi(swarm_value * 100.0)
			for lang in ["en", "fr"]:
				var L: String = "run %d swarm %s %s" % [run, str(swarm_value), lang]
				_rd_distinct_cfg()
				_set_cfg("swarm_fill_bonus_per_level", swarm_value)
				var m: Node = await _qb_farm(lang)
				if m == null:
					_fin()
					return
				var visit: Callable = func(_tab: String, r: Node) -> void:
					var row: Control = r as Control
					var id: String = _rd_row_id(row)
					var n: Label = _rd_lab(row, "RowNote")
					if n == null:
						ck(false, "%s step note: Row_%s has no RowNote" % [L, id])
						return
					if id == "swarm":
						ck(n.text.replace(" ", "").replace(" ", "").replace(" ", "").find(pct) >= 0, "%s step swarm: the note reads '%s' (got '%s')" % [L, pct, n.text])
					elif id == "auto_sell":
						ck(n.text != "" and _cb_digits(n.text) < 0 and n.text.find("%") < 0, "%s step auto_sell: a note with no number (got '%s')" % [L, n.text])
					elif str(RD_CFG[id]) == "":
						# spec 0.4 items 1-3: "one-off machines": long_fork, motor and auto_scraper notes carry no config number
						ck(n.text != "", "%s step %s: a one-off machine's note is not empty" % [L, id])
					else:
						ck(n.text.find(str(_rd_number(id))) >= 0, "%s step %s: the note carries %d from %s (got '%s')" % [L, id, _rd_number(id), str(RD_CFG[id]), n.text])
				await _rd_shop_rows(m, visit)
				await _pt_close_shop(m)
				_pt_drop(m)
	_fin()


## A maxed row's note is hidden (its description and the rest of the row stay); at level 0 and one under max it shows. Every row, twice, English and French.
# goal T12.1
func t_rownote_hidden_at_max_level_shown_below_twice() -> void:
	for lang in ["en", "fr"]:
		_pt_lang(lang)
		var m: Node = await _qb_farm(lang)
		if m == null:
			_fin()
			return
		var e: Node = _eco()
		for run in [1, 2]:
			var L: String = "%s run %d" % [lang, run]
			e.call("reset")
			await _frames(3)
			ck(await _pt_open_shop(m), "%s step open: the sheet opens" % L)
			for key in _SHOP_TAB_IDS.keys():
				await _pt_tab(m, key)
				for row in _shop_rows(m):
					var id: String = _rd_row_id(row)
					var mx: int = _qb_max(id)
					var n: Label = _rd_lab(row, "RowNote")
					var d: Label = _rd_lab(row, "RowDesc")
					if n == null or d == null:
						ck(false, "%s tab %s: Row_%s has RowDesc and RowNote" % [L, key, id])
						continue
					for lvl in [0, mx - 1, mx]:
						if lvl < 0:
							continue
						e.call("set_level", id, lvl)
						await _frames(3)
						if lvl >= mx:
							ck(not n.is_visible_in_tree(), "%s step %s level %d (max): the note is hidden" % [L, id, lvl])
							ck(d.is_visible_in_tree() and d.text != "", "%s step %s level %d (max): the description still shows" % [L, id, lvl])
						else:
							eq(_rd_problems(row, "%s %s level %d" % [L, key, lvl]), [], "%s step %s level %d (below max): note and description show" % [L, id, lvl])
					e.call("set_level", id, 0)
					await _frames(2)
			await _pt_tab(m, "Bees")
			await _pt_close_shop(m)
		e.call("reset")
		_pt_drop(m)
	_fin()


## At 720 x 1280, with every row carrying its description and note: no row overlaps another, every row of each tab is whole on screen, the Hive tab shows its five;
## the same with every row maxed (notes hidden). Twice.
# goal T12.1
func t_rowdesc_rows_no_overlap_every_tab_on_screen_hive_five_at_720_twice() -> void:
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	var vp: Rect2 = _vp()
	eq(vp.size, Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")), float(ProjectSettings.get_setting("display/window/size/viewport_height"))), "step start: the test screen is the project's size")
	var e: Node = _eco()
	for run in [1, 2]:
		for maxed in [false, true]:
			var L: String = "run %d %s" % [run, "all maxed" if maxed else "level 0"]
			e.call("reset")
			if maxed:
				for id in QB_IDS:
					e.call("set_level", id, _qb_max(id))
			await _frames(3)
			ck(await _pt_open_shop(m), "%s step open: the sheet opens" % L)
			for key in _SHOP_TAB_IDS.keys():
				await _pt_tab(m, key)
				var rows: Array = _shop_rows(m)
				eq(rows.size(), (_SHOP_TAB_IDS[key] as Array).size(), "%s step tab %s: the tab holds its rows" % [L, key])
				eq(_pv_layout_problems(rows, "%s tab %s" % [L, key]), [], "%s step tab %s: rows apart and whole on screen" % [L, key])
				for row in rows:
					var d: Label = _rd_lab(row, "RowDesc")
					ck(d != null and vp.encloses(d.get_global_rect()), "%s step tab %s: the description of %s is on screen" % [L, key, str(row.name)])
					var n: Label = _rd_lab(row, "RowNote")
					if n != null and n.is_visible_in_tree():
						ck(vp.encloses(n.get_global_rect()), "%s step tab %s: the note of %s is on screen" % [L, key, str(row.name)])
			await _pt_tab(m, "Bees")
			await _pt_close_shop(m)
	e.call("reset")
	_fin()


## A language switch with the Shop open updates every row's description and note at once (to the translation of its key), both ways. Twice.
# goal T12.1
func t_rowdesc_language_switch_updates_open_shop_rows_twice() -> void:
	_rd_distinct_cfg()
	var m: Node = await _qb_farm("en")
	if m == null:
		_fin()
		return
	ck(await _pt_open_shop(m), "step open: the sheet opens")
	for run in [1, 2]:
		var seen: Dictionary = {}
		for lang in ["fr", "en", "fr", "en"]:
			_pt_lang(lang)
			await _frames(3)
			for key in _SHOP_TAB_IDS.keys():
				await _pt_tab(m, key)
				for row in _shop_rows(m):
					var id: String = _rd_row_id(row)
					var d: Label = _rd_lab(row, "RowDesc")
					var n: Label = _rd_lab(row, "RowNote")
					if d == null or n == null:
						ck(false, "run %d %s: Row_%s has RowDesc and RowNote" % [run, lang, id])
						continue
					ck(n.text != "" and d.text != "" and n.text.find("%d") < 0 and not d.text.begins_with("shop_desc_"), "run %d step %s: the row %s reads texts (got '%s' / '%s')" % [run, lang, id, d.text, n.text])
					if seen.has(id) and seen[id][0] != lang:
						ck(seen[id][1] != n.text, "run %d step %s: the note of %s changed with the language" % [run, lang, id])
						ck(seen[id][2] != d.text, "run %d step %s: the description of %s changed with the language" % [run, lang, id])
					seen[id] = [lang, n.text, d.text]
	await _pt_tab(m, "Bees")
	await _pt_close_shop(m)
	_fin()
