extends "res://tests/test_sfx.gd"

# Quinn: 0.3.4 item 4 (variants, not processing), written from game/specs/0.3.4-audio.md, contract line T4.1.
# Spec names used: SfxPlayer.last_variant(id), SfxPlayer.played, the sale (Sell tap), the hint steps (HintBubble).
# Every number is read from the config or the SfxPlayer; the count of sales is the contract line's "8".

const VR_SALES: int = 8   # the contract line: "8 sales"


## Eight real Sell taps: after each, last_variant("sale_coins") is read; never equal to the one before, and more than one distinct value overall.
## Twice: the second run of 8 matches the first.
# goal T4.1
func t_sfx_eight_sales_never_repeat_sale_coins_variant_and_use_more_than_one_twice() -> void:
	_portrait()
	var m: Node = await _mk_main()
	if m == null:
		_fin()
		return
	var p: Dictionary = _parts(m)
	var sfx: Node = _nn(m, "SfxPlayer")
	if p.is_empty() or sfx == null:
		_fin()
		return
	var e: Node = _eco()
	var tk: Node = p["Truck"]
	var count: int = int(sfx.call("variant_count", "sale_coins"))
	ck(count > 1, "the sale_coins folder holds more than one file (got %d)" % count)
	for run in [1, 2]:
		var L: String = "run %d" % run
		var seen: Array = []
		var prev: int = -1
		for i in VR_SALES:
			var S: String = "%s sale %d" % [L, i + 1]
			e.call("reset")
			var n: int = 0
			while not bool(tk.call("can_sell")) and n < 1000:
				tk.call("receive_jar")
				n += 1
			await _frames(4)
			var sell: Control = p["SellIcon"] as Control
			ck(bool(tk.call("can_sell")) and sell.is_visible_in_tree(), "%s step start: the truck is full and home, Sell shows" % S)
			sfx.call("clear_played")
			await fi.tap_at(sell.get_global_rect().get_center())
			await _frames(3)
			eq((sfx.get("played") as Array).count("sale_coins"), 0, "%s step Sell: sale_coins waits for the coins to land (0.3.5 row 8)" % S)
			await _wait(float(cv("sfx_drive_off_delay")) + 1.0)
			await _pt_tap(p["SummaryOkButton"] as Control)
			ck(await _until(func() -> bool: return not bool(tk.get("away")), 120.0), "%s step home: the truck came back" % S)
			await _wait(float(cv("sale_coin_fly_seconds")) + 0.5)
			eq((sfx.get("played") as Array).count("sale_coins"), 1, "%s step landing: sale_coins played once" % S)
			var v: int = int(sfx.call("last_variant", "sale_coins"))
			ck(v >= 0 and v < count, "%s step landing: last_variant %d is a file of the folder (0..%d)" % [S, v, count - 1])
			ck(v != prev, "%s step no-repeat: variant %d is not the one before (%d)" % [S, v, prev])
			prev = v
			if not seen.has(v):
				seen.append(v)
		ck(seen.size() > 1, "%s step all: the 8 sales used more than one variant (got %s)" % [L, str(seen)])
	e.call("reset")
	_fin()


## The first hint step shown plays hint_appear variant 0, the second variant 1 (last_variant), by real launches and a real tap on the first bubble. Twice.
# goal T4.1
func t_sfx_hint_steps_zero_and_one_play_hint_appear_variants_zero_and_one_twice() -> void:
	for run in [1, 2]:
		var L: String = "run %d" % run
		var m: Node = await _hi_launch()
		if m == null:
			_fin()
			return
		var sfx: Node = _nn(m, "SfxPlayer")
		if sfx == null:
			_fin()
			return
		ck(await _until(func() -> bool: return _hi_key() == "hint_habitat", 3.0), "%s step launch: the first step shows (got '%s')" % [L, _hi_key()])
		eq(int(sfx.call("last_variant", "hint_appear")), 0, "%s step 0: the first hint step played variant 0" % L)
		await _hi_dismiss_habitat()
		var moved: bool = await _until(func() -> bool:
			var k: String = _hi_key()
			return k != "" and k != "hint_habitat" and not k.begins_with("?"), 4.0)
		await _frames(2)
		ck(moved, "%s step next: a second step shows after the first is tapped (got '%s')" % [L, _hi_key()])
		eq(int(sfx.call("last_variant", "hint_appear")), 1, "%s step 1: the second hint step played variant 1" % L)
		_pt_drop(m)
		_hi_cache.clear()
	_fin()
