extends "res://tests/test_lidlock.gd"

# Quinn: 0.3.4 item 7 (Sound and Music switches in Settings), written from game/specs/0.3.4-audio.md.
# Names from the spec: keys settings_sound / settings_music (EN "Sound" / "Music", FR "Sons" / "Musique"), buses "SFX" and "Music".
# Node names SoundSwitch / MusicSwitch are the contract with the scene (Bob); taps are real mouse events (farm_input.gd).

const AU_SWITCHES: Dictionary = {"sound": ["SoundSwitch", "settings_sound", "SFX", "Sons"], "music": ["MusicSwitch", "settings_music", "Music", "Musique"]}
const AU_TEST_PATH: String = "user://test_settings_0_3_4.json"

var _au_mute_saved: Dictionary = {}


func _cleanup() -> void:
	super._cleanup()
	for bus_name in _au_mute_saved:
		var i: int = AudioServer.get_bus_index(bus_name)
		if i >= 0:
			AudioServer.set_bus_mute(i, bool(_au_mute_saved[bus_name]))
	_au_mute_saved.clear()
	if FileAccess.file_exists(AU_TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(AU_TEST_PATH))


func _au_muted(bus_name: String) -> bool:
	var i: int = AudioServer.get_bus_index(bus_name)
	if i < 0:
		return false
	return AudioServer.is_bus_mute(i)


func _au_remember() -> void:
	for id in AU_SWITCHES:
		var bn: String = AU_SWITCHES[id][2]
		if not _au_mute_saved.has(bn) and AudioServer.get_bus_index(bn) >= 0:
			_au_mute_saved[bn] = _au_muted(bn)


## Open Settings with a real tap on the gear; the sheet must show.
func _au_open(m: Node) -> bool:
	var gear: Control = _nn(m, "SettingsButton") as Control
	if gear == null:
		return false
	await _pt_tap(gear)
	await _sheet_settle()   # 0.3.5 item 7: the sheet slides up over sheet_slide_seconds
	return (_nn(m, "SettingsPanel") as Control).is_visible_in_tree()


func _au_close(m: Node) -> void:
	var c: Control = _nn(m, "SettingsCloseButton") as Control
	if c != null and c.is_visible_in_tree():
		await _pt_tap(c)


## The row's text: a Label or a CheckButton under SettingsPanel whose text is the translated key.
func _au_row_label(m: Node, key: String) -> Control:
	var want: String = TranslationServer.translate(key)
	for n in (_nn(m, "SettingsPanel") as Node).find_children("*", "Control", true, false):
		if (n is Label or n is BaseButton) and String(n.get("text")) == want:
			return n as Control
	return null


## Sound off mutes SFX only, Music off mutes Music only, on again unmutes; both on at the start; each row is a real tap; twice.
# goal T7.1
func t_settings_sound_music_switches_mute_own_bus_only_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	_au_remember()
	var panel: Control = _nn(m, "SettingsPanel") as Control
	var sw: Dictionary = {}
	for id in AU_SWITCHES:
		sw[id] = _nn(m, AU_SWITCHES[id][0]) as Control
		ck(sw[id] != null, "%s: the scene has the node %s" % [id, AU_SWITCHES[id][0]])
	if panel == null or sw["sound"] == null or sw["music"] == null:
		_fin()
		return
	for id in AU_SWITCHES:
		ck(AudioServer.get_bus_index(AU_SWITCHES[id][2]) >= 0, "%s: the bus %s exists" % [id, AU_SWITCHES[id][2]])
	for run in [1, 2]:
		var L: String = "run %d" % run
		ck(not _au_muted("SFX") and not _au_muted("Music"), "%s step start: both buses unmuted (both on by default)" % L)
		ck(await _au_open(m), "%s step gear: Settings opens" % L)
		for id in AU_SWITCHES:
			ck(sw[id].is_visible_in_tree(), "%s step gear: the %s switch shows" % [L, id])
			ck(panel.get_global_rect().encloses(sw[id].get_global_rect()), "%s step gear: the %s switch is inside the sheet" % [L, id])
			ck((sw[id] as BaseButton).button_pressed, "%s step gear: the %s switch reads on" % [L, id])
		await _pt_tap(sw["sound"])
		ck(_au_muted("SFX"), "%s step Sound off: SFX is muted at once" % L)
		ck(not _au_muted("Music"), "%s step Sound off: Music stays unmuted" % L)
		ck(not (sw["sound"] as BaseButton).button_pressed and (sw["music"] as BaseButton).button_pressed, "%s step Sound off: only the Sound switch reads off" % L)
		await _pt_tap(sw["sound"])
		ck(not _au_muted("SFX") and not _au_muted("Music"), "%s step Sound on: both unmuted again" % L)
		await _pt_tap(sw["music"])
		ck(_au_muted("Music"), "%s step Music off: Music is muted at once" % L)
		ck(not _au_muted("SFX"), "%s step Music off: SFX stays unmuted" % L)
		await _pt_tap(sw["sound"])
		ck(_au_muted("Music") and _au_muted("SFX"), "%s step both off: both muted" % L)
		await _pt_tap(sw["music"])
		await _pt_tap(sw["sound"])
		ck(not _au_muted("SFX") and not _au_muted("Music"), "%s step both on: both unmuted" % L)
		await _au_close(m)
		ck(not panel.is_visible_in_tree(), "%s step Close: the sheet closes" % L)
	_fin()


## Both rows read Sound / Music in English and Sons / Musique in French, after a switch of language with the sheet open; twice.
# goal T7.1
func t_settings_sound_music_rows_read_sons_musique_in_french_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var fr_btn: Control = _nn(m, "LangFrenchButton") as Control
	var en_btn: Control = _nn(m, "LangEnglishButton") as Control
	if fr_btn == null or en_btn == null:
		_fin()
		return
	for run in [1, 2]:
		var L: String = "run %d" % run
		ck(await _au_open(m), "%s step gear: Settings opens" % L)
		for id in AU_SWITCHES:
			var key: String = AU_SWITCHES[id][1]
			eq(TranslationServer.translate(key), key.trim_prefix("settings_").capitalize(), "%s step English: %s reads the English word" % [L, key])
			var lab: Control = _au_row_label(m, key)
			ck(lab != null and lab.is_visible_in_tree(), "%s step English: a row label shows %s" % [L, key])
		await _pt_tap(fr_btn)
		for id in AU_SWITCHES:
			var key: String = AU_SWITCHES[id][1]
			eq(TranslationServer.translate(key), AU_SWITCHES[id][3], "%s step Français: %s reads %s" % [L, key, AU_SWITCHES[id][3]])
			var lab: Control = _au_row_label(m, key)
			ck(lab != null and lab.is_visible_in_tree(), "%s step Français: the open sheet's row shows %s at once" % [L, AU_SWITCHES[id][3]])
		await _pt_tap(en_btn)
		for id in AU_SWITCHES:
			var lab: Control = _au_row_label(m, AU_SWITCHES[id][1])
			ck(lab != null and lab.is_visible_in_tree(), "%s step English again: the row label is back in English" % L)
		await _au_close(m)
	_fin()


## The choice survives a reload of the settings file (a test path, not the player's file): both off, reload, both buses muted and both switches off.
# goal T7.1
func t_settings_audio_choice_survives_reload_of_settings_json_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	_au_remember()
	var ui: Node = null
	for n in get_nodes_in_group("settings_ui"):
		ui = n
	ck(ui != null, "the settings node (group settings_ui) exists")
	if ui == null:
		_fin()
		return
	# Finding if missing: the spec asks for a test path, SETTINGS_PATH is a const and nothing reloads it (open question in the report).
	ck(ui.get("settings_path") != null, "the settings node has a settings_path to point at a test file (the player's user://settings.json must not be touched)")
	ck(ui.has_method("reload_audio_settings"), "the settings node has reload_audio_settings() to re-read the file as a restart does")
	if ui.get("settings_path") == null or not ui.has_method("reload_audio_settings"):
		_fin()
		return
	ui.set("settings_path", AU_TEST_PATH)
	for run in [1, 2]:
		var L: String = "run %d" % run
		await _au_open(m)
		for id in AU_SWITCHES:
			var s: Control = _nn(m, AU_SWITCHES[id][0]) as Control
			if (s as BaseButton).button_pressed:
				await _pt_tap(s)
		ck(_au_muted("SFX") and _au_muted("Music"), "%s step off: both buses muted" % L)
		ck(FileAccess.file_exists(AU_TEST_PATH), "%s step off: the choice is written to the test path" % L)
		for id in AU_SWITCHES:
			AudioServer.set_bus_mute(AudioServer.get_bus_index(AU_SWITCHES[id][2]), false)
		ui.call("reload_audio_settings")
		await _frames(2)
		ck(_au_muted("SFX") and _au_muted("Music"), "%s step reload: both buses muted again from the file" % L)
		for id in AU_SWITCHES:
			ck(not (_nn(m, AU_SWITCHES[id][0]) as BaseButton).button_pressed, "%s step reload: the %s switch reads off" % [L, id])
		for id in AU_SWITCHES:
			await _pt_tap(_nn(m, AU_SWITCHES[id][0]) as Control)
		ck(not _au_muted("SFX") and not _au_muted("Music"), "%s step on: both unmuted" % L)
		ui.call("reload_audio_settings")
		ck(not _au_muted("SFX") and not _au_muted("Music"), "%s step reload on: stays unmuted" % L)
		await _au_close(m)
	_fin()
