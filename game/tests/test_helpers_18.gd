extends "res://tests/test_ui_press.gd"

# Quinn: shared steps of the 0.3.5 item 9 test (victory confetti), written from game/specs/0.3.5-juice-pass.md. Spec names used: the child node Juice
# of main (played, clear_played(), live_particles()), VictoryOverlay (is_showing(), close()), config victory_confetti_count, victory_confetti_seconds,
# victory_delay_seconds, juice_enabled, juice_max_live_particles, juice_presets. A confetti preset is any juice_presets id that contains "confetti".


## Every juice_presets id that contains "confetti" (no id is written in a test).
func _cf_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in (cv("juice_presets") as Dictionary).keys():
		if id.contains("confetti"):
			out.append(id)
	return out


## How many entries of Juice.played are confetti ids.
func _cf_played(j: Node) -> int:
	var ids: Array[String] = _cf_ids()
	var n: int = 0
	for id in (j.get("played") as Array):
		if str(id) in ids:
			n += 1
	return n


## One victory on a fresh farm with juice on or off: thrive, then poll each frame for the overlay. Returns {"shown": bool, "t_show": game s from thriving,
## "played_at_show": confetti bursts played by the first frame the overlay shows, "live_at_show": live particles that frame, "overlay_ok": visible in
## tree, "t_end": game s from the show until live particles hit 0 (-1 if never)}. The overlay is closed and the farm reset afterwards.
func _cf_victory(o: Node, j: Node, juice_on: bool) -> Dictionary:
	_eco().call("reset")
	_set_cfg("juice_enabled", juice_on)
	await _frames(3)
	j.call("clear_played")
	var res: Dictionary = {"shown": false, "t_show": -1.0, "played_at_show": 0, "live_at_show": 0, "overlay_ok": false, "t_end": -1.0}
	var t0: int = _gus()
	_vic_thrive()
	var limit: float = float(cv("victory_delay_seconds")) * 3.0 + float(cv("toast_seconds")) + 4.0
	while float(_gus() - t0) / 1.0e6 < limit:
		await process_frame
		if _vic_shown(o):
			res["shown"] = true
			res["t_show"] = float(_gus() - t0) / 1.0e6
			res["played_at_show"] = _cf_played(j)
			res["live_at_show"] = int(j.call("live_particles"))
			res["overlay_ok"] = (o as CanvasLayer).visible and o.is_inside_tree()
			break
	if bool(res["shown"]):
		var t1: int = _gus()
		var end_limit: float = float(cv("victory_confetti_seconds")) + 3.0
		while float(_gus() - t1) / 1.0e6 < end_limit:
			await process_frame
			if int(j.call("live_particles")) == 0:
				res["t_end"] = float(_gus() - t1) / 1.0e6
				break
		o.call("close")
	_eco().call("reset")
	await _frames(3)
	return res
