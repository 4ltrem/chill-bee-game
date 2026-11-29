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
