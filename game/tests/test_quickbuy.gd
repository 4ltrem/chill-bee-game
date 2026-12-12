extends "res://tests/test_helpers_8.gd"

# Quinn: 0.3.2 item 6 (bottom slot A: the quick-buy bar), written from game/specs/0.3.2-tests-and-quick-buy.md item 6 before the code.
# Expected rows, prices and unlocks are computed from the config (test_helpers_8.gd); every tap is a real mouse event; Buy is a one-tap action (only "twice").


## With shop_layout 1 and bottom_slot 1 the bar shows the unlocked, not-maxed row of lowest price (tie: earlier row), its name and price as the Shop row reads
## them, in English and French, as every purchase moves the choice; it hides when no row is left.
# goal T6.1
func t_quickbuy_shows_lowest_price_row_name_and_price_en_fr_hides_when_none_left() -> void:
	var e: Node = _eco()
	for lang in ["en", "fr"]:
		var m: Node = await _qb_farm(lang)
		if m == null:
			_fin()
			return
		e.call("reset")
		await _frames(3)
		var seen: Array = []
		var step: int = 0
		while step < 400:
			step += 1
			var n: String = _qb_next()
			if n != "" and not seen.has(n):
				seen.append(n)
			var probs: Array = _qb_problems(m, lang)
			eq(probs, [], "%s step %d (next=%s): the bar matches the spec" % [lang, step, n])
			if n == "" or not probs.is_empty():
				break
			e.call("set_level", n, int(e.call("level", n)) + 1)
			await _frames(2)
		ck(_qb_next() == "", "%s step end: every row is used up" % lang)
		ck(not _qb_shown(m), "%s step end: the bar hides when no row is left" % lang)
		ck(seen.size() >= 3, "%s: the bar moved through at least three rows (saw %s)" % [lang, str(seen)])
		_pt_drop(m)
	e.call("reset")
	_fin()


## Lowest price wins over Shop order; a tie goes to the earlier row, and the next one shows after it is used up.
# goal T6.1
func t_quickbuy_cheaper_later_row_wins_tie_goes_to_earlier_row() -> void:
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	e.call("reset")
	for id in QB_IDS:
		if id != "swarm" and id != "flight":
			e.call("set_level", id, _qb_max(id))   # only the first two rows stay open
	await _frames(3)
	_set_cfg("flight_base_cost", float(cv("swarm_base_cost")))
	e.call("set_level", "swarm", 0)   # a signal for the bar to look again
	await _frames(3)
	eq(_qb_cost("flight"), _qb_cost("swarm"), "step tie: the two prices are equal")
	eq(_qb_next(), "swarm", "step tie: the earlier row is the expected next")
	eq(_qb_problems(m, "en"), [], "step tie: the bar shows the earlier row (Swarm)")
	_set_cfg("flight_base_cost", float(_qb_cost("swarm")) - 1.0)
	e.call("set_level", "swarm", 0)
	await _frames(3)
	eq(_qb_next(), "flight", "step cheaper: the later row is cheaper")
	eq(_qb_problems(m, "en"), [], "step cheaper: the bar shows the cheaper later row (Flight)")
	_set_cfg("flight_base_cost", float(cv("swarm_base_cost")))
	e.call("set_level", "swarm", _qb_max("swarm"))
	await _frames(3)
	eq(_qb_next(), "flight", "step used up: the tied row comes next")
	eq(_qb_problems(m, "en"), [], "step used up: the bar shows the next row (Flight)")
	e.call("reset")
	_fin()


## Buy runs the Shop's purchase: money, level, the next upgrade shown. Three buys, twice from a new farm.
# goal T6.1
func t_quickbuy_buy_pays_levels_up_and_shows_next_twice() -> void:
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	for run in [1, 2]:
		e.call("reset")
		await _frames(3)
		_qb_money(1000000000)
		for i in 3:
			var L: String = "run %d buy %d" % [run, i + 1]
			var n: String = _qb_next()
			var price: int = _qb_cost(n)
			var lvl: int = int(e.call("level", n))
			var money0: int = int(e.get("money"))
			ck(_qb_shown(m) and _qb_btn(m) != null and not _qb_btn(m).disabled, "%s step before: the bar shows and Buy is enabled" % L)
			if _qb_btn(m) == null:
				break
			await _pt_tap(_qb_btn(m))
			eq(int(e.get("money")), money0 - price, "%s step tap: the Shop's price left the money (%s)" % [L, n])
			eq(int(e.call("level", n)), lvl + 1, "%s step tap: the row's level went up by one (%s)" % [L, n])
			eq(_qb_problems(m, "en"), [], "%s step after: the bar shows the next upgrade" % L)
	e.call("reset")
	_fin()


## Buy is greyed below the price (a real tap buys nothing), enabled at the price. Twice.
# goal T6.1
func t_quickbuy_buy_greyed_below_price_twice() -> void:
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		var n: String = _qb_next()
		var price: int = _qb_cost(n)
		_qb_money(price - 1)
		await _frames(3)
		var btn: Button = _qb_btn(m)
		if btn == null:
			break
		ck(btn.disabled, "%s step below: Buy is greyed one under the price" % L)
		await _pt_tap(btn)
		eq(int(e.call("level", n)), 0, "%s step below: a tap buys nothing" % L)
		eq(int(e.get("money")), price - 1, "%s step below: the money is unchanged" % L)
		_qb_money(price)
		await _frames(3)
		ck(not btn.disabled, "%s step at price: Buy is enabled" % L)
		await _pt_tap(btn)
		eq(int(e.call("level", n)), 1, "%s step at price: a tap buys the row" % L)
	e.call("reset")
	_fin()


## A patch planted from the bar: patch, Health, and its toast shows at once, seen, for toast_seconds; the planting that reaches thriving shows only the bumble toast. Twice.
# goal T6.1
func t_quickbuy_patch_from_bar_health_toast_at_once_seen_twice() -> void:
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	_set_cfg("patch_base_cost", 1.0)   # the cheapest row, so the bar offers the patch
	var e: Node = _eco()
	var slots: Node = _nn(m, "PatchSlots")
	if slots == null:
		_fin()
		return
	var per: int = int(cv("habitat_health_per_patch"))
	var secs: float = float(cv("toast_seconds"))
	var o: Node = _vic_overlay(m)
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		_qb_money(1000000000)
		e.call("set_level", "plant_patch", 0)
		await _frames(3)
		eq(_qb_next(), "plant_patch", "%s step start: the patch is the cheapest open row" % L)
		var planted0: int = int(slots.call("planted_count"))
		var health0: int = int(e.get("habitat_health"))
		var want: String = TranslationServer.translate("toast_patch_planted")
		var w: Dictionary = _cb_watch(m)
		await _pt_tap(_qb_btn(m))
		eq(int(slots.call("planted_count")), planted0 + 1, "%s step tap: one more patch is planted" % L)
		eq(int(e.get("habitat_health")), mini(health0 + per, int(cv("habitat_health_max"))), "%s step tap: Health is up by habitat_health_per_patch" % L)
		ck(await _until(func() -> bool: return _cb_toast_text(m) == want, 1.0), "%s step toast: toast_patch_planted shows at once (got '%s')" % [L, _cb_toast_text(m)])
		eq(_cb_toast_unseen(m), [], "%s step toast: the toast is seen" % L)
		ck(await _until(func() -> bool: return _cb_toast_text(m) == "", secs + 2.0), "%s step end: the toast goes" % L)
		_cb_unwatch(w)
		var span: Array = _cb_span(w, want)
		if span.size() == 2:
			near(float(span[1]) - float(span[0]), secs, 0.2 + float(w["step"]), "%s step span: the toast shows toast_seconds" % L)
		else:
			ck(false, "%s step span: the patch toast was never logged" % L)
		# the last patch: Health one planting short of thriving -> only the bumble toast
		e.call("reset")
		await _frames(3)
		_qb_money(1000000000)
		e.call("add_habitat", int(cv("habitat_thriving")) - per - int(e.get("habitat_health")))
		await _frames(3)
		var bumble: String = TranslationServer.translate("toast_bumble_visitor")
		var w2: Dictionary = _cb_watch(m)
		await _pt_tap(_qb_btn(m))
		ck(await _until(func() -> bool: return _cb_toast_text(m) == bumble, 1.0), "%s step bumble: toast_bumble_visitor shows at once (got '%s')" % [L, _cb_toast_text(m)])
		await _wait(secs * 0.5)
		_cb_unwatch(w2)
		eq(_cb_texts(w2), [bumble], "%s step bumble: only the bumble toast showed" % L)
		if o != null and _vic_shown(o) and o.has_method("close"):
			o.call("close")
	e.call("reset")
	_fin()


## A patch planted from the bar ends the hint for good, as one planted from the Shop does (the bar shows while the hint does).
# goal T6.1
func t_quickbuy_patch_from_bar_ends_hint() -> void:
	_set_cfg("shop_layout", 1)
	_set_cfg("bottom_slot", 1)
	var m: Node = await _hi_launch()
	if m == null:
		_fin()
		return
	_set_cfg("patch_base_cost", 1.0)
	_full_hive_frozen(_nn(m, "Hive"))
	ck(await _hi_wait_key("hint_harvest", 5.0), "step start: the full hive shows hint_harvest (got '%s')" % _hi_key())
	_qb_money(1000000000)
	await _frames(3)
	eq(_qb_next(), "plant_patch", "step start: the patch is the cheapest open row")
	ck(_qb_shown(m), "step start: the bar shows while the hint does")
	if _qb_btn(m) != null:
		await _pt_tap(_qb_btn(m))
	await _frames(4)
	eq(int(_eco().call("level", "plant_patch")), 1, "step tap: the bar planted the first patch")
	eq(_hi_key(), "", "step planted: the hint ends")
	await _frames(8)
	ck((_hi_n("ForkIcon") as Control).is_visible_in_tree(), "the fork still shows")
	eq(_hi_key(), "", "step planted: for good (no hint_harvest although the fork shows)")
	_fin()


## Hidden in both zooms, with the Shop, Settings or Journal panel open (back after Close), under the welcome and the victory overlays. Panels twice.
# goal T6.1
func t_quickbuy_hidden_in_zooms_panels_and_overlays_twice() -> void:
	var e: Node = _eco()
	for run in [1, 2]:
		var L: String = "run %d" % run
		var m: Node = await _qb_farm()
		if m == null:
			_fin()
			return
		e.call("reset")
		await _frames(3)
		ck(_qb_shown(m), "%s step farm: the bar shows on the uncovered farm view" % L)
		if _qb_btn(m) != null:
			eq(_pt_covers(_qb_btn(m), _qb_btn(m).get_global_rect().get_center()), [], "%s step farm: nothing draws over Buy (seen)" % L)
		ck(await _pt_open_shop(m), "%s step Shop: a real tap on ShopButton opens the sheet" % L)
		ck(not _qb_shown(m), "%s step Shop: hidden with the Shop sheet open" % L)
		await _pt_close_shop(m)
		ck(_qb_shown(m), "%s step Shop: back after Close" % L)
		await _pt_tap(_nn(m, "SettingsButton") as Control)
		ck((_nn(m, "SettingsPanel") as Control).is_visible_in_tree() and not _qb_shown(m), "%s step Settings: hidden with the Settings panel open" % L)
		await _pt_tap(_nn(m, "SettingsCloseButton") as Control)
		ck(_qb_shown(m), "%s step Settings: back after Close" % L)
		e.call("add_habitat", int(cv("habitat_thriving")))
		await _frames(3)
		await _pt_tap(_nn(m, "JournalButton") as Control)
		ck((_nn(m, "JournalPanel") as Control).is_visible_in_tree() and not _qb_shown(m), "%s step Journal: hidden with the Journal panel open" % L)
		await _pt_tap(_nn(m, "JournalCloseButton") as Control)
		ck(_qb_shown(m), "%s step Journal: back after Close" % L)
		e.call("reset")
		_pt_drop(m)
	var z: Dictionary = await _zoom_open_main()
	if not z.is_empty():
		ck(int(z["m"].get("zoom")) != 0 and _qb_bar(z["m"]) != null and not _qb_shown(z["m"]), "first zoom: the bar is hidden")
		_pt_drop(z["m"])
	var s: Dictionary = await _second_stop_with_capped()
	if not s.is_empty():
		ck(bool(s["m"].call("at_second_stop")) and _qb_bar(s["m"]) != null and not _qb_shown(s["m"]), "second stop: the bar is hidden")
	_fin()


## Under the welcome overlay the bar is hidden (shown after Play); under the victory overlay too (shown after its button). Each on a new farm, twice.
# goal T6.1
func t_quickbuy_hidden_under_welcome_and_victory_overlays_twice() -> void:
	var e: Node = _eco()
	for run in [1, 2]:
		var L: String = "run %d" % run
		var m: Node = await _qb_farm("en", {"show_welcome": true})
		if m == null:
			_fin()
			return
		var ov: Node = _wl_overlay(m)
		ck(ov != null, "%s step welcome: the welcome overlay is up" % L)
		ck(not _qb_shown(m), "%s step welcome: the bar is hidden under the welcome overlay" % L)
		if ov != null and not _wl_buttons(ov).is_empty():
			await _pt_tap(_wl_buttons(ov)[0] as Control)
		await _frames(8)
		ck(_qb_shown(m), "%s step Play: the bar shows once the welcome is gone" % L)
		_pt_drop(m)
		_set_cfg("show_welcome", false)
		m = await _qb_farm("en")
		var o: Node = _vic_overlay(m)
		if o == null:
			_fin()
			return
		e.call("reset")
		await _frames(3)
		ck(_qb_shown(m), "%s step victory: the bar shows before the victory" % L)
		_vic_thrive()
		ck(await _until(func() -> bool: return _vic_shown(o), float(cv("toast_seconds")) + float(cv("victory_delay_seconds")) + 4.0), "%s step victory: the overlay shows" % L)
		await _frames(3)   # the bar re-syncs on the frame after the overlay shows
		ck(not _qb_shown(m), "%s step victory: the bar is hidden under the victory overlay; diag: bar visible %s, overlay showing %s, farm_view_idle %s" % [L, str(_qb_bar(m).is_visible_in_tree()), str(_vic_shown(o)), str(m.call("farm_view_idle"))])
		var vb: Control = o.find_child("VictoryButton", true, false) as Control
		if vb != null:
			await _pt_tap(vb)
		await _frames(8)
		ck(not _vic_shown(o) and _qb_shown(m), "%s step close: the victory closed and the bar shows again" % L)
		e.call("reset")
		_pt_drop(m)
	_fin()


## At 720 x 1280, with Harvest, Spin and Sell showing and a hint: the bar is whole on screen, left of ShopButton, in the lower half, its Buy at least MIN_TOUCH tall
## with 28 px text, and it clears ShopButton, Sell, the hive count and the hint bubble; at thriving with a toast showing it clears the JournalButton and the toast.
# goal T6.1
func t_quickbuy_clears_shop_journal_sell_hive_count_toast_and_hint_at_720() -> void:
	_set_cfg("shop_layout", 1)
	_set_cfg("bottom_slot", 1)
	var m: Node = await _hi_launch()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	await _qb_all_anchors(m)
	ck(await _until(func() -> bool: return _hi_key() != "", 5.0), "step start: a hint bubble shows (got '%s')" % _hi_key())   # any step: the hint advances with the player's taps
	_qb_money(1000000000)
	await _frames(3)
	var bar: Control = _qb_bar(m)
	var btn: Button = _qb_btn(m)
	if bar == null or btn == null or not _qb_shown(m):
		ck(false, "the bar shows on the farm view")
		_fin()
		return
	var r: Rect2 = bar.get_global_rect()
	var vp: Rect2 = _cb_viewport()
	ck(vp.encloses(r), "the bar %s is whole on the %s screen" % [str(r), str(vp.size)])
	ck(r.get_center().y > vp.size.y * 0.5, "the bar is at the bottom of the view")
	var sb: Control = _nn(m, "ShopButton") as Control
	ck(sb != null and r.end.x <= sb.get_global_rect().position.x + 0.5, "the bar %s sits left of ShopButton" % str(r))
	ck(btn.size.y >= FloatingIcon.MIN_TOUCH.y, "Buy is at least %d px tall (V11), is %s" % [int(FloatingIcon.MIN_TOUCH.y), str(btn.size.y)])
	eq(btn.get_theme_font_size("font_size"), PT_TAB_FONT, "Buy's text is 28 px (V12)")
	eq(_qb_clear_problems(r, ["ShopButton", "SellIcon", "HiveCountLabel", "HintBubble"], m), [], "step anchors: the bar clears the Shop button, Sell, the hive count and the hint bubble")
	# thriving: the Journal icon shows, and a purchase queues a toast that shows on the uncovered farm view
	e.call("add_habitat", int(cv("habitat_thriving")))
	e.call("buy", "plant_patch")
	ck(await _until(func() -> bool: return _cb_toast_text(m) != "", 3.0), "step toast: a toast shows")
	r = bar.get_global_rect()
	ck(_qb_shown(m), "step toast: the bar still shows with the toast")
	eq(_qb_clear_problems(r, ["JournalButton", "PhaseToast"], m), [], "step toast: the bar clears the Journal icon and the showing toast")
	_fin()


## "bottom_slot = 0" or "shop_layout = 0" (each on its own scene): the bar never shows, whatever is bought; the positive control shows it.
# goal T6.1
func t_quickbuy_never_shows_with_bottom_slot_zero_or_shop_layout_zero() -> void:
	var e: Node = _eco()
	var m0: Node = await _qb_farm()
	if m0 == null:
		_fin()
		return
	ck(_qb_shown(m0), "positive control: with bottom_slot 1 and shop_layout 1 the bar shows")
	_pt_drop(m0)
	for over in [{"bottom_slot": 0}, {"shop_layout": 0}]:
		var L: String = str(over)
		var m: Node = await _qb_farm("en", over)
		if m == null:
			_fin()
			return
		e.call("reset")
		_qb_money(1000000000)
		var shown: bool = false
		for i in 12:
			if i == 6:
				e.call("buy", "swarm")
			await process_frame
			shown = shown or _qb_shown(m)
		ck(not shown, "%s: the bar never shows" % L)
		_pt_drop(m)
	e.call("reset")
	_fin()


## The Dev button "Bottom slot" switches bottom_slot between 0 and 1, shows the current value, and the bar follows. Twice.
# goal T6.1
func t_dev_bottom_slot_button_switches_bar_and_shows_value_twice() -> void:
	_set_dev_mode(true)
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	ck(_cb_dev_button(m, "Bottom slot") != null, "the Dev panel has a 'Bottom slot' button")
	for run in [1, 2]:
		var L: String = "run %d" % run
		for want in [0, 1]:
			var b: Button = _cb_dev_button(m, "Bottom slot")
			if b == null:
				_fin()
				return
			b.pressed.emit()
			await _frames(4)
			eq(int(cv("bottom_slot")), want, "%s step press: bottom_slot is %d" % [L, want])
			ck(_qb_shown(m) == (want == 1), "%s step press: the bar %s" % [L, "shows" if want == 1 else "is hidden"])
			var b2: Button = _cb_dev_button(m, "Bottom slot")
			ck(b2 != null and b2.text.find(str(want)) >= 0, "%s step press: the button shows the value %d (text '%s')" % [L, want, b2.text if b2 != null else ""])
	_fin()


## T6.2: no QuickBuyPrice node; QuickBuyButton's text is the row's price (as the Shop row's Buy), in English and French (the French order differs).
# goal T6.2
func t_quickbuy_has_no_price_node_button_text_is_the_price_en_fr() -> void:
	var texts: Dictionary = {}
	for lang in ["en", "fr"]:
		var m: Node = await _qb_farm(lang)
		if m == null:
			_fin()
			return
		_eco().call("reset")
		await _frames(3)
		eq(m.find_child("QuickBuyPrice", true, false), null, "%s: there is no QuickBuyPrice node" % lang)
		var btn: Button = _qb_btn(m)
		var n: String = _qb_next()
		ck(btn != null and _qb_shown(m), "%s: the bar shows" % lang)
		if btn != null:
			texts[lang] = btn.text
			eq(_cb_digits(btn.text), _qb_cost(n), "%s: the button's text '%s' is the price of %s" % [lang, btn.text, n])
			eq(_qb_problems(m, lang), [], "%s: the button reads as the Shop row's Buy" % lang)
		_pt_drop(m)
	ck(texts.has("en") and texts.has("fr") and texts["en"] != texts["fr"], "the French price order differs from English (%s)" % str(texts))
	_fin()


## 0.3.5 play-test 12/6: in English and French every upgrade's quick_note is one line in the bar: QuickBuyName does not wrap, its minimum width fits its rect and it is one line tall.
func t_quickbuy_every_quick_note_fits_one_line_in_the_bar_en_fr() -> void:
	for lang in ["en", "fr"]:
		var m: Node = await _qb_farm(lang)
		if m == null:
			_fin()
			return
		_eco().call("reset")
		await _frames(3)
		_qb_money(1000000000)
		await _frames(3)
		var nm: Label = m.find_child("QuickBuyName", true, false) as Label
		var bar: Control = _qb_bar(m)
		ck(nm != null and bar != null and _qb_shown(m), "%s: the bar and QuickBuyName show" % lang)
		if nm == null or bar == null:
			continue
		eq(nm.autowrap_mode, TextServer.AUTOWRAP_OFF, "%s: QuickBuyName does not wrap" % lang)
		for id in QB_IDS:
			var text: String = _qb_quick_note(id)
			ck(text != "" and not text.begins_with("quick_note_"), "%s %s: the quick_note is translated ('%s')" % [lang, id, text])
			nm.text = text
			await _frames(3)
			ck(nm.get_combined_minimum_size().x <= nm.size.x + 0.5, "%s %s: '%s' needs %s px, the label is %s px wide" % [lang, id, text, str(nm.get_combined_minimum_size().x), str(nm.size.x)])
			eq(nm.get_line_count(), 1, "%s %s: '%s' is one line" % [lang, id, text])
			ck(_cb_viewport().encloses(bar.get_global_rect()), "%s %s: the bar %s stays whole on screen (diag: viewport %s, bar local pos %s, bar min %s, label size %s min %s, text '%s')" % [lang, id, str(bar.get_global_rect()), str(_cb_viewport()), str(bar.position), str(bar.get_combined_minimum_size()), str(nm.size), str(nm.get_combined_minimum_size()), text])
		_pt_drop(m)
	_fin()


## 0.3.5 play-test 12/6: QuickBuyTitle reads the offered row's name (28 px) in English and French, and sits above the PreviewTile, left-aligned over it.
func t_quickbuy_title_reads_the_row_name_en_fr_above_the_preview() -> void:
	var keys: Dictionary = (load("res://scripts/shop_ui.gd") as GDScript).get_script_constant_map()["NAME_KEYS"]
	for lang in ["en", "fr"]:
		var m: Node = await _qb_farm(lang)
		if m == null:
			_fin()
			return
		_eco().call("reset")
		await _frames(3)
		_qb_money(1000000000)
		await _frames(3)
		var title: Label = m.find_child("QuickBuyTitle", true, false) as Label
		var tile: Control = _qb_bar(m).find_child("PreviewTile", true, false) as Control if _qb_bar(m) != null else null
		ck(title != null and tile != null and _qb_shown(m), "%s: QuickBuyTitle, PreviewTile and the bar exist" % lang)
		if title == null or tile == null:
			continue
		var n: String = _qb_next()
		eq(title.text, _cb_tr(str(keys[n]), lang), "%s: QuickBuyTitle reads the name of '%s'" % [lang, n])
		eq(title.get_theme_font_size("font_size"), PT_TAB_FONT, "%s: the title is 28 px (V12)" % lang)
		ck(title.get_global_rect().end.y <= tile.get_global_rect().position.y + 0.5, "%s: the title %s is above the preview %s" % [lang, str(title.get_global_rect()), str(tile.get_global_rect())])
		ck(absf(title.get_global_rect().position.x - tile.get_global_rect().position.x) <= 1.0, "%s: the title is left-aligned over the preview" % lang)
		await _pt_tap(_qb_btn(m))   # a buy moves the title to the next upgrade
		await _frames(3)
		var n2: String = _qb_next()
		if n2 != "":
			eq(title.text, _cb_tr(str(keys[n2]), lang), "%s: after a buy QuickBuyTitle reads '%s'" % [lang, n2])
		_pt_drop(m)
	_eco().call("reset")
	_fin()


## 0.3.5 play-test 12/6: JournalButton and ShopButton have no text, a drawn glyph child, at least 120 x 120 (V11), and their rects do not overlap.
func t_journal_and_shop_buttons_have_no_text_a_glyph_120_px_and_do_not_overlap() -> void:
	for lang in ["en", "fr"]:
		var m: Node = await _qb_farm(lang)
		if m == null:
			_fin()
			return
		await _frames(5)
		var rects: Array = []
		for nm in ["JournalButton", "ShopButton"]:
			var b: Button = _nn(m, nm) as Button
			ck(b != null, "%s: %s exists" % [lang, nm])
			if b == null:
				continue
			eq(b.text, "", "%s: %s has no text" % [lang, nm])
			ck(b.get_node_or_null("HudGlyph") != null, "%s: %s has a drawn glyph child" % [lang, nm])
			ck(b.size.x >= 120.0 - 0.5 and b.size.y >= 120.0 - 0.5, "%s: %s is at least 120 x 120 (is %s)" % [lang, nm, str(b.size)])
			rects.append(b.get_global_rect())
		if rects.size() == 2:
			ck(not (rects[0] as Rect2).intersects(rects[1] as Rect2), "%s: Journal %s and Shop %s do not overlap" % [lang, str(rects[0]), str(rects[1])])
			ck(_cb_viewport().encloses(rects[1] as Rect2), "%s: the Shop button %s is on screen" % [lang, str(rects[1])])
		_pt_drop(m)
	_fin()


## T18.1 (0.3.3 item 18): QuickBuyName is the offered row's RowNote (not its name), in English and French; after a Buy it is the new row's RowNote; the button stays the price. Twice.
# goal T18.1
func t_quickbuy_name_label_is_row_note_not_row_name_en_fr_after_buy_twice() -> void:
	var e: Node = _eco()
	for run in [1, 2]:
		for lang in ["en", "fr"]:
			var L: String = "run %d %s" % [run, lang]
			var m: Node = await _qb_farm(lang)
			if m == null:
				_fin()
				return
			e.call("reset")
			await _frames(3)
			_qb_money(1000000000)
			await _frames(3)
			var seen: Array = []
			var moved: Array = []
			for i in 15:
				var n: String = _qb_next()
				if n == "":
					break
				var S: String = "%s buy %d (%s)" % [L, i + 1, n]
				var nm: Label = m.find_child("QuickBuyName", true, false) as Label
				var row: Node = m.find_child("Row_" + n, true, false)
				var note: Label = row.find_child("RowNote", true, false) as Label if row != null else null
				ck(nm != null and note != null and _qb_shown(m), "%s step before: QuickBuyName, the row's RowNote and the bar exist" % S)
				if nm == null or note == null:
					break
				seen.append(note.text)
				ck(note.text != "", "%s step before: the row's RowNote has text" % S)
				var short_note: String = _qb_quick_note(n)
				ck(short_note != "" and short_note != note.text, "%s step before: the short quick_note differs from the RowNote ('%s')" % [S, short_note])
				eq(nm.text, short_note, "%s step before: QuickBuyName is the short quick_note (0.3.5 play-test)" % S)
				ck(nm.is_visible_in_tree(), "%s step before: QuickBuyName shows" % S)
				var name_label: Label = row.find_child("NameLabel", true, false) as Label   # the row's own name (no ShopUI class reference: it compiles shop_ui.gd before the Economy autoload)
				var row_name: String = name_label.text if name_label != null else ""
				ck(nm.text != row_name, "%s step before: QuickBuyName is not the row's name '%s'" % [S, row_name])
				eq(_cb_digits(_qb_btn(m).text), _qb_cost(n), "%s step before: the button's text is the price" % S)
				await _pt_tap(_qb_btn(m))
				await _frames(3)
				var n2: String = _qb_next()
				if n2 == "":
					break
				moved.append(n != n2)
				var row2: Node = m.find_child("Row_" + n2, true, false)
				var note2: Label = row2.find_child("RowNote", true, false) as Label if row2 != null else null
				if note2 != null:
					eq(nm.text, _qb_quick_note(n2), "%s step after: QuickBuyName is the new row's quick_note (%s)" % [S, n2])
				eq(_cb_digits(_qb_btn(m).text), _qb_cost(n2), "%s step after: the button's text is the new price" % S)
				if n != n2:
					break
			ck(moved.has(true), "%s: the bar moved to a different upgrade within 15 buys, so a stale _next would show (diag: moved=%s)" % [L, str(moved)])
			_pt_drop(m)
	e.call("reset")
	_fin()
