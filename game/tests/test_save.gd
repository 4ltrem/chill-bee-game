extends "res://tests/test_longfork.gd"

# Quinn: 0.4 item 10 (save and load), written from game/specs/0.4-full-automation.md before the code, contract line T10.1.
# Spec names used: user://save.json with a `version`, SaveGame's `save_path` (tests point it at a scratch file) on the main scene's `save_game`
# node, config save_enabled, and the app-pause notification. Expected values are read from the live game, never from the file.


## A full farm saved, reset, loaded comes back equal on every saved field; a farm saved again from the loaded one comes back equal too.
# goal T10.1
func t_save_full_farm_roundtrip_equal_on_every_saved_field_twice() -> void:
	_eco_reset()
	_sv_rm()
	var f: Dictionary = await _sv_farm()
	if not bool(f["ok"]):
		_fin()
		return
	_sv_fill(f)
	var want: Dictionary = _sv_capture(f)
	ck(bool(want["thriving"]), "step setup: thriving has fired")
	ck(int(want["habitat"]) != int(cv("habitat_health_start")), "step setup: Habitat Health is not at its start value")
	ck(int(want["phase"]) == 2 and int(want["money"]) > 0 and float(want["overflow"]) > 0.0, "step setup: money, phase 2 and overflow are set")
	ck(bool((f["sg"] as Node).call("save")), "step save: the save wrote the scratch file")
	var file: Dictionary = _sv_read()
	ck(file.has("version"), "step save: the file has a version")
	_sv_free(f)
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco_reset()
		var g: Dictionary = await _sv_farm()
		if not bool(g["ok"]):
			break
		ck(int(_eco().get("money")) == 0, "%s step reset: a new farm starts with no money" % L)
		ck(bool((g["sg"] as Node).call("load_game")), "%s step load: the file loads" % L)
		_sv_compare(_sv_capture(g), want, "%s step load" % L)
		eq(int((g["cent"] as Node).get("state")), int(Centrifuge.State.FULL), "%s step load: the full bucket loads FULL" % L)
		ck(bool((g["sg"] as Node).call("save")), "%s step save again: the loaded farm saves" % L)
		_sv_free(g)
	_sv_rm()
	_eco_reset()
	_fin()


## A batch in progress loads as a FULL bucket holding the same unbottled jars.
# goal T10.1
func t_save_batch_in_progress_loads_as_full_bucket_with_same_unbottled_jars_twice() -> void:
	_eco_reset()
	_sv_rm()
	var f: Dictionary = await _sv_farm()
	if not bool(f["ok"]):
		_fin()
		return
	var cent: Node = f["cent"]
	cent.call("add_cells", int(cent.call("capacity_cells")), 0.0, 0.0)
	await _until(func() -> bool: return int(cent.get("state")) == int(Centrifuge.State.FULL), 10.0)
	eq(int(cent.get("state")), int(Centrifuge.State.FULL), "step setup: the bucket is FULL")
	var cells: int = int(cent.get("cells"))
	var leftover: float = float(cent.get("leftover_jars"))
	_land_lid(cent)   # spec 0.3.2 item 11: a begin_crank before the lid lands only queues
	cent.call("begin_crank")   # the Spin tap
	var spinning: bool = int(cent.get("state")) in [int(Centrifuge.State.CRANKING), int(Centrifuge.State.DONE), int(Centrifuge.State.BOTTLING)]
	ck(spinning, "step setup: a batch is in progress (cranking, done or bottling)")
	(f["sg"] as Node).call("save")
	_sv_free(f)
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco_reset()
		var g: Dictionary = await _sv_farm()
		if not bool(g["ok"]):
			break
		(g["sg"] as Node).call("load_game")
		var c2: Node = g["cent"]
		eq(int(c2.get("state")), int(Centrifuge.State.FULL), "%s step load: a batch in progress loads FULL" % L)
		ck(int(c2.get("cells")) > 0 and int(c2.get("cells")) <= cells,"%s step load: the bucket holds the unbottled honey (cells %d of %d, leftover %s of %s)" % [L, int(c2.get("cells")), cells, str(c2.get("leftover_jars")), str(leftover)])
		_sv_free(g)
	_sv_rm()
	_eco_reset()
	_fin()


## A truck that was away loads home with its held money credited, once.
# goal T10.1
func t_save_away_truck_loads_home_with_its_money_credited_twice() -> void:
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco_reset()
		_sv_rm()
		var f: Dictionary = await _sv_farm()
		if not bool(f["ok"]):
			break
		var truck: Node = f["truck"]
		truck.set("loaded_jars", int(truck.get("capacity")))
		var amount: int = int(truck.call("sell"))
		ck(amount > 0, "%s step sell: the sale held money (%d)" % [L, amount])
		var away: bool = await _until(func() -> bool: return bool(truck.get("away")), 10.0)
		ck(away, "%s step away: the truck left (diag: away %s, held %s, loaded %s, capacity %s, amount %d)" % [L, str(truck.get("away")), str(truck.get("held_money")), str(truck.get("loaded_jars")), str(truck.get("capacity")), amount])
		var money_before: int = int(_eco().get("money"))
		eq(int(truck.get("held_money")), amount, "%s step away: the money is held on the truck" % L)
		(f["sg"] as Node).call("save")
		_sv_free(f)
		_eco_reset()
		var g: Dictionary = await _sv_farm()
		if not bool(g["ok"]):
			break
		(g["sg"] as Node).call("load_game")
		var t2: Node = g["truck"]
		ck(not bool(t2.get("away")), "%s step load: the truck is home" % L)
		eq(int(t2.get("held_money")), 0, "%s step load: nothing is still held" % L)
		eq(int(_eco().get("money")), money_before + amount, "%s step load: the held money was credited once" % L)
		_sv_free(g)
	_sv_rm()
	_eco_reset()
	_fin()


## A missing file, a file of garbage, valid JSON of the wrong shape and a file with a higher `version` each start a new farm, with no error.
# goal T10.1
func t_save_missing_garbage_and_newer_version_each_start_a_new_farm_twice() -> void:
	_eco_reset()
	_sv_rm()
	var f: Dictionary = await _sv_farm()
	if not bool(f["ok"]):
		_fin()
		return
	_sv_fill(f)
	(f["sg"] as Node).call("save")
	var valid: Dictionary = _sv_read()
	ck(valid.has("version"), "step setup: a valid file has a version")
	_sv_free(f)
	var newer: Dictionary = valid.duplicate(true)
	newer["version"] = int(valid.get("version", 0)) + 1
	var cases: Array = [["missing", null], ["garbage", "{ this is \u0001 not json ]]]"], ["wrong shape", "[1, 2, 3]"], ["newer version", JSON.stringify(newer)]]
	for run in [1, 2]:
		for c in cases:
			var L: String = "run %d %s" % [run, str(c[0])]
			_eco_reset()
			_sv_rm()
			if c[1] != null:
				_sv_write(str(c[1]))
			var g: Dictionary = await _sv_farm()
			if not bool(g["ok"]):
				continue
			var fresh: Dictionary = _sv_capture(g)
			var loaded: bool = bool((g["sg"] as Node).call("load_game"))
			ck(not loaded, "%s step load: no farm was loaded" % L)
			_sv_compare(_sv_capture(g), fresh, "%s step load: the new farm is untouched" % L)
			eq(int(_eco().get("money")), 0, "%s step load: no money from the file" % L)
			eq(int(_eco().get("phase")), 1, "%s step load: phase 1" % L)
			eq(int(_eco().call("level", "heated_fork")), 0, "%s step load: no upgrade level from the file" % L)
			_sv_free(g)
	_sv_rm()
	_eco_reset()
	_fin()


## With save_enabled false no file is written (interval, purchase, app pause) and none is read.
# goal T10.1
func t_save_disabled_writes_no_file_and_reads_none_twice() -> void:
	_eco_reset()
	_sv_rm()
	var f: Dictionary = await _sv_farm()
	if not bool(f["ok"]):
		_fin()
		return
	_sv_fill(f)
	ck(bool((f["sg"] as Node).call("save")), "step setup: with saving on, the save writes the file")
	var kept: String = FileAccess.get_file_as_string(SV_PATH)
	_sv_free(f)
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco_reset()
		_sv_rm()
		_set_cfg("save_enabled", false)
		var g: Dictionary = await _sv_farm()   # _sv_farm sets it true again: turn it off after the scene is made
		if not bool(g["ok"]):
			break
		_set_cfg("save_enabled", false)
		(g["sg"] as Node).call("save")
		(g["m"] as Node).propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
		_eco().set("money", int(_eco().call("cost", "heated_fork")))
		_eco().call("buy", "heated_fork")
		await _wait(float(cv("save_interval_seconds")) + 1.0)
		ck(not FileAccess.file_exists(SV_PATH), "%s step write: no file after a save call, an app pause, a purchase and the save interval" % L)
		_sv_write(kept)
		_eco_reset()
		ck(not bool((g["sg"] as Node).call("load_game")), "%s step read: a valid file is not read" % L)
		eq(int(_eco().get("money")), 0, "%s step read: nothing came from the file" % L)
		_sv_free(g)
	_sv_rm()
	_eco_reset()
	_fin()


## Exit by app pause: the farm saves itself (no explicit save call), and the file loads.
# goal T10.1
func t_save_on_app_pause_writes_the_file_twice() -> void:
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco_reset()
		_sv_rm()
		var f: Dictionary = await _sv_farm()
		if not bool(f["ok"]):
			break
		_sv_fill(f)
		var want: Dictionary = _sv_capture(f)
		ck(not FileAccess.file_exists(SV_PATH), "%s step setup: no file yet" % L)
		(f["m"] as Node).propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
		ck(FileAccess.file_exists(SV_PATH), "%s step pause: the app pause wrote the file" % L)
		_sv_free(f)
		_eco_reset()
		var g: Dictionary = await _sv_farm()
		if not bool(g["ok"]):
			break
		ck(bool((g["sg"] as Node).call("load_game")), "%s step load: the paused save loads" % L)
		eq(int(_eco().get("money")), int(want["money"]), "%s step load: money as at the pause" % L)
		_sv_free(g)
	_sv_rm()
	_eco_reset()
	_fin()
