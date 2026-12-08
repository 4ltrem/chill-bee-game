extends "res://tests/test_confetti.gd"

# Quinn: shared steps of the 0.3.6 item 11 tests (the patch number on the Plant patch tile), written from
# game/specs/0.3.6-after-final-polish.md item 11 before the code. The spec names no node for the number: it is the first Label below the PreviewTile.
# Expected numbers come from the config (patch_slots) and the Economy's owned level; sizes from PV_TILE_PX (spec item 7) and the palette from STYLE_GUIDE.md.


func _pn_label(tile: Control) -> Label:
	if tile == null:
		return null
	var named: Label = tile.find_child("PatchNumber", true, false) as Label
	if named != null:
		return named
	for n in tile.find_children("*", "Label", true, false):
		return n as Label
	return null


## The number the tile must show for `owned` patches: owned + 1, the max (patch_slots) once at the max.
func _pn_want(owned: int) -> int:
	return mini(owned + 1, int(cv("patch_slots")))


## What is wrong with the patch number on `tile` for `owned` patches: text, seen (visible, inside the tile, uncovered), upper-right corner, palette colour.
func _pn_problems(tile: Control, owned: int, what: String, check_size: bool = true) -> Array:
	var out: Array = []
	if tile == null or not tile.is_visible_in_tree():
		return ["%s: the tile is not shown" % what]
	var lab: Label = _pn_label(tile)
	if lab == null:
		return ["%s: the tile has no number label" % what]
	if not lab.is_visible_in_tree():
		return ["%s: the number is not visible (diag: label %s, own visible %s, text '%s', tile visible %s, parent %s)" % [what, str(lab.get_path()), str(lab.visible), lab.text, str(tile.visible), str(lab.get_parent().name)]]
	if lab.text != str(_pn_want(owned)):
		out.append("%s: shows '%s', want '%d'" % [what, lab.text, _pn_want(owned)])
	var t: Rect2 = tile.get_global_rect()
	var r: Rect2 = lab.get_global_rect()
	if check_size and absf(t.size.x - PV_TILE_PX) > 8.0:
		out.append("%s: the tile is %s wide, not the spec's %d px" % [what, str(t.size.x), int(PV_TILE_PX)])
	if not t.grow(0.5).encloses(r):
		out.append("%s: the number's rect %s is outside the tile %s" % [what, str(r), str(t)])
	if r.get_center().x <= t.get_center().x or r.get_center().y >= t.get_center().y:
		out.append("%s: the number's centre %s is not in the tile's upper-right quarter" % [what, str(r.get_center())])
	if lab.text.strip_edges() != "" and r.size.x > 0.0:
		var cov: Array = _pt_covers(lab, r.get_center())
		if cov != []:
			out.append("%s: covered by %s" % [what, str(cov)])
	var col: Color = lab.get_theme_color("font_color")
	var hit: bool = false
	for tok in _fp_tokens():
		if absf((tok as Color).r - col.r) < 0.02 and absf((tok as Color).g - col.g) < 0.02 and absf((tok as Color).b - col.b) < 0.02:
			hit = true
	if not hit:
		out.append("%s: the number's colour %s is no STYLE_GUIDE palette token" % [what, str(col)])
	return out


## Every owned level the spec names: 0, 1, one below the max, the max (and the max minus one, as "one below" may read either way), without repeats.
func _pn_levels() -> Array:
	var mx: int = int(cv("patch_slots"))
	var out: Array = []
	for v in [0, 1, mx - 2, mx - 1, mx]:
		if v >= 0 and v <= mx and not out.has(v):
			out.append(v)
	return out


func _pn_set_patches(n: int) -> void:
	_eco().call("set_level", "plant_patch", n)
	await _frames(3)


## Every other row at its max, so the bar's next buy is Plant patch.
func _pn_others_max() -> void:
	var e: Node = _eco()
	for id in QB_IDS:
		if id != "plant_patch":
			e.call("set_level", id, int(e.call("max_level", id)))
	await _frames(3)
