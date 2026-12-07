extends "res://tests/test_loops.gd"

# Quinn: 0.3.4 item 6 (the backing-track slot), written from game/specs/0.3.4-audio.md, contract line T6.1.
# Spec names used: child MusicPlayer of main, the file res://assets/audio/music/main_theme.ogg, the Music bus.
# The spec fixes the no-file case only: nothing plays and the game starts without error (one warning, not capturable here).

const MU_TRACK: String = "res://assets/audio/music/main_theme.ogg"


func _mu_any_playing(node: Node) -> bool:
	if node is AudioStreamPlayer and (node as AudioStreamPlayer).playing:
		return true
	if node.has_method("is_playing") and bool(node.call("is_playing")):
		return true
	for c in node.get_children():
		if _mu_any_playing(c):
			return true
	return false


## No main_theme.ogg: the game starts, MusicPlayer exists and plays nothing. Twice.
# goal T6.1
func t_music_player_plays_nothing_when_main_theme_ogg_is_absent_twice() -> void:
	# 12/6: main_theme.ogg now exists (Jemmy Lafontaine's track), so the no-file case points the player at a missing path
	var missing: String = "res://assets/audio/music/no_such_track.ogg"
	ck(not ResourceLoader.exists(missing), "precondition: %s is absent" % missing)
	MusicPlayer.track_path_override = missing
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco().call("reset")
		var m: Node = await _mk_main()
		ck(m != null, "%s step start: the game starts without the track" % L)
		if m == null:
			_fin()
			return
		await _frames(6)
		var mp: Node = _nn(m, "MusicPlayer")
		ck(mp != null, "%s step start: main has the child MusicPlayer" % L)
		if mp != null:
			ck(mp.get_parent() == m, "%s step start: MusicPlayer is a child of main" % L)
			ck(not _mu_any_playing(mp), "%s step start: MusicPlayer is not playing" % L)
			ck(mp.find_children("*", "AudioStreamPlayer", true, false).is_empty(),
					"%s step start: no player node was made for a missing file" % L)
		_pt_drop(m)
	MusicPlayer.track_path_override = ""   # later tests get the real track
	_eco().call("reset")
	_fin()


# ---- 12/6 settings pass: the real track, volume sliders, drawn switches, composer credit (settings_ui.gd, settings_style.gd) ----
const MU_SLIDERS: Dictionary = {"sound": ["SoundVolumeSlider", "SFX"], "music": ["MusicVolumeSlider", "Music"]}
const MU_TEST_PATH: String = "user://test_settings_12_6.json"


func _mu_settings_ui() -> Node:
	var ui: Node = null
	for n in get_nodes_in_group("settings_ui"):
		ui = n
	return ui


## WCAG relative luminance: sRGB channels linearised first (Color.get_luminance skips that step).
func _mu_rel_lum(c: Color) -> float:
	var ch: Array = []
	for v in [c.r, c.g, c.b]:
		ch.append(v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4))
	return 0.2126 * ch[0] + 0.7152 * ch[1] + 0.0722 * ch[2]


## Put the volumes (static, shared by every test) back to the defaults so no later test starts quiet.
func _mu_restore_volumes(ui: Node) -> void:
	if ui != null:
		ui.call("set_volume", "sound", 1.0)
		ui.call("set_volume", "music", 0.5)
	for p in [MU_TEST_PATH, "user://test_settings_12_6_absent.json"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## main_theme.ogg exists, loops, and MusicPlayer plays it at GameConfig.music_db (a quiet placeholder).
func t_music_player_loads_main_theme_ogg_and_plays_at_music_db_twice() -> void:
	ck(ResourceLoader.exists(MU_TRACK), "main_theme.ogg exists and is imported")
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco().call("reset")
		var m: Node = await _mk_main()
		ck(m != null, "%s step start: the game starts" % L)
		if m == null:
			_fin()
			return
		await _frames(6)
		var mp: Node = _nn(m, "MusicPlayer")
		ck(mp != null and _mu_any_playing(mp), "%s step start: MusicPlayer is playing" % L)
		if mp != null:
			var players: Array = mp.find_children("*", "AudioStreamPlayer", true, false)
			ck(players.size() == 1, "%s step start: one player node" % L)
			if players.size() == 1:
				var p: AudioStreamPlayer = players[0]
				var want: float = float(_cfg().get("music_db"))
				ck(is_equal_approx(p.volume_db, want), "%s step start: volume_db is music_db" % L)
				ck(want <= -15.0, "%s step start: the default music_db is quiet (<= -15 dB)" % L)
				ck(p.stream is AudioStreamOggVorbis and (p.stream as AudioStreamOggVorbis).loop, "%s step start: the stream is Ogg Vorbis and loops" % L)
		_pt_drop(m)
	_eco().call("reset")
	_fin()


## Each slider drives its own bus: 0 mutes, 100 = the bus default level (0 dB), 50 on the dB curve; saved and restored by reload.
func t_settings_volume_sliders_set_bus_volume_zero_mutes_hundred_default_and_survive_reload_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	_au_remember()
	var ui: Node = _mu_settings_ui()
	ck(ui != null, "the settings node exists")
	if ui == null:
		_fin()
		return
	ui.set("settings_path", MU_TEST_PATH)
	for run in [1, 2]:
		var L: String = "run %d" % run
		await _au_open(m)
		for id in MU_SLIDERS:
			var sl: HSlider = _nn(m, MU_SLIDERS[id][0]) as HSlider
			ck(sl != null, "%s %s: the sheet has %s" % [L, id, MU_SLIDERS[id][0]])
			if sl == null:
				continue
			var bus: int = AudioServer.get_bus_index(MU_SLIDERS[id][1])
			ck(sl.min_value == 0.0 and sl.max_value == 100.0, "%s %s: slider runs 0-100" % [L, id])
			sl.value = 100
			var full: float = AudioServer.get_bus_volume_db(bus)
			ck(not AudioServer.is_bus_mute(bus), "%s %s: 100 is not muted" % [L, id])
			ck(absf(full) < 0.01, "%s %s: 100 is the bus default level (0 dB), got %.2f" % [L, id, full])
			sl.value = 50
			ck(absf(AudioServer.get_bus_volume_db(bus) - linear_to_db(0.5)) < 0.01, "%s %s: 50 follows linear_to_db(0.5)" % [L, id])
			sl.value = 0
			ck(AudioServer.is_bus_mute(bus), "%s %s: 0 mutes the bus" % [L, id])
		(_nn(m, "MusicVolumeSlider") as HSlider).value = 30
		(_nn(m, "SoundVolumeSlider") as HSlider).value = 70
		ck(FileAccess.file_exists(MU_TEST_PATH), "%s: the volumes are written to the test path" % L)
		(_nn(m, "MusicVolumeSlider") as HSlider).set_value_no_signal(5)
		ui.call("reload_audio_settings")
		ck(is_equal_approx((_nn(m, "MusicVolumeSlider") as HSlider).value, 30.0), "%s: music 30 survives reload" % L)
		ck(is_equal_approx((_nn(m, "SoundVolumeSlider") as HSlider).value, 70.0), "%s: sound 70 survives reload" % L)
		ck(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) - linear_to_db(0.3)) < 0.01, "%s: the Music bus is back at 30%%" % L)
		await _au_close(m)
	_mu_restore_volumes(ui)
	_pt_drop(m)
	_fin()


## Defaults with no file: music about 50%, sound effects 100%.
func t_settings_volume_defaults_are_music_half_sfx_full_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	_au_remember()
	var ui: Node = _mu_settings_ui()
	if ui == null:
		ck(false, "the settings node exists")
		_fin()
		return
	ui.set("settings_path", "user://test_settings_12_6_absent.json")
	ui.call("reload_audio_settings")
	ck(is_equal_approx((_nn(m, "MusicVolumeSlider") as HSlider).value, 50.0), "music defaults to 50")
	ck(is_equal_approx((_nn(m, "SoundVolumeSlider") as HSlider).value, 100.0), "sound effects default to 100")
	_mu_restore_volumes(ui)
	_pt_drop(m)
	_fin()


## The switches are drawn pills at least 120x60 and their touch rect covers the drawn size.
func t_settings_switches_are_drawn_pills_at_least_120_by_60_with_matching_touch_rect_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	_au_remember()
	await _au_open(m)
	for sw_name in ["SoundSwitch", "MusicSwitch", "MotionSwitch"]:
		var sw: CheckButton = _nn(m, sw_name) as CheckButton
		ck(sw != null, "%s exists" % sw_name)
		if sw == null:
			continue
		var tex: Texture2D = sw.get_theme_icon("checked")
		ck(tex != null and tex.get_width() >= 120 and tex.get_height() >= 60, "%s: the drawn 'on' pill is at least 120x60" % sw_name)
		ck(sw.get_theme_icon("unchecked").get_size() == tex.get_size(), "%s: the off pill is the same size" % sw_name)
		ck(sw.size.x >= tex.get_width() and sw.size.y >= tex.get_height(), "%s: the touch rect (%s) covers the drawn pill (%s)" % [sw_name, sw.size, tex.get_size()])
	await _au_close(m)
	_pt_drop(m)
	_fin()


## The sheet with its two new rows and the credit fits the viewport; the credit sits right under the Music slider, EN and FR.
func t_settings_sheet_fits_viewport_and_credit_under_music_slider_reads_en_fr_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	_au_remember()
	var saved_locale: String = TranslationServer.get_locale()
	for loc in ["en", "fr"]:
		TranslationServer.set_locale(loc)
		await _au_open(m)
		await _frames(3)
		var panel: Control = _nn(m, "SettingsPanel") as Control
		var vp: Rect2 = m.get_viewport().get_visible_rect()
		var r: Rect2 = panel.get_global_rect()
		ck(r.position.y >= vp.position.y - 0.5 and r.end.y <= vp.end.y + 0.5 and r.position.x >= vp.position.x - 0.5 and r.end.x <= vp.end.x + 0.5,
				"%s: the sheet %s fits the viewport %s" % [loc, r, vp])
		var credit: Label = _nn(m, "MusicCreditLabel") as Label
		var slider: Control = _nn(m, "MusicVolumeSlider") as Control
		ck(credit != null and slider != null, "%s: the credit label and the Music slider exist" % loc)
		if credit != null and slider != null:
			var want: String = "Music by Jemmy Lafontaine" if loc == "en" else "Musique de Jemmy Lafontaine"
			ck(credit.text == want, "%s: the credit reads '%s', got '%s'" % [loc, want, credit.text])
			var gap: float = credit.get_global_rect().position.y - slider.get_global_rect().end.y
			ck(gap >= -1.0 and gap <= 60.0, "%s: the credit sits right under the Music slider (gap %.0f px)" % [loc, gap])
			ck(credit.get_theme_font_size("font_size") >= 28, "%s: the credit text is at least 28 px" % loc)
			ck(credit.is_visible_in_tree(), "%s: the credit is visible" % loc)
			# 12/6 play-test: ink labels on the dark-brown sheet were unreadable; every Label on the sheet must contrast with it (WCAG 4.5:1)
			var bg_box: StyleBoxFlat = panel.get_theme_stylebox("panel") as StyleBoxFlat
			if bg_box != null:
				for lab in panel.find_children("*", "Label", true, false):
					if not (lab as Label).is_visible_in_tree() or (lab as Label).text == "" or lab.name == "TextMirror":   # TextMirror = a button's caption, on the button face
						continue
					var fc: Color = (lab as Label).get_theme_color("font_color")
					var l1: float = _mu_rel_lum(fc)
					var l2: float = _mu_rel_lum(bg_box.bg_color)
					var ratio: float = (maxf(l1, l2) + 0.05) / (minf(l1, l2) + 0.05)
					ck(ratio >= 4.5, "%s: '%s' (%s) contrasts with the sheet (%.1f:1, needs 4.5)" % [loc, (lab as Label).text, lab.name, ratio])
		await _au_close(m)
	TranslationServer.set_locale(saved_locale)
	_pt_drop(m)
	_fin()
