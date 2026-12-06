extends "res://tests/test_helpers_17.gd"

# Quinn: 0.3.5 item 7 (UI press, icon pop-in, bob and sheet slide), written from game/specs/0.3.5-juice-pass.md, contract line T7.1.
# Helpers in test_helpers_17.gd. Every number is read from the config; every press is a real mouse event pushed into the viewport.

const UP_ICONS: Array[String] = ["ForkIcon", "CentrifugeIcon"]


# goal T7.1
## A pressed button's drawn part squashes to button_press_scale and back over button_press_seconds, while its touch rect keeps its size and place (V11):
## ShopButton (a plain button) and Harvest and Spin (floating icons), each held by a real press and released away from it. Run twice.
func t_pressed_button_squashes_to_press_scale_and_touch_rect_never_shrinks_twice() -> void:
	_set_cfg("juice_enabled", true)
	var scale_to: float = float(cv("button_press_scale"))
	var first_rest: Dictionary = {}
	# main session 12/5 (designer): a press released away is not a cancel for every control here (Harvest picks up the fork and
	# follows the press; Spin's view changes), so each control gets its own fresh farm view per run, and only ShopButton's touch
	# rect is held to never move (Harvest moves on purpose while the fork is held)
	var prev: Node = null
	for run in [1, 2]:
		for nm in ["ShopButton"] + UP_ICONS:
			if prev != null and is_instance_valid(prev):   # one main at a time, so no older scene's controls sit over the new ones
				prev.queue_free()
				await _frames(2)
			var s: Dictionary = await _second_stop_with_capped(false)   # the farm view: Harvest and Spin both show
			prev = s.get("m")
			if s.is_empty():
				_fin()
				return
			await _wait(float(cv("icon_pop_in_seconds")) + 0.2)
			var c: Control = _nn(s["m"], nm) as Control
			var L: String = "run %d %s" % [run, nm]
			ck(c != null, "%s step start: the control exists" % L)
			if c == null:
				continue
			ck(c.is_visible_in_tree(), "%s step start: the control shows" % L)
			if not c.is_visible_in_tree():
				continue
			var r: Dictionary = await _up_press_hold(c)
			var rest: Rect2 = r["rest"]
			var ratio: float = float(r["drawn_held"]) / float(r["rest_scale"])
			near(ratio, scale_to, 0.02, "%s step hold: the drawn part squashed to button_press_scale %.2f (ratio %.3f; press reached it: %s)" % [L, scale_to, ratio, str(r.get("down_seen", "?"))])
			ck(float(r["drawn_min"]) / float(r["rest_scale"]) >= scale_to - 0.02, "%s step hold: it never squashed past button_press_scale" % L)
			ck(float(r["touch_w"]) >= rest.size.x - 0.5 and float(r["touch_h"]) >= rest.size.y - 0.5, "%s step hold: the touch rect kept its size %s (smallest seen %.1f x %.1f)" % [L, str(rest.size), float(r["touch_w"]), float(r["touch_h"])])
			if nm == "ShopButton":
				ck(float(r["drift"]) <= 0.5, "%s step hold: the touch rect stayed in place (drift %.2f px)" % [L, float(r["drift"])])
			if c.is_visible_in_tree():
				near(float(r["drawn_after"]) / float(r["rest_scale"]), 1.0, 0.02, "%s step release: the drawn part is back to full size a button_press_seconds after the release" % L)
			elif c is FloatingIcon:   # the release changed the view and hid the icon: nothing is drawn, and floating_icon.gd resets its squash when it shows again
				pass
			else:
				var part: Control = _up_drawn_child(c)
				near(float((part if part != null else c).scale.x), 1.0, 0.02, "%s step release: hidden after the release, its drawn part is back to scale 1" % L)
			if run == 1:
				first_rest[nm] = float(r["rest_scale"])
			else:
				near(float(r["rest_scale"]), float(first_rest.get(nm, 0.0)), 0.02, "run 2 %s step twice: it starts at the same drawn size as run 1" % nm)
	_fin()


# 0.3.5 play-test 12/6: the gear, Back, Tools and X glyphs (Node2D, Polygon2D, Line2D children of a plain Button) were hidden because PressVisual was the
# last child and drew its box over them. Every hooked Button with such a glyph child must have PressVisual before it (drawn first, glyph on top).
func t_press_visual_draws_below_every_button_glyph_child_twice() -> void:
	for run in [1, 2]:
		var m: Node = await _qb_farm()
		if m == null:
			_fin()
			return
		await _frames(2)
		var checked: int = 0
		var bad: Array[String] = []
		var names: Array[String] = []
		for n in m.find_children("*", "Button", true, false):
			var btn: Button = n as Button
			var pv: Node = btn.get_node_or_null("PressVisual")
			if pv == null:
				continue
			for k in btn.get_children():
				if k is CanvasItem and not k is Control:
					checked += 1
					names.append(btn.name)
					if pv.get_index() > k.get_index():
						bad.append("%s/%s" % [btn.name, k.name])
		ck(names.has("SettingsButton"), "run %d step walk: the gear's SettingsButton was checked (checked: %s)" % [run, str(names)])
		ck(names.has("BackButton"), "run %d step walk: BackButton was checked" % run)
		ck(names.has("ShopCloseButton"), "run %d step walk: ShopCloseButton was checked" % run)
		eq(bad, [], "run %d step walk: PressVisual sits before every glyph child (%d glyph children seen)" % [run, checked])
		m.queue_free()
		await _frames(2)
	_fin()


# goal T7.1
## Two bobbing icons (Harvest and Spin on the farm view): over a full icon_bob_seconds their drawn circles never meet, the bob moves the drawn part by at most
## icon_bob_amplitude_px (and really reaches it), and the touch rect stays at rest. Run 2 comes after both icons left and came back (Harvest's zoom and Back).
func t_two_bobbing_icons_drawn_circles_never_meet_over_a_full_bob_period_twice() -> void:
	_set_cfg("juice_enabled", true)
	var s: Dictionary = await _second_stop_with_capped(false)
	if s.is_empty():
		_fin()
		return
	var m: Node = s["m"]
	var p: Dictionary = s["p"]
	var tr: Dictionary = s["tr"]
	var amp: float = float(cv("icon_bob_amplitude_px"))
	var period: float = float(cv("icon_bob_seconds"))
	var a: Control = _nn(m, UP_ICONS[0]) as Control
	var b: Control = _nn(m, UP_ICONS[1]) as Control
	for run in [1, 2]:
		var L: String = "run %d" % run
		if run == 2:
			ck(await _open_zoom(m, p, tr), "%s step leave: Harvest opened the zoom (the icons left the farm view)" % L)
			await fi.tap_at((p["BackButton"] as Control).get_global_rect().get_center())
			await _wait(float(cv("camera_pan_seconds")) + _zoom_settle())
		await _wait(float(cv("icon_pop_in_seconds")) + 0.2)
		ck(a.is_visible_in_tree() and b.is_visible_in_tree(), "%s step start: Harvest and Spin both show" % L)
		var rest_a: Rect2 = a.get_global_rect()
		var rest_b: Rect2 = b.get_global_rect()
		var circle_a0: Rect2 = (a as FloatingIcon).visible_global_rect()
		var circle_b0: Rect2 = (b as FloatingIcon).visible_global_rect()
		var met: int = 0
		var drift: float = 0.0
		var peak_a: float = 0.0
		var peak_b: float = 0.0
		var closest: float = INF
		var t_end: int = _gus() + int((period + 0.1) * 1.0e6)
		while _gus() < t_end:
			var ca: Rect2 = _up_circle(a)
			var cb: Rect2 = _up_circle(b)
			if ca.intersects(cb, true):
				met += 1
			closest = minf(closest, maxf(cb.position.y - ca.end.y, ca.position.y - cb.end.y))
			peak_a = maxf(peak_a, absf(ca.position.y - circle_a0.position.y))
			peak_b = maxf(peak_b, absf(cb.position.y - circle_b0.position.y))
			drift = maxf(drift, maxf(a.get_global_rect().position.distance_to(rest_a.position), b.get_global_rect().position.distance_to(rest_b.position)))
			await process_frame
		eq(met, 0, "%s step bob: the two drawn circles never met over a full icon_bob_seconds (closest gap %.1f px)" % [L, closest])
		ck(drift <= 0.5, "%s step bob: the touch rects stayed at rest (drift %.2f px)" % [L, drift])
		ck(peak_a <= amp + 0.5 and peak_b <= amp + 0.5, "%s step bob: no drawn circle moved more than icon_bob_amplitude_px %.1f (Harvest %.2f, Spin %.2f)" % [L, amp, peak_a, peak_b])
		ck(peak_a >= amp * 0.9 and peak_b >= amp * 0.9, "%s step bob: both circles really bobbed to the amplitude within one period (Harvest %.2f, Spin %.2f)" % [L, peak_a, peak_b])
	_fin()


# goal T7.1
## A real tap on a Shop row's Buy button in the first frame the row can be seen after the Shop opens (the sheet still sliding up) buys: the upgrade's level goes
## up by one and exactly its config price leaves the money. Run twice (the Shop closed and opened again).
func t_shop_row_tap_in_first_visible_frame_of_the_slide_buys_twice() -> void:
	_set_cfg("juice_enabled", true)
	_set_cfg("show_hint", false)
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	var id: String = (_SHOP_TAB_IDS["Bees"] as Array)[0]
	var sb: Control = _nn(m, "ShopButton") as Control
	var view: Rect2 = Rect2(Vector2.ZERO, Vector2(root.get_visible_rect().size))
	_clk_tick()
	Engine.time_scale = 1.0   # a frame is then a small part of the slide: the first visible frame is mid-slide (the slide runs on game time)
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		_qb_money(100000000)
		await _frames(2)
		var lvl0: int = int(e.call("level", id))
		var money0: int = int(e.get("money"))
		var cost: int = _shop_expect_cost(id, lvl0)
		await fi.tap_at(sb.get_global_rect().get_center())
		var seen: bool = false
		var at_tap: Rect2 = Rect2()
		for k in 900:
			var btn: Button = _up_first_buy(m)
			if btn != null:
				var vis: Rect2 = btn.get_global_rect().intersection(view)
				if vis.size.x > 8.0 and vis.size.y > 8.0:
					at_tap = btn.get_global_rect()
					await fi.tap_at(vis.get_center())   # pushed before the frame ends: the sheet is where the player saw it
					seen = true
					break
			await process_frame
		ck(seen, "%s step open: a Shop row's Buy button came on screen after the Shop opened" % L)
		await _frames(2)
		eq(int(e.call("level", id)), lvl0 + 1, "%s step tap: the tap on the Buy button in the first visible frame bought (%s level)" % [L, id])
		eq(int(e.get("money")), money0 - cost, "%s step tap: exactly the config price %d left the money" % [L, cost])
		await _wait(float(cv("sheet_slide_seconds")) + 0.1)
		var btn2: Button = _up_first_buy(m)
		ck(btn2 != null and at_tap.size != Vector2.ZERO and btn2.get_global_rect().position.y < at_tap.position.y - 0.5, "%s step slide: the tap landed while the sheet was still sliding (it moved up after it)" % L)
		await fi.tap_at((_nn(m, "ShopCloseButton") as Control).get_global_rect().get_center())
		await _wait(float(cv("sheet_slide_seconds")) + 0.1)
	_restore_scale()
	_fin()
