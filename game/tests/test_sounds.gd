extends "res://tests/test_music.gd"

# Quinn: 0.3.4 item 8 (every sound in Dev, with a play button), written from game/specs/0.3.4-audio.md, contract line T8.1.
# Spec names used: the Dev panel "Sounds" section, one row per moment id in config.sfx_presets (row SoundRow_<id>, button PlayButton),
# SfxPlayer.played / clear_played(), config sfx_presets[id].min_gap. Ids come from the config, never a literal list.


## Every ▶ button adds its moment id to `played`. Pressed twice per id (a second press waits out min_gap, so it is not dropped).
# goal T8.1
func t_dev_sounds_every_play_button_adds_its_moment_id_to_played_twice() -> void:
	_set_dev_mode(true)
	var m: Node = await _mk_main()
	if m == null:
		_fin()
		return
	var panel: Node = _find_dev_panel(m)
	ck(panel != null, "step open: the Dev panel exists with dev mode on")
	var sfx: Node = _nn(m, "SfxPlayer")
	var presets: Dictionary = _cfg().get("sfx_presets")
	ck(not presets.is_empty(), "step open: config.sfx_presets has moment ids")
	if panel == null or sfx == null or presets.is_empty():
		_fin()
		return
	for id: String in presets.keys():
		var row: Node = panel.find_child("SoundRow_" + id, true, false)
		ck(row != null, "step open: the Sounds section has a row SoundRow_%s" % id)
		if row == null:
			continue
		var button: Node = row.find_child("PlayButton", true, false)
		ck(button is Button, "step open: SoundRow_%s has a PlayButton" % id)
		if not (button is Button):
			continue
		var gap: float = float((presets[id] as Dictionary).get("min_gap", 0.0))
		for press in [1, 2]:
			var S: String = "%s press %d" % [id, press]
			sfx.call("clear_played")
			(button as Button).pressed.emit()
			await _frames(2)
			var played: Array = sfx.get("played")
			ck(played.has(id), "%s step press: played holds the moment id (got %s)" % [S, str(played)])
			ck(played.count(id) == 1, "%s step press: played once, not twice (got %d)" % [S, played.count(id)])
			if press == 1 and gap > 0.0:
				await _wait(gap + 0.1)
	_fin()


## Dev's play button (`play_next`) skips min_gap: two back-to-back calls both sound. A plain `play` still drops the second inside min_gap.
# regression: sfx_player.gd play_next -> _play(id, index, true)
func t_dev_play_next_skips_min_gap_while_plain_play_drops_the_second_twice() -> void:
	var m: Node = await _mk_main()
	var sfx: Node = _nn(m, "SfxPlayer") if m != null else null
	if sfx == null:
		_fin()
		return
	var id: String = ""
	var gap: float = 0.0
	var presets: Dictionary = _cfg().get("sfx_presets")
	for k: String in presets.keys():
		var g: float = float((presets[k] as Dictionary).get("min_gap", 0.0))
		if g > 0.0 and int(sfx.call("variant_count", k)) > 0:
			id = k
			gap = g
			break
	ck(id != "", "step open: a preset with min_gap > 0 and a sound file exists")
	if id == "":
		_fin()
		return
	for run in [1, 2]:
		var L: String = "run %d (%s, min_gap %.2f)" % [run, id, gap]
		await _wait(gap + 0.1)
		var a: Variant = sfx.call("play_next", id)
		var b: Variant = sfx.call("play_next", id)
		ck(a != null, "%s step play_next: the first sounds" % L)
		ck(b != null, "%s step play_next: the second, back to back, also sounds (no min_gap)" % L)
		await _wait(gap + 0.1)
		var p: Variant = sfx.call("play", id)
		var q: Variant = sfx.call("play", id)
		ck(p != null, "%s step play: the first plain play sounds" % L)
		ck(q == null, "%s step play: the second plain play inside min_gap is dropped" % L)
	_fin()
