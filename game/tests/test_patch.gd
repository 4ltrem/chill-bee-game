extends "res://tests/test_helpers_16.gd"

# Quinn: 0.3.5 item 8 (patch petals and the Habitat bar tween), written from game/specs/0.3.5-juice-pass.md, contract line T8.1.
# Node names: PatchSlots, HabitatPill, HabitatTrack, HabitatFill, HabitatIcon, SkipIcon, Row_plant_patch (Shop), the Dev button "+1 patch (free)".
# A planting is a one-tap action: only the "twice" step applies (two plantings on one farm, the second after a reset). Nothing runs on after it
# that a leave step could break, and the spec says nothing about leaving mid-way (see the open questions in the report).


# goal T8.1
## The Dev button plants one patch: Economy's Health is new at once while the bar has not jumped; the fill tweens and reaches the new value
## habitat_bar_tween_seconds later (+- 0.1 s); patch_petal_count PlaneMesh petals in a petal material show as the patch grows in. Twice.
func t_patch_dev_plant_adds_petals_health_at_once_and_bar_reaches_new_value_after_tween_twice() -> void:
	_set_dev_mode(true)
	_pt_lang("en")
	var m: Node = await _jc_main(true, 100000)
	if m == null:
		_fin()
		return
	_jc_watch_steps()
	var e: Node = _eco()
	var first: float = -1.0
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		await _hb_settle(m)
		var r: Dictionary = await _pj_pass(m, "dev")
		var one: float = _jc_one_frame()
		eq(int(r["added"]), 1, "%s step dev plant: the Dev button plants one patch" % L)
		_pj_assert(r, L, one)
		var reach: float = _pj_reach(r)
		if run == 1:
			first = reach
		else:
			near(reach, first, 2.0 * one + 0.05, "run 2 step twice: the bar reaches its new value after the same time as the first planting")
	_jc_unwatch_steps()
	e.call("reset")
	_fin()


# goal T8.1
## The other ways to plant trigger the same: a real tap on the plant row's Buy in the Shop, and a real tap on SkipIcon (every remaining patch).
## Per way: Health at once, the bar reaches its new value after the tween, patch_petal_count petals per patch planted. Twice.
func t_patch_shop_buy_and_skip_icon_also_burst_petals_and_tween_the_bar_twice() -> void:
	_set_dev_mode(true)
	_pt_lang("en")
	# culling off: the skip plants six patches at once and two sit off screen, where item 1's culling rightly plays nothing
	var m: Node = await _jc_main(true, 100000, false)
	if m == null:
		_fin()
		return
	_jc_watch_steps()
	var e: Node = _eco()
	for run in [1, 2]:
		for how in ["shop", "skip"]:
			var L: String = "run %d %s" % [run, how]
			e.call("reset")
			await _frames(3)
			_cb_rich()
			await _hb_settle(m)
			var r: Dictionary = await _pj_pass(m, how)
			var one: float = _jc_one_frame()
			if how == "shop":
				eq(int(r["added"]), 1, "%s step buy: one patch planted by one Buy tap" % L)
			_pj_assert(r, L, one)
	_jc_unwatch_steps()
	e.call("reset")
	_fin()


# goal T8.1
## While the bar tweens, the blossom icon (HabitatIcon) bounces once: it leaves its rest (scale, position or rotation), has one main peak
## and is back at rest after the tween. Twice.
func t_patch_bar_blossom_icon_bounces_once_and_returns_to_rest_twice() -> void:
	_set_dev_mode(true)
	_pt_lang("en")
	var m: Node = await _jc_main(true, 100000)
	if m == null:
		_fin()
		return
	_jc_watch_steps()
	var e: Node = _eco()
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		await _hb_settle(m)
		await _wait(0.5)
		var r: Dictionary = await _pj_pass(m, "dev")
		if (r["icon_rest"] as Array).size() < 3:
			ck(false, "%s step bounce: the pill nodes were found" % L)
			continue
		var rest: Array = r["icon_rest"]
		var devs: Array[float] = []
		for s in r["samples"]:
			var sa: Array = s
			devs.append(((sa[2] as Vector2) - (rest[0] as Vector2)).length() + ((sa[3] as Vector2) - (rest[1] as Vector2)).length() + absf(float(sa[4]) - float(rest[2])))
		var peak: float = 0.0
		for d in devs:
			peak = maxf(peak, d)
		ck(peak > 0.01, "%s step bounce: the icon leaves its rest while the bar tweens (peak deviation %.4f)" % [L, peak])
		var peaks: int = 0
		var above: bool = false
		for d in devs:
			if d >= peak * 0.5 and peak > 0.01:
				if not above:
					peaks += 1
				above = true
			else:
				above = false
		eq(peaks, 1, "%s step bounce: the icon bounces once (one main peak of %d)" % [L, devs.size()])
		ck(devs.size() > 0 and devs[-1] <= 0.001, "%s step rest: the icon is back at its rest after the tween (deviation %.4f)" % [L, devs[-1] if devs.size() > 0 else -1.0])
	_jc_unwatch_steps()
	e.call("reset")
	_fin()
