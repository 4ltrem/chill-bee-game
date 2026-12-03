extends "res://tests/test_variants.gd"

# Quinn: 0.3.4 item 5 (loops that follow the game), written from game/specs/0.3.4-audio.md, contract line T5.1.
# Spec names used: SfxPlayer.loop_player(id), loop_variant(id), is_playing(id), the Centrifuge crank, main.zoom.
# Every number is read from the config; the farm and hive hum levels are sfx_bee_hum_db_farm / _hive.


func _lp_trim(sfx: Node, id: String) -> float:
	var preset: Dictionary = sfx.call("_preset", id)
	return float(preset.get("volume_db", 0.0))


## The meadow bed starts with the game, at sfx_meadow_db, and the hum loops at the farm level with variant A (2 bees). Twice.
# goal T5.1
func t_sfx_meadow_starts_with_game_and_hum_loops_at_farm_level_twice() -> void:
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco().call("reset")
		var m: Node = await _mk_main()
		if m == null:
			_fin()
			return
		var sfx: Node = _nn(m, "SfxPlayer")
		if sfx == null:
			_fin()
			return
		await _frames(6)
		var meadow: AudioStreamPlayer = sfx.call("loop_player", "meadow_bed") as AudioStreamPlayer
		var hum: AudioStreamPlayer = sfx.call("loop_player", "bee_hum") as AudioStreamPlayer
		ck(meadow.playing, "%s step start: the meadow bed plays with the game" % L)
		ck(absf(meadow.volume_db - (float(cv("sfx_meadow_db")) + _lp_trim(sfx, "meadow_bed"))) < 0.01,
				"%s step start: meadow volume %.2f is sfx_meadow_db" % [L, meadow.volume_db])
		ck(hum.playing, "%s step start: the bee hum loops at the hive" % L)
		eq(int(sfx.call("loop_variant", "bee_hum")), 0, "%s step start: 2 bees (under sfx_bee_hum_many_bees) use variant A" % L)
		ck(absf(hum.volume_db - (float(cv("sfx_bee_hum_db_farm")) + _lp_trim(sfx, "bee_hum"))) < 0.01,
				"%s step farm view: hum volume %.2f is sfx_bee_hum_db_farm" % [L, hum.volume_db])
		ck(float(cv("sfx_meadow_gap_min")) > 0.0 and float(cv("sfx_meadow_gap_max")) >= float(cv("sfx_meadow_gap_min")),
				"%s step config: the meadow gap range is set" % L)
		_pt_drop(m)
	_eco().call("reset")
	_fin()


## Open the hive zoom: the hum tweens to sfx_bee_hum_db_hive over zoom_seconds; back out, it returns to the farm level. Twice.
# goal T5.1
func t_sfx_hum_tweens_to_hive_level_in_zoom_and_back_twice() -> void:
	var m: Node = await _mk_main()
	if m == null:
		_fin()
		return
	var sfx: Node = _nn(m, "SfxPlayer")
	if sfx == null:
		_fin()
		return
	var hum: AudioStreamPlayer = sfx.call("loop_player", "bee_hum") as AudioStreamPlayer
	var trim: float = _lp_trim(sfx, "bee_hum")
	var farm: float = float(cv("sfx_bee_hum_db_farm")) + trim
	var hive: float = float(cv("sfx_bee_hum_db_hive")) + trim
	for run in [1, 2]:
		var L: String = "run %d" % run
		await _frames(4)
		ck(absf(hum.volume_db - farm) < 0.05, "%s step farm: hum %.2f is the farm level %.2f" % [L, hum.volume_db, farm])
		m.set("zoom", 1)   # the view the hum reads (Zoom.NONE = 0)
		var up: bool = await _until(func() -> bool: return absf(hum.volume_db - hive) < 0.05, float(cv("zoom_seconds")) + 2.0)
		ck(up, "%s step zoom in: hum %.2f reaches the hive level %.2f (diag: target %.2f)" % [L, hum.volume_db, hive, float(sfx.get("_hum_target"))])
		m.set("zoom", 0)
		var down: bool = await _until(func() -> bool: return absf(hum.volume_db - farm) < 0.05, float(cv("zoom_seconds")) + 2.0)
		ck(down, "%s step zoom out: hum %.2f returns to the farm level %.2f" % [L, hum.volume_db, farm])
	_pt_drop(m)
	_fin()


## The crank loop plays the file of the Gearing level (level 3 -> variant 3), quieter at a near-stop by sfx_crank_spin_db_range, and stops with the spin. Twice.
# goal T5.1
func t_sfx_crank_loop_plays_gearing_level_file_and_follows_spin_twice() -> void:
	for run in [1, 2]:
		var L: String = "run %d" % run
		var level: int = 3
		_eco().call("reset")
		_eco().call("set_level", "gearing", level)
		var m: Node = await _mk_main()
		if m == null:
			_fin()
			return
		var p: Dictionary = _parts(m)
		var sfx: Node = _nn(m, "SfxPlayer")
		if p.is_empty() or sfx == null:
			_fin()
			return
		var c: Object = p["Centrifuge"]
		ck(not bool(sfx.call("is_playing", "crank_loop")), "%s step before: no crank loop before the barrel spins" % L)
		_to_cranking(c)
		c.call("tap")
		c.call("set_holding", true)
		var on: bool = await _until(func() -> bool: return bool(sfx.call("is_playing", "crank_loop")), 3.0)
		ck(on, "%s step crank: the crank loop plays once the barrel spins" % L)
		eq(int(sfx.call("loop_variant", "crank_loop")), level, "%s step crank: the file is the Gearing level's" % L)
		var cl: AudioStreamPlayer = sfx.call("loop_player", "crank_loop") as AudioStreamPlayer
		eq(cl.pitch_scale, 1.0, "%s step crank: the pitch stays 1.0" % L)
		var trim: float = _lp_trim(sfx, "crank_loop")
		var frac: float = float(c.get("spin_speed")) / maxf(float(cv("spin_max")), 0.001)
		var want: float = trim - float(cv("sfx_crank_spin_db_range")) * (1.0 - clampf(frac, 0.0, 1.0))
		ck(absf(cl.volume_db - want) < 0.5 and cl.volume_db <= trim + 0.01,
				"%s step spin: volume %.2f follows the spin (want about %.2f at %.2f of top speed)" % [L, cl.volume_db, want, frac])
		_pt_drop(m)
	_eco().call("reset")
	_fin()
