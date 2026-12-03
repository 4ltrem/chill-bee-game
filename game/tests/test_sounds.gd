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
