extends "res://tests/test_reach.gd"

# Quinn: shared steps of the 0.3.3 item 12 tests (RowDesc / RowNote on every Shop and Tools row), written from
# game/specs/0.3.3-playtest-fixes.md item 12 before the code. Numbers come from the config; the config is given distinct values
# before the scene is made so a number written into the text (or a stale default) cannot pass.

const RD_NOTE_PX: int = 22   # spec: note text 22 px
const RD_DESC_PX: int = 24   # spec: description 24 px
## The config value behind each row's note ("" = no number: Auto-Sell).
const RD_CFG: Dictionary = {
	"swarm": "swarm_fill_bonus_per_level", "flight": "flight_speed_bonus_per_level", "heated_fork": "heated_fork_radius_bonus_per_level",
	"deep_frame": "deep_frame_jars_per_level",   # spec 0.4 item 5: whole jars per level, not a fraction
	"overflow_storage": "overflow_storage_hives_per_level",   # spec 0.4 item 9: 0.5 hive per level (shown as a percent here: the note's wording is not in the spec)
	"artisanal": "artisanal_value_per_level",   # spec 0.4 item 7: dollars per jar per level (note "+$2.50 per jar")
	"gearing": "gearing_cut_per_level", "spigot_flow": "spigot_jars_at_once", "faster_delivery": "faster_delivery_trip_cut_per_level",
	"auto_sell": "", "plant_patch": "habitat_health_per_patch",
	"long_fork": "", "motor": "", "auto_scraper": "",   # spec 0.4 items 1-3: one-off machines, the note has no number
}


## Distinct percentages (and a Health step) in the config, set before the scene is made (_cleanup restores them).
func _rd_distinct_cfg() -> void:
	var v: float = 0.21
	for id in QB_IDS:
		var k: String = str(RD_CFG[id])
		if k == "" or id == "spigot_flow":   # spec 0.3.6 item 6: the Spigot note shows the jars at once the next level gives, from an array, not a percent
			continue
		if id == "plant_patch":
			_set_cfg(k, 7)
		elif id == "deep_frame":
			_set_cfg(k, 2)   # int jars per level
		elif id == "artisanal":
			_set_cfg(k, 3.0)   # dollars per jar per level: the note reads "+$3.00 per jar"
		else:
			_set_cfg(k, v)
			v += 0.03


## The number the note must show for a row, from the config now: percent for the fractions, the Health step for the patch; -1 for Auto-Sell.
func _rd_number(id: String) -> int:
	var k: String = str(RD_CFG[id])
	if k == "":
		return -1
	if id == "plant_patch" or id == "deep_frame" or id == "artisanal":
		return int(cv(k))
	if id == "spigot_flow":   # spec 0.3.6 item 6: shop_note_spigot "%d jars at once", the jars at once the next level gives
		var jars: Array = cv(k)
		return int(jars[mini(int(_eco().call("level", id)) + 1, jars.size() - 1)])
	return roundi(float(cv(k)) * 100.0)


func _rd_row_id(row: Node) -> String:
	return str(row.name).trim_prefix("Row_")


func _rd_lab(row: Node, node_name: String) -> Label:
	return row.find_child(node_name, true, false) as Label


## What is wrong with a row's RowDesc and RowNote now: present, text, no raw key or format code, seen (not covered), sizes; the note hidden at max level.
func _rd_problems(row: Control, what: String) -> Array:
	var out: Array = []
	var id: String = _rd_row_id(row)
	var d: Label = _rd_lab(row, "RowDesc")
	var n: Label = _rd_lab(row, "RowNote")
	if d == null or n == null:
		return ["%s: Row_%s has no %s" % [what, id, "RowDesc" if d == null else "RowNote"]]
	var maxed: bool = int(_eco().call("level", id)) >= _qb_max(id)
	for pair in [[d, "RowDesc", "shop_desc_", RD_DESC_PX], [n, "RowNote", "shop_note_", RD_NOTE_PX]]:
		var l: Label = pair[0] as Label
		var nm: String = str(pair[1])
		if nm == "RowNote" and maxed:
			continue
		if l.text.strip_edges() == "":
			out.append("%s: %s of %s is empty" % [what, nm, id])
		if l.text.begins_with(str(pair[2])) or l.text.find("%d") >= 0 or l.text.find("%s") >= 0 or l.text.find("%%") >= 0:
			out.append("%s: %s of %s shows a raw key or format code ('%s')" % [what, nm, id, l.text])
		if not l.is_visible_in_tree():
			var chain: String = ""
			var p: Node = l
			while p != null and p is CanvasItem:
				chain += "%s=%s " % [p.name, str((p as CanvasItem).visible)]
				p = p.get_parent()
			out.append("%s: %s of %s does not show (diag: own visible %s, text '%s', rect %s, chain %s)" % [what, nm, id, str(l.visible), l.text, str(l.get_global_rect()), chain])
		else:
			var cov: Array = _pt_covers(l, l.get_global_rect().get_center())
			if not cov.is_empty():
				out.append("%s: %s of %s is covered by %s" % [what, nm, id, str(cov)])
		if l.get_theme_font_size("font_size") != int(pair[3]):
			out.append("%s: %s of %s is %d px, wants %d" % [what, nm, id, l.get_theme_font_size("font_size"), int(pair[3])])
		if not row.get_global_rect().encloses(l.get_global_rect()):
			out.append("%s: %s of %s leaves its row %s" % [what, nm, id, str(row.get_global_rect())])
	if d.is_visible_in_tree() and n.is_visible_in_tree() and d.get_global_rect().intersects(n.get_global_rect()):
		out.append("%s: RowDesc and RowNote of %s overlap" % [what, id])
	return out


## Open the Shop by a real tap and visit every tab; `visit.call(tab_key, row)` runs for each row while its own tab is shown (rows of other tabs are hidden).
## Returns the number of rows visited. The sheet stays open on the last tab (Habitat).
func _rd_shop_rows(m: Node, visit: Callable) -> int:
	var count: int = 0
	if not await _pt_open_shop(m):
		return count
	for key in _SHOP_TAB_IDS.keys():
		await _pt_tab(m, key)
		for row in _shop_rows(m):
			visit.call(key, row)
			count += 1
	return count
