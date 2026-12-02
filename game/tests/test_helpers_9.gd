extends "res://tests/test_probes.gd"

# Quinn: shared steps of the 0.3.2 item 7 tests (a PreviewTile on every upgrade row and on the quick-buy bar),
# written from game/specs/0.3.2-tests-and-quick-buy.md item 7 before the code. The node name PreviewTile is the spec's; the row's
# NameLabel and Buy button are the Shop's existing names (test_shop.gd). Sizes: the spec's 144 px at 720 x 1280, the viewport from ProjectSettings.

const PV_TILE_PX: float = 144.0   # spec item 7: "144 x 144 at 720 x 1280" (a placeholder the designer confirms at play-test)


func _pv_tile(row: Node) -> Control:
	return row.find_child("PreviewTile", true, false) as Control if row != null else null


## The picture a tile shows: its own texture (a TextureRect tile) or the first TextureRect below it, else a SubViewport's texture; null when it shows nothing.
func _pv_texture(tile: Control) -> Texture2D:
	if tile == null:
		return null
	if tile is TextureRect and (tile as TextureRect).texture != null:
		return (tile as TextureRect).texture
	for n in tile.find_children("*", "TextureRect", true, false):
		if (n as TextureRect).texture != null:
			return (n as TextureRect).texture
	for n in tile.find_children("*", "SubViewport", true, false):
		return (n as SubViewport).get_texture()
	return null


## Whether the row's upgrade (Row_<id>) has its snapshot PNG (spec item 14: assets/icons/upgrades/<id>.png).
# spec 0.3.3 item 19: "`model_snap.py --recipe upgrades` writes one icon per level, `<id>_<level>.png` (levels 1 to max) ... An upgrade whose look doesn't
# change (Plant wildflower patch) keeps the single `<id>.png`." So a row has a PNG when `<id>.png` or `<id>_1.png` exists.
func _pv_has_png(row: Node) -> bool:
	if row == null:
		return false
	var id: String = String(row.name).trim_prefix("Row_")
	return ResourceLoader.exists("res://assets/icons/upgrades/%s.png" % id) or ResourceLoader.exists("res://assets/icons/upgrades/%s_1.png" % id)


func _pv_bytes(tile: Control) -> PackedByteArray:
	var t: Texture2D = _pv_texture(tile)
	var img: Image = t.get_image() if t != null else null
	return img.get_data() if img != null else PackedByteArray()


## What is wrong with one row's tile (a Shop or Tools row): shows, whole inside its row and the screen, 144 px square, left of the name and Buy, drawn uncovered,
## in the Build board's style (white fill, ink border, rounded corners), picture not blank, never a live SubViewport.
func _pv_row_problems(row: Control, what: String) -> Array:
	var out: Array = []
	var tile: Control = _pv_tile(row)
	if tile == null:
		return ["%s: no PreviewTile in the row" % what]
	# spec item 14: "a row without [a PNG] shows no tile (no white square)"
	if not _pv_has_png(row):
		return ["%s: no PNG yet but the PreviewTile shows (white square)" % what] if tile.is_visible_in_tree() else []
	if not tile.is_visible_in_tree():
		return ["%s: the PreviewTile does not show" % what]
	var r: Rect2 = tile.get_global_rect()
	if not row.get_global_rect().grow(0.5).encloses(r):
		out.append("%s: the tile %s is not inside its row %s" % [what, str(r), str(row.get_global_rect())])
	if not _vp().encloses(r):
		out.append("%s: the tile %s is not whole on screen" % [what, str(r)])
	if absf(r.size.x - PV_TILE_PX) > 1.0 or absf(r.size.y - PV_TILE_PX) > 1.0:
		out.append("%s: the tile is %s, not %d x %d" % [what, str(r.size), int(PV_TILE_PX), int(PV_TILE_PX)])
	var name_l: Control = row.find_child("NameLabel", true, false) as Control
	if name_l != null and name_l.is_visible_in_tree() and r.end.x > name_l.get_global_rect().position.x + 0.5:
		out.append("%s: the tile is not left of the name (tile ends %s, name starts %s)" % [what, str(r.end.x), str(name_l.get_global_rect().position.x)])
	var buy: Control = _row_buy(row)
	if buy != null and buy.is_visible_in_tree() and r.end.x > buy.get_global_rect().position.x + 0.5:
		out.append("%s: the tile is not left of Buy" % what)
	var cov: Array = _pt_covers(tile, r.get_center())
	if not cov.is_empty():
		out.append("%s: the tile is covered by %s" % [what, str(cov)])
	# spec item 14: each PreviewTile shows its PNG (a TextureRect); the Build-style white panel (item 7) is dropped, so no style check here
	if not (tile.find_children("*", "TextureRect", true, false).size() > 0 or tile is TextureRect):
		out.append("%s: the tile has no TextureRect (item 14)" % what)
	if _pv_bytes(tile).is_empty():
		out.append("%s: the tile shows no picture" % what)
	for sv in tile.find_children("*", "SubViewport", true, false):
		if (sv as SubViewport).render_target_update_mode == SubViewport.UPDATE_ALWAYS:
			out.append("%s: a SubViewport renders every frame (spec: once)" % what)
	return out


## The Build board's style: a Panel or PanelContainer on the tile, a child, or an ancestor within its row has a StyleBoxFlat with a white fill, an ink border and rounded corners.
func _pv_style_problems(tile: Control, what: String) -> Array:
	var cands: Array = [tile]
	cands.append_array(tile.find_children("*", "Control", true, false))
	var up: Node = tile.get_parent()
	while up != null and not String(up.name).begins_with("Row_") and up != root and cands.size() < 40:
		cands.append(up)
		up = up.get_parent()
	for c in cands:
		if not (c is Panel or c is PanelContainer):
			continue
		var sb: StyleBoxFlat = (c as Control).get_theme_stylebox("panel") as StyleBoxFlat
		if sb == null:
			continue
		var white: bool = sb.bg_color.r >= 0.9 and sb.bg_color.g >= 0.9 and sb.bg_color.b >= 0.9 and sb.bg_color.a >= 0.9
		var ink: bool = sb.border_width_left > 0 and _pt_lum(sb.border_color) < 0.3
		var rounded: bool = sb.corner_radius_top_left > 0
		if white and ink and rounded:
			return []
	return ["%s: no white tile with an ink border and rounded corners (Build board style) on or around the PreviewTile" % what]


## Rows on a sheet: none overlaps another, every one whole on screen; with tiles, no tile reaches another row.
func _pv_layout_problems(rows: Array, what: String) -> Array:
	var out: Array = []
	var vp: Rect2 = _vp()
	for i in rows.size():
		var a: Control = rows[i] as Control
		if not vp.encloses(a.get_global_rect()):
			out.append("%s: %s is not whole on screen %s" % [what, str(a.name), str(a.get_global_rect())])
		for j in range(i + 1, rows.size()):
			var b: Control = rows[j] as Control
			if a.get_global_rect().intersects(b.get_global_rect()):
				out.append("%s: %s and %s overlap" % [what, str(a.name), str(b.name)])
		var t: Control = _pv_tile(a)
		if t != null and t.is_visible_in_tree():
			for j in rows.size():
				if j != i and t.get_global_rect().intersects((rows[j] as Control).get_global_rect()):
					out.append("%s: the tile of %s reaches %s" % [what, str(a.name), str(rows[j].name)])
	return out
