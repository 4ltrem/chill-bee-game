extends "res://tests/test_helpers_18.gd"

# Quinn: 0.3.5 item 9 (victory confetti), written from game/specs/0.3.5-juice-pass.md, contract line T9.1. Numbers from the config:
# victory_confetti_count, victory_confetti_seconds, victory_delay_seconds, juice_max_live_particles. One-shot, so only the "twice" step applies.


# goal T9.1
## Juice on: a confetti burst of victory_confetti_count pieces (capped by juice_max_live_particles) plays in the frame the overlay shows, lasts
## victory_confetti_seconds, and the overlay shows the same moment as with juice off (which plays no confetti). The gate is unchanged: a Shop sheet
## open holds both the overlay and the confetti. Twice: run 2 matches run 1.
func t_victory_confetti_burst_in_overlay_frame_same_timing_as_juice_off_and_gate_held_twice() -> void:
	var m: Node = await _jc_main(true)
	if m == null:
		_fin()
		return
	var o: Node = _vic_overlay(m)
	var j: Node = _nn(m, "Juice")
	var panel: Node = m.find_child("ShopPanel", true, false)
	ck(o != null and j != null and panel != null and panel.has_method("set_sheet_open") and not _cf_ids().is_empty(),
		"step open: VictoryOverlay, Juice, ShopPanel and a confetti preset in juice_presets exist")
	if o == null or j == null or panel == null or _cf_ids().is_empty():
		_fin()
		return
	_jc_watch_steps()
	var want: int = mini(int(cv("victory_confetti_count")), int(cv("juice_max_live_particles")))
	var first: Dictionary = {}
	for run in [1, 2]:
		var L: String = "run %d" % run
		# the gate: a Shop sheet open holds the victory and the confetti
		_eco().call("reset")
		_set_cfg("juice_enabled", true)
		panel.call("set_sheet_open", true)
		await _frames(3)
		j.call("clear_played")
		_vic_thrive()
		await _wait(float(cv("victory_delay_seconds")) + 1.0)
		eq(_vic_shown(o), false, "%s step gate: no overlay while the Shop sheet is open" % L)
		eq(_cf_played(j), 0, "%s step gate: no confetti while the overlay is held back; played %s" % [L, str(j.get("played"))])
		panel.call("set_sheet_open", false)
		_eco().call("reset")
		await _frames(3)
		# juice on, then off
		var on: Dictionary = await _cf_victory(o, j, true)
		var off: Dictionary = await _cf_victory(o, j, false)
		ck(bool(on["shown"]) and bool(off["shown"]), "%s step show: the overlay shows with juice on and with juice off" % L)
		if not (bool(on["shown"]) and bool(off["shown"])):
			continue
		ck(bool(on["overlay_ok"]), "%s step seen: the overlay is visible in the tree on its show frame" % L)
		ck(int(on["played_at_show"]) > 0, "%s step confetti: a confetti burst was played by the frame the overlay shows; played %d" % [L, int(on["played_at_show"])])
		eq(int(on["live_at_show"]), want, "%s step count: victory_confetti_count pieces (capped by juice_max_live_particles) are live that frame" % L)
		var slack: float = _jc_one_frame() * 2.0
		ck(absf(float(on["t_show"]) - float(off["t_show"])) <= slack,
			"%s step timing: the overlay shows at the same moment as with juice off (on %.3f s, off %.3f s, slack %.3f)" % [L, float(on["t_show"]), float(off["t_show"]), slack])
		eq(int(off["played_at_show"]), 0, "%s step off: juice off plays no confetti" % L)
		eq(int(off["live_at_show"]), 0, "%s step off: juice off has no live particles" % L)
		var secs: float = float(cv("victory_confetti_seconds"))
		ck(float(on["t_end"]) >= secs - slack, "%s step lasts: the pieces drift for victory_confetti_seconds (ended after %.3f s, want >= %.3f)" % [L, float(on["t_end"]), secs - slack])
		ck(float(on["t_end"]) >= 0.0 and float(on["t_end"]) <= secs + slack, "%s step gone: no live confetti after victory_confetti_seconds (ended after %.3f s, want <= %.3f)" % [L, float(on["t_end"]), secs + slack])
		if run == 1:
			first = on
		else:
			eq(int(on["played_at_show"]), int(first.get("played_at_show", -1)), "step twice: run 2 plays as many confetti bursts as run 1")
			eq(int(on["live_at_show"]), int(first.get("live_at_show", -1)), "step twice: run 2 has the same live pieces as run 1")
	_jc_unwatch_steps()
	_eco().call("reset")
	_fin()
