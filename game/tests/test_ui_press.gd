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


# --- final UI polish 12/6 (designer: "make the ui responsive to window resize", then padding): tests are written from the brief ---
# The window is resized with `root.size = Vector2i(w, h)` (the root Window; project.godot stretches canvas_items with aspect "expand" from 720 x 1280),
# then 2 frames. The viewport grows in one direction, so each test first checks the visible rect really took the new shape.

const RS_SIZES: Array[Vector2i] = [Vector2i(720, 1280), Vector2i(1080, 1280), Vector2i(720, 1600), Vector2i(1280, 720)]
const RS_MARGIN: float = 16.0
const RS_PAD: float = 12.0
const RS_EPS: float = 0.5
const RS_HUD: Array[String] = ["TopInfo", "TopRow", "MoneyLabel", "HabitatPill", "SettingsButton", "ShopButton", "JournalButton", "QuickBuy", "DevButton"]
const RS_APART: Array[String] = ["MoneyLabel", "HabitatPill", "SettingsButton", "ShopButton", "JournalButton", "QuickBuy", "DevButton"]   # TopInfo and TopRow hold the first two on purpose


## The visible rect the stretch (canvas_items, expand, base size from project.godot) gives a window of this size.
func _rs_expected(win: Vector2i) -> Vector2:
	var base := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")), float(ProjectSettings.get_setting("display/window/size/viewport_height")))
	var k: float = minf(float(win.x) / base.x, float(win.y) / base.y)
	return Vector2(float(win.x) / k, float(win.y) / k)


## Resizes the root window and waits 2 frames; true when the visible rect took the shape the stretch gives.
func _rs_resize(win: Vector2i) -> bool:
	root.size = win
	await _frames(2)
	var want: Vector2 = _rs_expected(win)
	var got: Vector2 = root.get_visible_rect().size
	return absf(got.x - want.x) <= 2.0 and absf(got.y - want.y) <= 2.0


## Problems with the farm HUD at the current size: a control outside the viewport minus the 16 px margin, two HUD controls overlapping,
## ShopButton away from the bottom-right corner.
func _rs_hud_problems(m: Node) -> Array:
	var out: Array = []
	var view: Rect2 = root.get_visible_rect()
	var inner: Rect2 = view.grow(-RS_MARGIN + RS_EPS)
	var rects: Dictionary = {}
	for nm in RS_HUD:
		var c: Control = (m.find_child(nm, true, false) if nm != "DevButton" else root.find_child(nm, true, false)) as Control   # contract: optional
		if c == null or not c.is_visible_in_tree():
			continue
		var r: Rect2 = c.get_global_rect()
		rects[nm] = r
		if not inner.encloses(r):
			out.append("%s %s is not inside the viewport %s with a %d px margin" % [nm, str(r), str(view), int(RS_MARGIN)])
	for i in RS_APART.size():
		for j in range(i + 1, RS_APART.size()):
			if rects.has(RS_APART[i]) and rects.has(RS_APART[j]) and (rects[RS_APART[i]] as Rect2).intersects(rects[RS_APART[j]] as Rect2):
				out.append("%s %s overlaps %s %s" % [RS_APART[i], str(rects[RS_APART[i]]), RS_APART[j], str(rects[RS_APART[j]])])
	if not rects.has("ShopButton"):
		out.append("ShopButton does not show on the farm view")
	else:
		var gap: Vector2 = view.end - (rects["ShopButton"] as Rect2).end
		if gap.x > RS_MARGIN + RS_EPS or gap.y > RS_MARGIN + RS_EPS or gap.x < -RS_EPS or gap.y < -RS_EPS:
			out.append("ShopButton is %s from the bottom-right corner, not %d px" % [str(gap), int(RS_MARGIN)])
	if not rects.has("TopInfo") or not rects.has("SettingsButton") or not rects.has("HabitatPill"):
		out.append("TopInfo, HabitatPill or SettingsButton does not show")
	return out


## Problems with the open Shop sheet (and its dim) against the current viewport.
func _rs_shop_problems(m: Node) -> Array:
	var out: Array = []
	var view: Rect2 = root.get_visible_rect()
	var sheet: Control = m.find_child("ShopPanel", true, false) as Control
	if sheet == null or not sheet.is_visible_in_tree():
		return ["the Shop sheet is not showing"]
	if not view.grow(RS_EPS).encloses(sheet.get_global_rect()):
		out.append("the Shop sheet %s is not inside the viewport %s" % [str(sheet.get_global_rect()), str(view)])
	if sheet.get_global_rect().size.x < view.size.x - RS_EPS:
		out.append("the Shop sheet %s does not span the viewport width %s" % [str(sheet.get_global_rect()), str(view.size.x)])
	var dim: Control = m.find_child("ShopDim", true, false) as Control   # contract: optional
	if dim == null or dim.size.x < view.size.x - RS_EPS or dim.size.y < view.size.y - RS_EPS:
		out.append("the Shop dim %s does not cover the viewport %s" % [str(dim.size) if dim != null else "(none)", str(view.size)])
	for nm in ["ShopCloseButton", "ShopTabsScroll", "ShopRowsScroll"]:
		var c: Control = m.find_child(nm, true, false) as Control   # contract: optional
		if c != null and c.is_visible_in_tree() and not view.grow(RS_EPS).encloses(c.get_global_rect()):
			out.append("%s %s is not inside the viewport %s" % [nm, str(c.get_global_rect()), str(view)])
	return out


## Problems with the open Settings sheet: inside the viewport and centred on it.
func _rs_settings_problems(m: Node) -> Array:
	var out: Array = []
	var view: Rect2 = root.get_visible_rect()
	var panel: Control = m.find_child("SettingsPanel", true, false) as Control
	if panel == null or not panel.is_visible_in_tree():
		return ["the Settings sheet is not showing"]
	var r: Rect2 = panel.get_global_rect()
	if not view.grow(RS_EPS).encloses(r):
		out.append("the Settings sheet %s is not inside the viewport %s" % [str(r), str(view)])
	if r.get_center().distance_to(view.get_center()) > 2.0:
		out.append("the Settings sheet %s is not centred on the viewport %s" % [str(r), str(view)])
	return out


# goal final UI polish 12/6
## At 720x1280, 1080x1280 (wide), 720x1600 (tall) and 1280x720 (landscape) the farm HUD stays inside the viewport with a 16 px margin, no two
## controls overlap, ShopButton sits in the bottom-right corner, and the Shop and Settings sheets fit; then the Shop is resized while open.
func t_hud_stays_inside_16px_margin_without_overlap_and_sheets_fit_at_four_window_sizes() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	await _frames(6)   # QuickBuy binds on its first process frames
	var shop: Node = m.find_child("ShopPanel", true, false)   # untyped: a ShopUI type compiled shop_ui.gd before the autoloads (Economy) existed
	var settings: ModalPanel = m.find_child("SettingsPanel", true, false) as ModalPanel
	ck(shop != null and settings != null, "step find: ShopPanel and SettingsPanel exist")
	if shop == null or settings == null:
		_portrait()
		_fin()
		return
	for win in RS_SIZES:
		var L: String = "%dx%d" % [win.x, win.y]
		ck(await _rs_resize(win), "%s step resize: the visible rect took the window's shape (wanted %s, got %s)" % [L, str(_rs_expected(win)), str(root.get_visible_rect().size)])
		eq(_rs_hud_problems(m), [], "%s step farm: the HUD is inside the 16 px margin, apart, ShopButton in the corner" % L)
		shop.call("set_sheet_open", true)
		await _sheet_settle()
		await _frames(2)
		eq(_rs_shop_problems(m), [], "%s step shop: the Shop sheet fits the viewport" % L)
		shop.call("set_sheet_open", false)
		await _frames(3)
		settings.open()
		await _sheet_settle()
		await _frames(2)
		eq(_rs_settings_problems(m), [], "%s step settings: the Settings sheet fits and is centred" % L)
		settings.close()
		await _frames(3)
	# the window changes shape while the Shop is open: the sheet and its dim follow; after it closes the HUD is still inside the margin
	ck(await _rs_resize(RS_SIZES[0]), "step live: back to 720x1280")
	shop.call("set_sheet_open", true)
	await _sheet_settle()
	for win in [RS_SIZES[1], RS_SIZES[2], RS_SIZES[3]]:
		var L2: String = "%dx%d while open" % [win.x, win.y]
		ck(await _rs_resize(win), "%s step resize: the visible rect took the window's shape" % L2)
		eq(_rs_shop_problems(m), [], "%s step shop: the open sheet and its dim follow the viewport" % L2)
	shop.call("set_sheet_open", false)
	await _frames(3)
	eq(_rs_hud_problems(m), [], "step live: after closing, the HUD is inside the margin at 1280x720")
	_portrait()   # restore the portrait window the other tests start from (the original size comes back in _cleanup)
	await _frames(2)
	_fin()


## The inset of a button's caption inside the button: half the box minus the text, wide and tall.
func _rs_text_inset(b: Button) -> Vector2:
	var font: Font = b.get_theme_font("font")
	var fs: int = b.get_theme_font_size("font_size")
	var text_size: Vector2 = Vector2(font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x, font.get_height(fs))
	return (b.size - text_size) * 0.5


# goal final UI polish 12/6
## At 720x1280 each Shop tab caption, each visible row control and the quick-buy Buy button keep 12 px between the text (or control) and its box edge.
func t_shop_tabs_rows_and_quickbuy_button_keep_12px_of_padding_at_720x1280() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	await _frames(6)
	var bar: Control = m.find_child("QuickBuy", true, false) as Control
	var btn: Button = m.find_child("QuickBuyButton", true, false) as Button
	ck(bar != null and btn != null and bar.is_visible_in_tree(), "step quick-buy: the bar shows on the farm view")
	if bar != null and btn != null and bar.is_visible_in_tree():
		var inset: Vector2 = _rs_text_inset(btn)
		ck(inset.x >= RS_PAD - 0.01 and inset.y >= RS_PAD - 0.01, "step quick-buy: Buy's text keeps %d px inside the button (is %s)" % [int(RS_PAD), str(inset)])
		var br: Rect2 = bar.get_global_rect()
		var r: Rect2 = btn.get_global_rect()
		ck(br.end.x - r.end.x >= RS_PAD - RS_EPS, "step quick-buy: Buy %s is %d px from the bar's right edge %s" % [str(r), int(RS_PAD), str(br)])
		ck(r.position.y - br.position.y >= RS_PAD - RS_EPS and br.end.y - r.end.y >= RS_PAD - RS_EPS, "step quick-buy: Buy %s has %d px above and below inside the bar %s" % [str(r), int(RS_PAD), str(br)])
	var shop: Node = m.find_child("ShopPanel", true, false)   # untyped: a ShopUI type compiled shop_ui.gd before the autoloads (Economy) existed
	if shop == null:
		ck(false, "step find: ShopPanel exists")
		_fin()
		return
	shop.call("set_sheet_open", true)
	await _sheet_settle()
	await _frames(3)
	for key in PT_TAB_KEYS:
		var tab: Button = m.find_child("Tab" + key, true, false) as Button
		if tab == null:
			ck(false, "step tabs: Tab%s exists" % key)
			continue
		var ti: Vector2 = _rs_text_inset(tab)
		ck(ti.x >= RS_PAD - 0.01 and ti.y >= RS_PAD - 0.01, "step tabs: '%s' keeps %d px inside its tab (is %s)" % [tab.text, int(RS_PAD), str(ti)])
		ck(tab.get_theme_font_size("font_size") >= 28, "step tabs: Tab%s text is at least 28 px (the tab size kept since the 11/23 play-test; five tabs at 32 + 12 px pad do not fit 672 px)" % key)
	var holder: Node = m.find_child("ShopRows", true, false)
	for key in ["Bees", "Hive", "Machines", "Sales", "Habitat"]:   # spec 0.4 item 13: Machines and Sales hold the rows that left Hive
		(m.find_child("Tab" + key, true, false) as Button).pressed.emit()
		await _frames(3)
		var rows_seen: int = 0
		for row in holder.get_children():
			if not (row is Control) or not String(row.name).begins_with("Row_") or not (row as Control).is_visible_in_tree():
				continue
			rows_seen += 1
			var rr: Rect2 = (row as Control).get_global_rect()
			# 12 px at the sides; 4 px top and bottom (12/6: the Hive tab's five rows fill the sheet, so vertical padding was traded for no scrolling)
			var inner: Rect2 = rr.grow_individual(-RS_PAD + RS_EPS, -4.0 + RS_EPS, -RS_PAD + RS_EPS, -4.0 + RS_EPS)
			for c in row.find_children("*", "Control", true, false):
				var cc: Control = c as Control
				if cc.is_visible_in_tree() and cc.get_global_rect().size != Vector2.ZERO:
					ck(inner.encloses(cc.get_global_rect()), "step rows %s: %s in %s keeps %d px from the row's edge (%s in %s)" % [key, cc.name, row.name, int(RS_PAD), str(cc.get_global_rect()), str(rr)])
			var buy: Button = row.find_child("UpgradeButton", true, false) as Button
			if buy != null:
				var bi: Vector2 = _rs_text_inset(buy)
				ck(bi.x >= RS_PAD - 0.01, "step rows %s: '%s' keeps %d px inside %s's Buy button (is %s)" % [key, buy.text, int(RS_PAD), row.name, str(bi.x)])
		ck(rows_seen > 0, "step rows %s: the tab shows rows" % key)
	shop.call("set_sheet_open", false)
	await _frames(3)
	_fin()
