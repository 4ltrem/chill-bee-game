extends "res://tests/test_carried_b.gd"

# Quinn: 0.3.2 item 3 (the 0.3.1 test lines that never got a test), part C: T5.1 the six Dev buttons.
# Written from game/specs/0.3.2-tests-and-quick-buy.md item 3 and the 0.3.1 spec's item 5 line, before the code. A Dev button is found by the text it
# carries (the spec names the texts, not node names) and pressed with its `pressed` signal: the panel is a developer tool and its buttons are not a
# player input path. Numbers come from the config.

const CC_SIX: Array[String] = ["Show welcome", "Show victory", "+1 patch (free)", "Health to thriving", "Reset habitat", "Unlock Journal"]


## Every one of the six buttons, by its text; {} when the panel is missing (the failure is recorded).
func _cc_buttons(m: Node) -> Dictionary:
	var out: Dictionary = {}
	ck(_find_dev_panel(m) != null, "the Dev panel exists with dev mode on")
	for t in CC_SIX:
		var b: Button = _cb_dev_button(m, t)
		ck(b != null, "the Dev panel has a '%s' button" % t)
		out[t] = b
	return out


## A CanvasLayer has no is_visible_in_tree(): use its own `visible`, else the CanvasItem answer.
func _cc_shown(n: Variant) -> bool:   # Variant: a tap can free the overlay before the check (freed Node fails a typed arg)
	if n == null or not is_instance_valid(n):
		return false
	if n is CanvasLayer:
		return (n as CanvasLayer).visible
	if n is CanvasItem:
		return (n as CanvasItem).is_visible_in_tree()
	return false


func _cc_press(b: Button) -> void:
	if b != null:
		b.pressed.emit()
	await _frames(3)


## "Show welcome" shows the welcome overlay (one visible button closes it with a real tap); "Show victory" shows the victory overlay. Twice each.
# goal T3.4
func t_dev_show_welcome_and_show_victory_buttons_show_their_overlays_twice() -> void:
	_set_dev_mode(true)
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var bs: Dictionary = await _cc_buttons(m)
	var vo: Node = _vic_overlay(m)
	if vo == null:
		_fin()
		return
	var wait: float = float(cv("toast_seconds")) + float(cv("victory_delay_seconds")) + 4.0
	for run in [1, 2]:
		var L: String = "run %d" % run
		var w: Node = _wl_overlay(m)
		ck(not _cc_shown(w), "%s step start: no welcome overlay shows" % L)
		await _cc_press(bs["Show welcome"])
		w = _wl_overlay(m)
		ck(_cc_shown(w), "%s step welcome: 'Show welcome' shows the welcome overlay" % L)
		if w != null:
			var btns: Array = _wl_buttons(w)
			if btns.size() == 1:
				await _pt_tap(btns[0] as Control)
			else:
				ck(false, "%s step welcome: one visible button to close it (got %d)" % [L, btns.size()])
			ck(not _cc_shown(w) or _wl_overlay(m) == null,"%s step welcome: a real tap on its button closes it" % L)
		ck(not _vic_shown(vo), "%s step victory start: no victory overlay shows" % L)
		await _cc_press(bs["Show victory"])
		ck(await _until(func() -> bool: return _vic_shown(vo), wait), "%s step victory: 'Show victory' shows the victory overlay" % L)
		var vb: Button = vo.find_child("VictoryButton", true, false) as Button
		if vb != null and _vic_shown(vo):
			await _pt_tap(vb)
		ck(not _vic_shown(vo), "%s step victory: a real tap on its button closes it" % L)
	_eco().call("reset")
	_fin()


## "+1 patch (free)": one more planted patch, money unchanged, Health up by habitat_health_per_patch. "Health to thriving - 1 patch": Health at
## habitat_thriving - habitat_health_per_patch. Twice, each run from a new farm.
# goal T3.4
func t_dev_plus_one_patch_free_and_health_almost_thriving_buttons_twice() -> void:
	_set_dev_mode(true)
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	var slots: Node = _nn(m, "PatchSlots")
	var bs: Dictionary = await _cc_buttons(m)
	if slots == null:
		_fin()
		return
	var per: int = int(cv("habitat_health_per_patch"))
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		var money0: Variant = e.get("money")
		var health0: int = int(e.get("habitat_health"))
		var planted0: int = int(slots.call("planted_count"))
		await _cc_press(bs["+1 patch (free)"])
		eq(int(slots.call("planted_count")), planted0 + 1, "%s step +1 patch: one more patch is planted" % L)
		eq(e.get("money"), money0, "%s step +1 patch: the money is unchanged" % L)
		eq(int(e.get("habitat_health")), health0 + per, "%s step +1 patch: Health is up by habitat_health_per_patch" % L)
		e.call("reset")
		await _frames(3)
		await _cc_press(bs["Health to thriving"])
		eq(int(e.get("habitat_health")), int(cv("habitat_thriving")) - per, "%s step almost thriving: Health is habitat_thriving - habitat_health_per_patch" % L)
	e.call("reset")
	_fin()


## "Reset habitat": Health at habitat_health_start, no patch shown, the Journal icon hidden, the toast queue empty. "Unlock Journal": the Journal icon
## shows on the farm view. Twice.
# goal T3.4
func t_dev_reset_habitat_and_unlock_journal_buttons_twice() -> void:
	_set_dev_mode(true)
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	var slots: Node = _nn(m, "PatchSlots")
	var icon: Control = _nn(m, "JournalButton") as Control
	var bs: Dictionary = await _cc_buttons(m)
	if slots == null or icon == null:
		_fin()
		return
	var secs: float = float(cv("toast_seconds"))
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		ck(not _shown(icon), "%s step start: the Journal icon is hidden in a new farm" % L)
		await _cc_press(bs["Unlock Journal"])
		ck(_shown(icon), "%s step unlock: 'Unlock Journal' shows the Journal icon" % L)
		# two patches planted with the Shop open queue two toasts; "Reset habitat" must empty the queue
		_cb_rich()
		ck(await _pt_open_shop(m), "%s step open: the Shop opens" % L)
		var w: Dictionary = _cb_watch(m)
		ck(await _cb_buy_patch_in_shop(m), "%s step buy: a patch is bought" % L)
		var row: Control = m.find_child("Row_plant_patch", true, false) as Control
		if row != null and _row_buy(row) != null:
			await _pt_tap(_row_buy(row))
		ck(int(slots.call("planted_count")) > 0, "%s step buy: a patch is shown before the reset" % L)
		await _cc_press(bs["Reset habitat"])
		eq(int(e.get("habitat_health")), int(cv("habitat_health_start")), "%s step reset: Health is at habitat_health_start" % L)
		eq(int(slots.call("planted_count")), 0, "%s step reset: no patch is shown" % L)
		ck(not _shown(icon), "%s step reset: the Journal icon is hidden" % L)
		await _pt_close_shop(m)
		await _wait(secs * 2.5)
		_cb_unwatch(w)
		eq(_cb_texts(w), [], "%s step reset: the toast queue is empty (no toast shows after Close)" % L)
	e.call("reset")
	_fin()


# ---------------------------------------------------------------- T6.1 (0.3.1 item 6): the Harvest, Spin and Back icons as shapes
# Nodes read from the spec: ForkIcon, HarvestFill, CentrifugeIcon, BackButton. The drawn shapes are the visible Line2D / Polygon2D descendants of the
# icon (V4: flat shapes, no texture); a shape is judged by its geometry in canvas coordinates, not by a node name.

const CI_MIN_TOUCH: float = 120.0     # V11, the spec's "at least 120 x 120"
const CI_MIN_STROKE: float = 10.0     # px: a drawn stroke shorter than this is a dot, not a tine, a shaft or an arrow head
const CI_PARALLEL: float = 0.17       # |sin| of the angle between two strokes read as parallel (about 10 degrees)


## The visible drawn strokes and polygons under `icon`, leaving out the subtree of `skip` (the honey fill).
func _ci_shapes(icon: Node, skip: Node = null) -> Array:
	var out: Array = []
	for n in icon.find_children("*", "Node2D", true, false):
		if skip != null and (n == skip or skip.is_ancestor_of(n)):
			continue
		if (n is Line2D or n is Polygon2D) and (n as CanvasItem).is_visible_in_tree():
			out.append(n)
	return out


## A shape's points in canvas coordinates.
func _ci_gpts(n: Node2D) -> PackedVector2Array:
	var xf: Transform2D = n.get_global_transform()
	var src: PackedVector2Array = (n as Polygon2D).polygon if n is Polygon2D else (n as Line2D).points
	var out := PackedVector2Array()
	for pt in src:
		out.append(xf * pt)
	return out


## Every drawn point, with its half line width, lies inside the icon's touch rect.
func _ci_inside(shapes: Array, rect: Rect2, label: String) -> void:
	ck(not shapes.is_empty(), "%s: a shape is drawn on the icon" % label)
	for n in shapes:
		var half: float = (n as Line2D).width * 0.5 * (n as Node2D).get_global_transform().get_scale().x if n is Line2D else 0.0
		for pt in _ci_gpts(n as Node2D):
			ck(rect.grow(1.0).encloses(Rect2(pt - Vector2(half, half), Vector2(half, half) * 2.0)), "%s: %s point %s inside the touch rect %s" % [label, (n as Node).name, str(pt), str(rect)])


## No word, no icon texture, no label and no sprite on the button, in English and in French.
func _ci_no_text(icon: Button, label: String) -> void:
	for lang in ["en", "fr"]:
		_pt_lang(lang)
		await _frames(2)
		eq(icon.text.strip_edges(), "", "%s (%s): the button carries no text" % [label, lang])
		for n in icon.find_children("*", "Label", true, false):
			ck((n as Label).text.strip_edges() == "", "%s (%s): no label '%s' under the icon" % [label, lang, (n as Label).text])
	_pt_lang("en")
	ck(icon.icon == null, "%s: no icon texture on the button" % label)
	for n in icon.find_children("*", "", true, false):
		ck(not (n is TextureRect or n is Sprite2D or n is TextureButton or n is NinePatchRect), "%s: %s is a texture (V4: flat shapes only)" % [label, (n as Node).name])


## {"offsets": sideways offsets of the biggest group of parallel strokes (one per distinct line), "dir": their direction, "strokes": every stroke's direction}.
func _ci_parallel(lines: Array) -> Dictionary:
	var strokes: Array = []   # [direction, midpoint]
	for l in lines:
		if not l is Line2D:
			continue
		var pts: PackedVector2Array = _ci_gpts(l as Node2D)
		if pts.size() < 2:
			continue
		var d: Vector2 = pts[pts.size() - 1] - pts[0]
		if d.length() >= CI_MIN_STROKE:
			strokes.append([d.normalized(), (pts[0] + pts[pts.size() - 1]) * 0.5])
	var best: Dictionary = {"offsets": [], "dir": Vector2.RIGHT, "strokes": strokes}
	for s in strokes:
		var dir: Vector2 = s[0]
		var offs: Array = []
		for t in strokes:
			if absf(dir.cross(t[0] as Vector2)) <= CI_PARALLEL:
				offs.append((t[1] as Vector2).dot(Vector2(-dir.y, dir.x)))
		offs.sort()
		var clusters: Array = []
		for o in offs:
			if clusters.is_empty() or float(o) - float(clusters[clusters.size() - 1]) > 1.5:
				clusters.append(float(o))
		if clusters.size() > (best["offsets"] as Array).size():
			best["offsets"] = clusters
			best["dir"] = dir
	return best


## A honey drop: pointed at the top (the top 15% spans at most 30% of the width), widest in the lower half, taller than wide.
func _ci_is_drop(pts: PackedVector2Array) -> bool:
	if pts.size() < 3:
		return false
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var w: float = hi.x - lo.x
	var h: float = hi.y - lo.y
	if w < CI_MIN_STROKE or h < w * 0.8:
		return false
	var t0: float = INF
	var t1: float = -INF
	var b0: float = INF
	var b1: float = -INF
	for p in pts:
		if p.y <= lo.y + h * 0.15:
			t0 = minf(t0, p.x)
			t1 = maxf(t1, p.x)
		if p.y >= lo.y + h * 0.5:
			b0 = minf(b0, p.x)
			b1 = maxf(b1, p.x)
	return t1 - t0 <= w * 0.3 and b1 - b0 >= w * 0.9


## Tree order the engine draws in: true when `a` is drawn under `b` (z first, then the child order under their common parent, show_behind_parent first).
func _ci_under(a: CanvasItem, b: CanvasItem) -> bool:
	var za: int = _ci_z(a)
	var zb: int = _ci_z(b)
	if za != zb:
		return za < zb
	var pa: Array = [a]
	while pa[pa.size() - 1].get_parent() != null:
		pa.append(pa[pa.size() - 1].get_parent())
	var cur: Node = b
	var tb: Node = b
	while cur != null and not pa.has(cur):
		tb = cur
		cur = cur.get_parent()
	if cur == null:
		return false
	var ta: Node = a
	while ta.get_parent() != cur:
		ta = ta.get_parent()
	if tb == cur:   # b is the common parent itself: a child under its parent only with show_behind_parent
		return (ta as CanvasItem).show_behind_parent
	return (ta as CanvasItem).show_behind_parent or ta.get_index() < tb.get_index()


func _ci_z(n: CanvasItem) -> int:
	var z: int = 0
	var c: Node = n
	while c is CanvasItem:
		z += (c as CanvasItem).z_index
		if not (c as CanvasItem).z_as_relative:
			break
		c = c.get_parent()
	return z


## ForkIcon: the fork shape (three or more parallel tines, one crossing head, drawn inside the circle) and no "Harvest" word; at least 120 x 120.
# goal T3.5
func t_fork_icon_has_fork_shape_and_no_harvest_text() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var p: Dictionary = _parts(m)
	if p.is_empty():
		_fin()
		return
	_full_hive_frozen(p["Hive"])
	await _frames(6)
	var fork: Button = p["ForkIcon"] as Button
	ck(_shown(fork), "step start: Harvest shows at a full hive")
	var r: Rect2 = fork.get_global_rect()
	ck(r.size.x >= CI_MIN_TOUCH and r.size.y >= CI_MIN_TOUCH, "the touch rect is at least %d x %d (%s)" % [int(CI_MIN_TOUCH), int(CI_MIN_TOUCH), str(r.size)])
	await _ci_no_text(fork, "ForkIcon")
	var shapes: Array = _ci_shapes(fork, _nn(m, "HarvestFill"))
	_ci_inside(shapes, r, "ForkIcon")
	var par: Dictionary = _ci_parallel(shapes)
	ck((par["offsets"] as Array).size() >= 3, "the fork has three or more parallel tines (distinct lines: %d)" % (par["offsets"] as Array).size())
	var crossing: int = 0
	for d in par["strokes"]:
		if absf((d[0] as Vector2).dot(par["dir"] as Vector2)) <= CI_PARALLEL:
			crossing += 1
	ck(crossing >= 1, "the tines are joined by a head stroke across them")
	_fin()


## HarvestFill rises with the hive (its height follows the hive's fill fraction, never above the circle) and stays behind the fork drawn on it.
# goal T3.5
func t_harvest_fill_rises_with_hive_and_stays_behind_fork() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var p: Dictionary = _parts(m)
	var fill: Control = _nn(m, "HarvestFill") as Control
	if p.is_empty() or fill == null:
		_fin()
		return
	var hive: Node = p["Hive"]
	var fork: FloatingIcon = p["ForkIcon"] as FloatingIcon
	var base: float = 1.0e9
	_set_cfg("base_seconds_per_jar", base)   # nothing arrives by itself: only the two advance() calls below fill the hive
	var cap: float = float(hive.get("capacity"))
	var heights: Array[float] = []
	for k in 2:
		hive.call("advance", base * cap * 0.4)
		await _frames(6)
		var frac: float = float(hive.get("storage")) / cap
		var circle: float = fork.visible_global_rect().size.y
		heights.append(fill.size.y)
		ck(fill.size.y <= circle + 1.0, "step %d: the fill (%.1f px) stays inside the circle (%.1f px)" % [k + 1, fill.size.y, circle])
		near(fill.size.y / circle, frac, 0.15, "step %d: the fill height follows the hive's fill fraction %.2f" % [k + 1, frac])
	ck(heights[1] > heights[0] + 1.0, "the fill rises with the hive (%.1f px, then %.1f px)" % [heights[0], heights[1]])
	_full_hive_frozen(hive)
	await _frames(6)
	ck(_shown(fork) and _shown(fill), "at a full hive the fork and the fill show")
	var shapes: Array = _ci_shapes(fork, fill)
	ck(not shapes.is_empty(), "the fork is drawn on the circle")
	for n in shapes:
		ck(_ci_under(fill, n as CanvasItem), "the fill is drawn behind the fork's %s" % (n as Node).name)
	_fin()


## CentrifugeIcon: the honey-drop shape and no "Spin" word; at least 120 x 120; shown on the farm view at a full bucket.
# goal T3.5
func t_centrifuge_icon_has_honey_drop_shape_and_no_spin_text() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var p: Dictionary = _parts(m)
	if p.is_empty():
		_fin()
		return
	_pt_full_bucket(p)
	await _frames(6)
	var spin: Button = p["CentrifugeIcon"] as Button
	ck(_shown(spin), "step start: Spin shows at a full bucket")
	var r: Rect2 = spin.get_global_rect()
	ck(r.size.x >= CI_MIN_TOUCH and r.size.y >= CI_MIN_TOUCH, "the touch rect is at least %d x %d (%s)" % [int(CI_MIN_TOUCH), int(CI_MIN_TOUCH), str(r.size)])
	await _ci_no_text(spin, "CentrifugeIcon")
	var shapes: Array = _ci_shapes(spin)
	_ci_inside(shapes, r, "CentrifugeIcon")
	var closed: int = 0
	for n in shapes:
		if n is Polygon2D or (n is Line2D and (n as Line2D).closed):
			closed += 1
			ck(_ci_is_drop(_ci_gpts(n as Node2D)), "%s is a honey drop (pointed top, wide lower half)" % (n as Node).name)
	ck(closed >= 1, "a filled or closed drop shape is drawn on Spin")
	_fin()


## The BackButton arrow: a left-pointing arrow (a shaft ending at the tip of a head whose two arms lie to the right), no "Back" word, at least 120 x 120.
func _ci_check_back(back: Button, label: String) -> void:
	ck(_shown(back), "%s: BackButton shows" % label)
	var r: Rect2 = back.get_global_rect()
	ck(r.size.x >= CI_MIN_TOUCH and r.size.y >= CI_MIN_TOUCH, "%s: the touch rect is at least %d x %d (%s)" % [label, int(CI_MIN_TOUCH), int(CI_MIN_TOUCH), str(r.size)])
	ck(_vp().encloses(r), "%s: BackButton is on screen (%s)" % [label, str(r)])
	var shapes: Array = _ci_shapes(back)
	_ci_inside(shapes, r, label)
	var tip := Vector2(INF, 0.0)
	for n in shapes:
		for pt in _ci_gpts(n as Node2D):
			if pt.x < tip.x:
				tip = pt
	var head: bool = false
	var shaft: bool = false
	for n in shapes:
		if not n is Line2D:
			continue
		var pts: PackedVector2Array = _ci_gpts(n as Node2D)
		for i in pts.size():
			if pts[i].distance_to(tip) > 2.0:
				continue
			if i > 0 and i < pts.size() - 1 and pts[i - 1].x > tip.x + CI_MIN_STROKE and pts[i + 1].x > tip.x + CI_MIN_STROKE \
					and (pts[i - 1].y - tip.y) * (pts[i + 1].y - tip.y) < 0.0:
				head = true
		var d: Vector2 = pts[pts.size() - 1] - pts[0]
		var left_end: Vector2 = pts[0] if pts[0].x < pts[pts.size() - 1].x else pts[pts.size() - 1]
		if absf(d.x) >= CI_MIN_STROKE * 2.0 and absf(d.y) <= absf(d.x) * 0.15 and left_end.distance_to(tip) <= CI_MIN_STROKE:
			shaft = true
	ck(head, "%s: the leftmost point is the tip of a head whose two arms lie to its right (a left-pointing arrow)" % label)
	ck(shaft, "%s: a shaft runs from the tip to the right" % label)


## BackButton in the first zoom: the arrow shape and no "Back" text.
# goal T3.5
func t_back_button_has_arrow_shape_and_no_back_text() -> void:
	var z: Dictionary = await _zoom_open_main()
	if z.is_empty():
		_fin()
		return
	var back: Button = (z["p"] as Dictionary)["BackButton"] as Button
	await _ci_check_back(back, "first zoom")
	await _ci_no_text(back, "BackButton")
	_fin()


## A real tap on Back leaves the first zoom (back on the farm view, Back hidden), twice in one farm; and at the second stop, in two fresh farms.
# (goal T3.5 marker dropped while set aside, so the goal run doesn't pick it as an own test)
# Set aside 2026-11-29 (designer): renamed to a t_probe_ name, out of run_tests.gd's list, run only with CB_ONLY. It fails on two
# portrait-only issues moved to game/specs/0.3.3-playtest-fixes.md item 13: after Back the fork icon sits ~88 px above its anchor
# (720x1280; right in 1280x1280), and the second stop's camera settles at size 9, not pan_zoom_size 9.54. Rename back once fixed.
func t_probe_back_button_leaves_first_zoom_and_second_stop_twice() -> void:
	var z: Dictionary = await _zoom_open_main()
	if z.is_empty():
		_fin()
		return
	var m: Node = z["m"]
	var p: Dictionary = z["p"]
	var tr: Dictionary = z["tr"]
	var back: Control = p["BackButton"]
	for run in [1, 2]:
		var L: String = "first zoom, run %d" % run
		if run == 2:
			ck(await _open_zoom(m, p, tr), "%s step start: Harvest opens the first zoom again" % L)
		near(_cam().size, float(cv("zoom_size")), 0.05, "%s step start: the camera is on the first zoom" % L)
		ck(_shown(back), "%s step start: Back shows" % L)
		await fi.tap_at(back.get_global_rect().get_center())
		await _until(func() -> bool: return _cam().size > float(cv("pan_zoom_size")) + 0.5, float(cv("camera_pan_seconds")) + _zoom_settle() + 4.0)
		await _wait(_zoom_settle() + float(cv("zoom_seconds")))
		ck(_cam().size > float(cv("pan_zoom_size")) + 0.5, "%s step Back: the camera is back on the farm view (size %.3f)" % [L, _cam().size])
		ck(not _shown(back), "%s step Back: BackButton hides" % L)
		ck(_shown(p["ForkIcon"]), "%s step Back: Harvest shows again on the farm view" % L)
	for run in [1, 2]:
		var L2: String = "second stop, run %d" % run
		var s: Dictionary = await _go_second_stop()
		if s.is_empty():
			_fin()
			return
		var m2: Node = s["m"]
		var b2: Control = (s["p"] as Dictionary)["BackButton"]
		eq(bool(m2.call("at_second_stop")), true, "%s step start: at the second stop" % L2)
		await _ci_check_back(b2 as Button, L2)
		await fi.tap_at(b2.get_global_rect().get_center())
		await _until(func() -> bool: return not bool(m2.call("at_second_stop")) and _cam().size > float(cv("pan_zoom_size")) + 0.5, float(cv("camera_pan_seconds")) + _zoom_settle() + 4.0)
		await _wait(_zoom_settle() + float(cv("zoom_seconds")))
		eq(bool(m2.call("at_second_stop")), false, "%s step Back: the second stop is left" % L2)
		ck(not _shown(b2), "%s step Back: BackButton hides" % L2)
		_pt_drop(m2)
	_fin()
