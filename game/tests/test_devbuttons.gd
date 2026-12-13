extends "res://tests/test_save.gd"

# Quinn: 0.4 Dev buttons (game/specs/0.4-full-automation.md "Dev mode and config"): +1 Deep Frame / Artisanal / Overflow (free), Save now, Delete save, Away 1 h.
# A Dev button is found by its exact text and pressed with its `pressed` signal (the panel is a developer tool, not a player input path).
# The save tests point save_path at the scratch file and turn save_enabled on only inside themselves.


func _db_press(b: Button) -> void:
	if b != null:
		b.pressed.emit()
	await _frames(3)


## One free level per press, money unchanged, capped at the config max. `maxid` is the config key of the max level. Twice from a new farm.
func _db_level_button(text: String, id: String, maxkey: String) -> void:
	_set_dev_mode(true)
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var b: Button = _cb_dev_button(m, text)
	ck(b != null, "the Dev panel has a '%s' button" % text)
	if b == null:
		_fin()
		return
	var e: Node = _eco()
	var top: int = int(cv(maxkey))
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		var money0: Variant = e.get("money")
		ck(top >= 2, "%s step setup: the max level is at least 2" % L)
		await _db_press(b)
		eq(int(e.call("level", id)), 1, "%s step press: level 1 after one press" % L)
		eq(e.get("money"), money0, "%s step press: no money spent" % L)
		await _db_press(b)
		eq(int(e.call("level", id)), 2, "%s step press again: level 2" % L)
		e.call("set_level", id, top)
		await _db_press(b)
		eq(int(e.call("level", id)), top, "%s step at max: a press leaves the level at the max" % L)
	e.call("reset")
	_fin()


# goal Dev buttons
func t_dev_plus_one_deep_frame_free_raises_level_capped_twice() -> void:
	await _db_level_button("+1 Deep Frame (free)", "deep_frame", "deep_frame_max_level")


# goal Dev buttons
func t_dev_plus_one_artisanal_free_raises_level_capped_twice() -> void:
	await _db_level_button("+1 Artisanal (free)", "artisanal", "artisanal_max_level")


# goal Dev buttons
func t_dev_plus_one_overflow_free_raises_level_capped_twice() -> void:
	await _db_level_button("+1 Overflow (free)", "overflow_storage", "overflow_storage_max_level")


## "Save now" writes the scratch file (with a version); "Delete save" removes it. Twice.
# goal Dev buttons
func t_dev_save_now_writes_and_delete_save_removes_the_file_twice() -> void:
	_set_dev_mode(true)
	_eco_reset()
	_sv_rm()
	var f: Dictionary = await _sv_farm()
	if not bool(f["ok"]):
		_fin()
		return
	var m: Node = f["m"]
	var save: Button = _cb_dev_button(m, "Save now")
	var del: Button = _cb_dev_button(m, "Delete save")
	ck(save != null and del != null, "the Dev panel has 'Save now' and 'Delete save' buttons")
	if save != null and del != null:
		for run in [1, 2]:
			var L: String = "run %d" % run
			ck(not FileAccess.file_exists(SV_PATH), "%s step start: no save file" % L)
			await _db_press(save)
			ck(FileAccess.file_exists(SV_PATH), "%s step save: 'Save now' writes the file" % L)
			ck(_sv_read().has("version"), "%s step save: the file has a version" % L)
			await _db_press(del)
			ck(not FileAccess.file_exists(SV_PATH), "%s step delete: 'Delete save' removes the file" % L)
	_sv_free(f)
	_sv_rm()
	_eco_reset()
	_fin()


## "Away 1 h": 3600 s counted (up to the offline cap) and the Welcome back sheet shows; a real tap on its button closes it. Twice.
# goal Dev buttons
func t_dev_away_one_hour_counts_3600_seconds_and_shows_welcome_back_twice() -> void:
	_set_dev_mode(true)
	_eco_reset()
	_sv_rm()
	var f: Dictionary = await _sv_farm()
	if not bool(f["ok"]):
		_fin()
		return
	var m: Node = f["m"]
	var b: Button = _cb_dev_button(m, "Away 1 h")
	var sheet: Node = m.find_child("WelcomeBackSheet", true, false)
	ck(b != null, "the Dev panel has an 'Away 1 h' button")
	ck(sheet != null, "the main scene has a WelcomeBackSheet")
	if b != null and sheet != null:
		var want: float = minf(3600.0, float(cv("offline_cap_seconds")))
		for run in [1, 2]:
			var L: String = "run %d" % run
			ck(not (sheet as CanvasItem).visible, "%s step start: the sheet is hidden" % L)
			await _db_press(b)
			var res: Dictionary = (f["sg"] as Node).get("offline_result")
			eq(float(res["seconds"]), want, "%s step away: 3600 s counted" % L)
			ck((sheet as CanvasItem).visible, "%s step away: the Welcome back sheet shows" % L)
			var ok: Button = sheet.find_child("WelcomeBackOkButton", true, false) as Button
			if ok != null:
				await _pt_tap(ok)
			ck(not (sheet as CanvasItem).visible, "%s step close: a real tap on its button closes it" % L)
	_sv_free(f)
	_sv_rm()
	_eco_reset()
	_fin()
