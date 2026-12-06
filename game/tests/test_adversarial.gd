extends "res://tests/test_helpers_10.gd"

# Quinn: 0.3.2 item 5 (the adversarial QA pass), written from game/specs/0.3.2-tests-and-quick-buy.md item 5 before the code.
# One test per attack family, through real input at 720 x 1280, with show_hint off and on (the two passes are the "twice"). Each assert names its step.
# Where the spec does not say the right behaviour the test asserts only what any state must satisfy (one panel at a time, the camera where the state says, the game
# still operable, money never negative, nothing paid twice); the rest is an open question for the designer in the report.


## Two presses on Shop, Settings and Journal in one frame and in two frames: at most one panel, never the bar over it, one Close tap closes it, one press still opens it.
# goal T5.1
func t_adv_double_tap_shop_settings_journal_same_frame_and_two_frames_hint_off_on_twice() -> void:
	var e: Node = _eco()
	for hint in [false, true]:
		for same in [true, false]:
			var m: Node = await _adv_farm(hint)
			if m == null:
				_fin()
				return
			e.call("reset")
			await _frames(3)
			e.call("add_habitat", int(cv("habitat_thriving")))   # the Journal icon shows
			await _frames(3)
			for t in ADV_PANELS:
				var L: String = "hint %s, %s, %s" % [str(hint), "one frame" if same else "two frames", t[0]]
				var icon: Control = _nn(m, t[0]) as Control
				var close: Control = _nn(m, t[2]) as Control
				if icon == null or close == null:
					continue
				ck(icon.is_visible_in_tree(), "%s step start: the icon shows" % L)
				await _adv_pair(icon, same)
				eq(_adv_panel_problems(m, L + " step pair"), [], "%s step pair: the panels are consistent" % L)
				for open in _adv_open_panels(m):
					ck(open == t[1], "%s step pair: only its own panel may be open (got %s)" % [L, open])
				if _adv_open_panels(m).has(t[1]):
					await _pt_tap(close)
				ck(_adv_open_panels(m).is_empty(), "%s step Close: one Close tap leaves no panel open" % L)
				await _pt_tap(icon)
				ck(_adv_open_panels(m).has(t[1]), "%s step again: one press still opens it" % L)
				await _pt_tap(close)
				ck(_adv_open_panels(m).is_empty(), "%s step again: closed" % L)
			_pt_drop(m)
	e.call("reset")
	_fin()


## Two presses on Skip and on Buy: Skip is free and Health stays within its max; Buy with one less than the price buys nothing, with exactly the price buys once (money 0, never negative).
# goal T5.1
func t_adv_double_tap_skip_and_buy_exact_price_and_one_less_hint_off_on_twice() -> void:
	var e: Node = _eco()
	for hint in [false, true]:
		for same in [true, false]:
			var L: String = "hint %s, %s" % [str(hint), "one frame" if same else "two frames"]
			var m: Node = await _adv_farm(hint)
			if m == null:
				_fin()
				return
			e.call("reset")
			await _frames(3)
			var n: String = _qb_next()
			var price: int = _qb_cost(n)
			var btn: Button = _qb_btn(m)
			if btn == null:
				ck(false, "%s: no QuickBuyButton" % L)
				_pt_drop(m)
				continue
			_qb_money(price - 1)
			await _frames(3)
			await _adv_pair(btn, same)
			eq(int(e.call("level", n)), 0, "%s step one less: two presses buy nothing (%s)" % [L, n])
			eq(int(e.get("money")), price - 1, "%s step one less: the money is unchanged" % L)
			_qb_money(price)
			await _frames(3)
			await _adv_pair(btn, same)
			eq(int(e.call("level", n)), 1, "%s step exact: two presses with exactly the price buy once (%s)" % [L, n])
			eq(int(e.get("money")), 0, "%s step exact: the price left, no second purchase" % L)
			ck(int(e.get("money")) >= 0, "%s step exact: money is never negative" % L)
			# Skip: free, Health within its max, no second planting
			e.call("reset")
			await _frames(3)
			_qb_money(0)
			var skip: Control = _nn(m, "SkipIcon") as Control
			if skip != null and skip.is_visible_in_tree():
				await _adv_pair(skip, same)
				ck(int(e.get("habitat_health")) >= int(cv("habitat_thriving")), "%s step Skip: Health reaches thriving" % L)
				ck(int(e.get("habitat_health")) <= int(cv("habitat_health_max")), "%s step Skip: Health stays within its max" % L)
				eq(int(e.get("money")), 0, "%s step Skip: it is free" % L)
				ck(int(e.call("level", "plant_patch")) <= int(cv("patch_slots")), "%s step Skip: no more patches than slots" % L)
			else:
				ck(false, "%s step Skip: the Skip icon shows on a new farm" % L)
			_pt_drop(m)
	e.call("reset")
	_fin()


## Two presses on Sell, then on the summary's OK: the truck is paid once (the same as one press on a twin scene) and OK closes the summary.
# goal T5.1
func t_adv_double_tap_sell_and_summary_ok_pays_once_hint_off_on_twice() -> void:
	var e: Node = _eco()
	for hint in [false, true]:
		var gains: Array = []
		for presses in [1, 2]:
			var L: String = "hint %s, %d press(es)" % [str(hint), presses]
			_set_cfg("show_hint", hint)
			_portrait()
			var m: Node = await _mk_main()
			if m == null:
				_fin()
				return
			var p: Dictionary = _parts(m)
			if p.is_empty():
				_fin()
				return
			e.call("reset")
			var tk: Node = p["Truck"]
			var n: int = 0
			while not bool(tk.call("can_sell")) and n < 200:
				tk.call("receive_jar")
				n += 1
			await _frames(4)
			ck(bool(tk.call("can_sell")), "%s step start: the truck is full and home" % L)
			var money0: int = int(e.get("money"))
			var sell: Control = p["SellIcon"] as Control
			ck(sell.is_visible_in_tree(), "%s step start: Sell shows" % L)
			if presses == 1:
				await fi.tap_at(sell.get_global_rect().get_center())
				await _frames(3)
			else:
				await _adv_pair(sell, true)
			ck(await _until(func() -> bool: return bool(tk.get("away")), 3.0), "%s step Sell: the truck left" % L)
			tk.set("trip_elapsed", float(tk.call("trip_seconds")) - 0.05); tk.call("advance", 0.1)   # 0.3.5 row 3: money is credited on return
			gains.append(int(e.get("money")) - money0)
			ck(int(e.get("money")) > money0, "%s step Sell: the truck was paid" % L)
			var modal: Node = p["SummaryModal"]
			ck(await _until(func() -> bool: return _shown(modal), 3.0), "%s step Sell: the summary shows" % L)
			await _pt_tap(p["SummaryOkButton"] as Control)
			ck(not _shown(modal), "%s step OK: the summary closes" % L)
			await _pt_tap(p["SummaryOkButton"] as Control)   # a second OK on the closed summary does nothing
			eq(int(e.get("money")), money0 + int(gains[gains.size() - 1]), "%s step OK twice: the money is unchanged" % L)
			_pt_drop(m)
		if gains.size() == 2:
			eq(gains[1], gains[0], "hint %s step compare: two presses pay what one press pays" % str(hint))
	e.call("reset")
	_fin()


## Two presses on Harvest (one frame raised, not two) and on Back at the first zoom, one frame and two; then Harvest opens it again.
# goal T5.1
func t_adv_double_tap_harvest_and_back_same_frame_and_two_frames_hint_off_on_twice() -> void:
	for hint in [false, true]:
		for same in [true, false]:
			var L: String = "hint %s, %s" % [str(hint), "one frame" if same else "two frames"]
			_portrait()
			_set_cfg("show_hint", hint)
			var m: Node = await _mk_main()
			if m == null:
				_fin()
				return
			var p: Dictionary = _parts(m)
			if p.is_empty():
				_fin()
				return
			var tr: Dictionary = _track(p["Hive"])
			_full_hive_frozen(p["Hive"])
			await _frames(4)
			var fork: Control = p["ForkIcon"] as Control
			ck(fork.is_visible_in_tree(), "%s step start: Harvest shows on the full hive" % L)
			await _adv_pair(fork, same)
			ck(await _until(func() -> bool: return int(tr["risen"]) >= 0, 3.0), "%s step Harvest: the zoom opened" % L)
			await _wait(_zoom_settle())
			ck(int(m.get("zoom")) != 0, "%s step Harvest: the first zoom is open" % L)
			eq((tr["raised"] as Array).size(), 1, "%s step Harvest: two presses raised one frame" % L)
			eq(_adv_pose_problems(m, L + " step Harvest"), [], "%s step Harvest: the camera is at the zoom" % L)
			await _adv_pair(p["BackButton"] as Control, same)
			await _adv_settle()
			eq(int(m.get("zoom")), 0, "%s step Back: two presses leave the zoom" % L)
			eq(_adv_pose_problems(m, L + " step Back"), [], "%s step Back: the camera is on the farm view" % L)
			tr["risen"] = -1
			ck(await _open_zoom(m, p, tr), "%s step again: Harvest opens the zoom once more" % L)
			_pt_drop(m)
	_fin()


## At the second stop: two presses on Tools (one sheet, one Close closes it), on Back (to the farm view), then on Spin (back at the second stop, cranking once).
# goal T5.1
func t_adv_double_tap_tools_back_spin_at_second_stop_same_frame_and_two_frames_hint_off_on_twice() -> void:
	for hint in [false, true]:
		for same in [true, false]:
			var L: String = "hint %s, %s" % [str(hint), "one frame" if same else "two frames"]
			_set_cfg("show_hint", hint)
			var s: Dictionary = await _cranking_at_second_stop()
			if s.is_empty():
				_fin()
				return
			var m: Node = s["m"]
			var p: Dictionary = s["p"]
			var cen: Node = s["cen"]
			ck(_tl_on(), "%s step start: the Tools icon shows at the second stop" % L)
			await _adv_pair(_tl_btn(), same)
			if _tl_sheet_open():
				await fi.tap_at((root.find_child("ShopCloseButton", true, false) as Control).get_global_rect().get_center())
				await _frames(3)
			ck(not _tl_sheet_open(), "%s step Tools: one Close tap leaves no sheet open" % L)
			ck(_tl_on(), "%s step Tools: the icon shows again" % L)
			await _adv_pair(p["BackButton"] as Control, same)
			await _adv_settle()
			eq(bool(m.call("at_second_stop")), false, "%s step Back: two presses leave the second stop" % L)
			eq(_adv_pose_problems(m, L + " step Back"), [], "%s step Back: the camera is on the farm view" % L)
			ck((p["CentrifugeIcon"] as Control).is_visible_in_tree(), "%s step Back: Spin shows again" % L)
			await _adv_pair(p["CentrifugeIcon"] as Control, same)
			ck(await _until(func() -> bool: return bool(m.call("at_second_stop")), float(cv("camera_pan_seconds")) + _zoom_settle() + 4.0), "%s step Spin: back at the second stop" % L)
			await _adv_settle()   # at_second_stop is true as the pan starts; the pose is checked once the camera has arrived
			eq(int(cen.get("state")), _st(cen, "CRANKING"), "%s step Spin: the crank is running, once" % L)
			eq(_adv_pose_problems(m, L + " step Spin"), [], "%s step Spin: the camera is at the second stop" % L)
			_pt_drop(m)
	_fin()


## A tap on Back, or the app pausing and resuming, while the camera moves (first zoom opening, pan to the second stop): the camera ends where the state says and the game still works.
# goal T5.1
func t_adv_tap_back_or_app_pause_while_camera_moves_ends_in_a_legal_pose_hint_off_on_twice() -> void:
	for hint in [false, true]:
		for scope in ["zoom", "pan"]:
			for action in ["back", "pause"]:
				var L: String = "hint %s, %s travel, %s" % [str(hint), scope, action]
				_portrait()
				_set_cfg("show_hint", hint)
				var m: Node = await _mk_main()
				if m == null:
					_fin()
					return
				var p: Dictionary = _parts(m)
				if p.is_empty():
					_fin()
					return
				var tr: Dictionary = _track(p["Hive"])
				var travel: float = float(cv("zoom_seconds"))
				if scope == "zoom":
					_full_hive_frozen(p["Hive"])
					await _frames(4)
					await fi.tap_at((p["ForkIcon"] as Control).get_global_rect().get_center())
				else:
					await _pt_full_bucket(p)
					await _frames(4)
					travel = float(cv("camera_pan_seconds"))
					await fi.tap_at((p["CentrifugeIcon"] as Control).get_global_rect().get_center())
				await _wait(travel * 0.3)
				if action == "back":
					await fi.tap_at((p["BackButton"] as Control).get_global_rect().get_center())
				else:
					_adv_app_pause()
					await _frames(3)
					_adv_app_resume()
				await _adv_settle()
				await _adv_settle()
				eq(_adv_pose_problems(m, L + " step settled"), [], "%s step settled: the camera sits where the state says" % L)
				if int(m.get("zoom")) != 0 or bool(m.call("at_second_stop")):
					await _adv_back_to_farm(m, p)
				ck(int(m.get("zoom")) == 0 and not bool(m.call("at_second_stop")), "%s step Back: the farm view is reachable" % L)
				var icon: Control = (p["ForkIcon"] if scope == "zoom" else p["CentrifugeIcon"]) as Control
				if scope == "zoom":
					tr["risen"] = -1
					ck(await _open_zoom(m, p, tr), "%s step again: Harvest opens the zoom" % L)
				else:
					ck(icon.is_visible_in_tree(), "%s step again: Spin shows" % L)
					await fi.tap_at(icon.get_global_rect().get_center())
					ck(await _until(func() -> bool: return bool(m.call("at_second_stop")), float(cv("camera_pan_seconds")) + _zoom_settle() + 4.0), "%s step again: Spin reaches the second stop" % L)
				_pt_drop(m)
	_fin()


## Back at the uncapping, the crank and the bottling: the player's input stops counting at each; bottling, which runs on its own, finishes.
# goal T5.1
func t_adv_back_at_uncapping_crank_and_bottling_hint_off_on_twice() -> void:
	for hint in [false, true]:
		var L: String = "hint %s" % str(hint)
		_set_cfg("show_hint", hint)
		# uncapping
		var z: Dictionary = await _zoom_open_main()
		if z.is_empty():
			_fin()
			return
		var m: Node = z["m"]
		var p: Dictionary = z["p"]
		var hive: Node = p["Hive"]
		var all_cells: int = _frames_n() * _cpf()
		var hc: Node = m.find_child("Honeycomb", true, false)
		var rows: Array = fi.rows(hc, _cam())
		if not rows.is_empty():
			await fi.drag_row(rows[0])
		var before: int = fi.capped_total(hive, _frames_n())
		ck(before < all_cells, "%s step uncapping: a drag uncapped cells (positive control, %d of %d Capped)" % [L, before, all_cells])
		await _tap_back(z)
		await _adv_settle()
		eq(int(m.get("zoom")), 0, "%s step uncapping: Back left the zoom" % L)
		var after: int = fi.capped_total(hive, _frames_n())
		eq(after, before, "%s step uncapping: Back itself uncapped nothing more" % L)
		await _wait(1.0)
		eq(fi.capped_total(hive, _frames_n()), before, "%s step uncapping: nothing uncaps by itself after Back" % L)
		_pt_drop(m)
		# the crank
		var s: Dictionary = await _cranking_at_second_stop()
		if s.is_empty():
			_fin()
			return
		var m2: Node = s["m"]
		var p2: Dictionary = s["p"]
		var cen: Node = s["cen"]
		for i in 2:
			await fi.tap_at(fi.free_spot(m2))
			await _wait(_tap_gap())
		var turns: int = int(cen.get("turns_counted"))
		ck(turns >= 1, "%s step crank: real taps count turns (positive control, %d)" % [L, turns])
		await _adv_back_to_farm(m2, p2)
		for i in 3:
			await fi.tap_at(fi.free_spot(m2))
			await _wait(_tap_gap())
		eq(int(cen.get("turns_counted")), turns, "%s step crank: taps after Back count no turn" % L)
		# back to the crank and on to the bottling
		await fi.tap_at((p2["CentrifugeIcon"] as Control).get_global_rect().get_center())
		await _until(func() -> bool: return bool(m2.call("at_second_stop")), float(cv("camera_pan_seconds")) + _zoom_settle() + 4.0)
		await _wait(0.4)
		ck(await _adv_crank_out(m2, cen), "%s step crank: Spin again resumes and the crank finishes" % L)
		var bottling: int = _st(cen, "BOTTLING")
		ck(await _until(func() -> bool: return int(cen.get("state")) == bottling, 4.0), "%s step bottling: bottling starts by itself" % L)
		var limit: float = _adv_bottle_limit(cen)
		await _adv_back_to_farm(m2, p2)
		ck(await _until(func() -> bool: return int(cen.get("state")) == _st(cen, "EMPTY"), limit), "%s step bottling: Back mid-way, bottling still finishes (state %s)" % [L, str(cen.get("state"))])
		_pt_drop(m2)
	_fin()


## App pause at the uncapping, the crank and the bottling: input counts nothing while paused, the bottling finishes, the camera stays where the state says.
# goal T5.1
func t_adv_app_pause_at_uncapping_crank_and_bottling_hint_off_on_twice() -> void:
	for hint in [false, true]:
		var L: String = "hint %s" % str(hint)
		_set_cfg("show_hint", hint)
		var z: Dictionary = await _zoom_open_main()
		if z.is_empty():
			_fin()
			return
		var m: Node = z["m"]
		var hive: Node = (z["p"] as Dictionary)["Hive"]
		var hc: Node = m.find_child("Honeycomb", true, false)
		var rows: Array = fi.rows(hc, _cam())
		if rows.size() >= 3:
			await fi.drag_row(rows[0])
		var before: int = fi.capped_total(hive, _frames_n())
		ck(before < _frames_n() * _cpf(), "%s step uncapping: a drag uncapped cells (positive control)" % L)
		_adv_app_pause()
		await _frames(3)
		if rows.size() > 1:
			await fi.drag_rows(rows.slice(1, mini(rows.size(), 3)))   # one stroke over the next rows
		eq(fi.capped_total(hive, _frames_n()), before, "%s step uncapping: drags while the app is paused uncap nothing" % L)
		_adv_app_resume()
		await _frames(3)
		eq(_adv_pose_problems(m, L + " step uncapping resume"), [], "%s step uncapping: the camera sits where the state says" % L)
		_pt_drop(m)
		var s: Dictionary = await _cranking_at_second_stop()
		if s.is_empty():
			_fin()
			return
		var m2: Node = s["m"]
		var p2: Dictionary = s["p"]
		var cen: Node = s["cen"]
		for i in 2:
			await fi.tap_at(fi.free_spot(m2))
			await _wait(_tap_gap())
		var turns: int = int(cen.get("turns_counted"))
		ck(turns >= 1, "%s step crank: real taps count turns (positive control)" % L)
		_adv_app_pause()
		await _frames(3)
		for i in 3:
			await fi.tap_at(fi.free_spot(m2))
			await _wait(_tap_gap())
		eq(int(cen.get("turns_counted")), turns, "%s step crank: taps while the app is paused count no turn" % L)
		_adv_app_resume()
		await _frames(3)
		eq(_adv_pose_problems(m2, L + " step crank resume"), [], "%s step crank: the camera sits where the state says" % L)
		if not bool(m2.call("at_second_stop")):
			await fi.tap_at((p2["CentrifugeIcon"] as Control).get_global_rect().get_center())
			await _until(func() -> bool: return bool(m2.call("at_second_stop")), float(cv("camera_pan_seconds")) + _zoom_settle() + 4.0)
			await _wait(0.4)
		ck(await _adv_crank_out(m2, cen), "%s step crank: after resume the crank can be finished" % L)
		var bottling: int = _st(cen, "BOTTLING")
		ck(await _until(func() -> bool: return int(cen.get("state")) == bottling, 4.0), "%s step bottling: bottling starts by itself" % L)
		var limit: float = _adv_bottle_limit(cen)
		_adv_app_pause()
		await _frames(3)
		_adv_app_resume()
		ck(await _until(func() -> bool: return int(cen.get("state")) == _st(cen, "EMPTY"), limit), "%s step bottling: a pause and resume mid-way, bottling still finishes (state %s)" % [L, str(cen.get("state"))])
		_pt_drop(m2)
	_fin()


## The language switched (French and back) with the Shop, Settings and Journal panels open: still open, no English left in French, one Close tap closes.
# goal T5.1
# Renamed back from t_probe_ (0.3.3 item 20: "it too is renamed back, listed in run_tests.gd with its # goal T5.1 mark, and green")
func t_adv_locale_switched_with_each_panel_open_stays_open_translated_and_closes_hint_off_on_twice() -> void:
	var e: Node = _eco()
	var rows: Dictionary = _cb_ui_rows()
	ck(not rows.is_empty(), "the content/ui-labels.md rows were read")
	for hint in [false, true]:
		var m: Node = await _adv_farm(hint)
		if m == null:
			_fin()
			return
		e.call("reset")
		await _frames(3)
		e.call("add_habitat", int(cv("habitat_thriving")))
		await _frames(3)
		for t in ADV_PANELS:
			var L: String = "hint %s, %s" % [str(hint), t[1]]
			var icon: Control = _nn(m, t[0]) as Control
			var close: Control = _nn(m, t[2]) as Control
			if icon == null or close == null:
				continue
			await _pt_tap(icon)
			ck(_adv_open_panels(m).has(t[1]), "%s step open: the panel is open" % L)
			_pt_lang("fr")
			await _frames(3)
			ck(_adv_open_panels(m).has(t[1]), "%s step French: the panel stays open" % L)
			# spec 0.3.1 item 7: the switch updates every VISIBLE label at once; a closed panel's labels refresh when it opens (modal_panel.gd:84), so only shown ones count.
			eq(_cb_english_in_french(m, rows, true), [], "%s step French: no English text left (diag: locale %s)" % [L, TranslationServer.get_locale()])
			_pt_lang("en")
			await _frames(3)
			ck(_adv_open_panels(m).has(t[1]), "%s step English: the panel stays open" % L)
			await _pt_tap(close)
			ck(_adv_open_panels(m).is_empty(), "%s step Close: one Close tap closes it" % L)
		_pt_lang("en")
		e.call("reset")
		_pt_drop(m)
	_fin()


## Each panel opened, a toast queued, then the panel closed: while it is open the toast waits or draws above it; after Close it shows, seen, for toast_seconds.
# goal T5.1
func t_adv_toast_queued_with_each_panel_open_waits_or_is_seen_then_shows_full_time_hint_off_on_twice() -> void:
	var e: Node = _eco()
	var secs: float = float(cv("toast_seconds"))
	for hint in [false, true]:
		for t in ADV_PANELS:
			var L: String = "hint %s, %s" % [str(hint), t[1]]
			var m: Node = await _adv_farm(hint)
			if m == null:
				_fin()
				return
			e.call("reset")
			await _frames(3)
			_qb_money(1000000000)
			e.call("add_habitat", int(cv("habitat_thriving")))   # the Journal icon shows
			await _frames(3)
			var icon: Control = _nn(m, t[0]) as Control
			var close: Control = _nn(m, t[2]) as Control
			if icon == null or close == null:
				_pt_drop(m)
				continue
			await _pt_tap(icon)
			ck(_adv_open_panels(m).has(t[1]), "%s step open: the panel is open" % L)
			var w: Dictionary = _cb_watch(m)
			e.call("buy", "plant_patch")
			await _wait(0.4)
			var during: String = _cb_toast_text(m)
			ck(during == "" or _cb_toast_unseen(m) == [], "%s step queued: the toast waits (no text) or draws above the panel (got '%s', unseen %s)" % [L, during, str(_cb_toast_unseen(m))])
			await _pt_tap(close)
			ck(_adv_open_panels(m).is_empty(), "%s step Close: the panel is closed" % L)
			ck(await _until(func() -> bool: return _cb_toast_text(m) != "", secs + 2.0), "%s step Close: a toast shows" % L)
			eq(_cb_toast_unseen(m), [], "%s step Close: the toast is seen" % L)
			var first: String = _cb_toast_text(m)
			await _until(func() -> bool: return _cb_toast_text(m) != first, secs + 3.0)
			_cb_unwatch(w)
			var span: Array = _cb_span(w, first)
			if span.size() == 2:
				ck(float(span[1]) - float(span[0]) >= secs - 0.2 - float(w["step"]), "%s step full time: the toast stayed for toast_seconds (%.2f of %.2f)" % [L, float(span[1]) - float(span[0]), secs])
			else:
				ck(false, "%s step full time: the toast '%s' was never logged" % [L, first])
			_pt_drop(m)
	e.call("reset")
	_fin()


## The victory reached with the Shop open: it waits for Close, then shows (Settings and Journal are in t_victory_waits_for_journal_and_settings_panel_then_shows_twice).
# goal T5.1
func t_adv_victory_with_shop_open_waits_then_shows_hint_off_on_twice() -> void:
	for hint in [false, true]:
		var m: Node = await _adv_farm(hint)
		if m == null:
			_fin()
			return
		await _cb_victory_waits(m, "ShopButton", "ShopPanel")
		_pt_drop(m)
	_fin()
