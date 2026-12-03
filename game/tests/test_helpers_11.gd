extends "res://tests/test_zoom_hint.gd"

# Quinn: shared steps of the 0.3.3 item 19 tests (wider Spigot, per-level upgrade icons, the Heated Fork's ReachRing),
# written from game/specs/0.3.3-playtest-fixes.md item 19 before the code. Node names from the spec: Spigot, ReachRing (under UncapFork),
# PreviewTile (Shop row and QuickBuy bar). Icon files: assets/icons/upgrades/<id>_<level>.png, levels 1 to max, <id> the Economy id.

const RC_LEVELED: Array[String] = ["spigot_flow", "gearing", "faster_delivery", "heated_fork"]   # the upgrades whose look differs by level (spec item 19)
const RC_ICONS: String = "res://assets/icons/upgrades/"


## The icon Buy would give at `level` (spec item 19: level + 1; at max the max icon), or <id>.png for the single-look Plant patch.
func _rc_icon(id: String, level: int) -> String:
	if id == "plant_patch":
		return RC_ICONS + "plant_patch.png"
	return RC_ICONS + "%s_%d.png" % [id, clampi(level + 1, 1, _qb_max(id))]


## Whether a PreviewTile shows the picture of `path` (same resource, or the same pixels).
func _rc_tile_shows(tile: Control, path: String) -> bool:
	var t: Texture2D = _pv_texture(tile)
	if t == null or not ResourceLoader.exists(path):
		return false
	if t.resource_path == path:
		return true
	var want: Image = (load(path) as Texture2D).get_image()
	return want != null and _pv_bytes(tile) == want.get_data()


## Sets every leveled upgrade (and the Plant patch) to `frac` of its max: "zero", "two" (level 2, capped at max) or "max".
func _rc_set_levels(which: String) -> void:
	var e: Node = _eco()
	for id in RC_LEVELED + ["plant_patch"]:
		var mx: int = _qb_max(id)
		e.call("set_level", id, 0 if which == "zero" else (mini(2, mx) if which == "two" else mx))


## What is wrong with the Shop rows' tiles at the Economy's current levels: every leveled row and the Plant patch row shows the icon `_rc_icon` names.
## Opens the sheet with a real tap, walks the tabs, closes it.
func _rc_shop_problems(m: Node, label: String) -> Array:
	var out: Array = []
	if not await _pt_open_shop(m):
		return ["%s: the Shop did not open" % label]
	var seen: Array = []
	for key in _SHOP_TAB_IDS.keys():
		await _pt_tab(m, key)
		for row in _shop_rows(m):
			var id: String = String(row.name).trim_prefix("Row_")
			if not (RC_LEVELED.has(id) or id == "plant_patch"):
				continue
			seen.append(id)
			var path: String = _rc_icon(id, int(_eco().call("level", id)))
			var tile: Control = _pv_tile(row)
			if tile == null or not tile.is_visible_in_tree():
				out.append("%s: %s has no visible PreviewTile" % [label, id])
			elif not _rc_tile_shows(tile, path):
				out.append("%s: %s (level %d) does not show %s" % [label, id, int(_eco().call("level", id)), path.get_file()])
	if seen.size() != RC_LEVELED.size() + 1:
		out.append("%s: found rows %s, wanted the %d leveled rows and plant_patch" % [label, str(seen), RC_LEVELED.size()])
	await _pt_tab(m, "Bees")
	await _pt_close_shop(m)
	return out


## The Spigot's world-space AABB (all eight corners of its mesh box); AABB() when it has no mesh.
func _rc_world_aabb(mi: MeshInstance3D) -> AABB:
	var bb: AABB = mi.get_aabb()
	var out: AABB
	for k in 8:
		var p: Vector3 = mi.global_transform * bb.get_endpoint(k)
		out = AABB(p, Vector3.ZERO) if k == 0 else out.expand(p)
	return out


## The ring's half extents (x, z) in the comb's frame, from its mesh box.
func _rc_ring_half(hc: Node3D, ring: MeshInstance3D) -> Vector2:
	var bb: AABB = ring.get_aabb()
	var lo := Vector2(1.0e9, 1.0e9)
	var hi := Vector2(-1.0e9, -1.0e9)
	for k in 8:
		var lp: Vector3 = hc.to_local(ring.global_transform * bb.get_endpoint(k))
		lo = Vector2(minf(lo.x, lp.x), minf(lo.y, lp.z))
		hi = Vector2(maxf(hi.x, lp.x), maxf(hi.y, lp.z))
	return (hi - lo) * 0.5


## The fork's ring node, or null while it was never made (hidden = not made, or not visible).
func _rc_ring(s: Dictionary) -> MeshInstance3D:
	var fork: Node = (s["m"] as Node).find_child("UncapFork", true, false)
	return fork.find_child("ReachRing", true, false) as MeshInstance3D if fork != null else null


func _rc_ring_on(s: Dictionary) -> bool:
	var r: MeshInstance3D = _rc_ring(s)
	return r != null and r.visible


## A real press on `cell`, held until the fork is out over the comb; the release is the caller's (mouse_button(pt, false)).
func _rc_press(s: Dictionary, cell: int, need_fork: bool = true) -> Vector2:
	var pt: Vector2 = s["cells"][cell]["screen"]
	var before: int = (s["scraped"] as Array).size()
	fi.mouse_button(pt, true)
	var fork: Node3D = (s["m"] as Node).find_child("UncapFork", true, false) as Node3D
	await _until(func() -> bool: return (fork != null and fork.visible or not need_fork) and (s["scraped"] as Array).size() > before, 3.0)
	await _frames(2)
	return pt
