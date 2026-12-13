extends "res://tests/test_mutation_finds.gd"

# Quinn: 0.4 items 1 and 10, shared steps of test_longfork.gd and test_save.gd, written from game/specs/0.4-full-automation.md.
# Every number comes from the config. Cell states are the GDD's (0 Capped, 1 Uncapped, 2 Extracted).

const SV_PATH: String = "user://qa_save_scratch.json"   # the scratch file the tests point save_path at (never the player's save.json)
const SV_CAPPED: int = 0
const SV_UNCAPPED: int = 1
const SV_EXTRACTED: int = 2
const SV_AUTOMATION: Array[String] = ["motor", "auto_scraper", "auto_sell"]   # set last: they act on their own once a frame runs


## Every upgrade id the Economy knows (its UPGRADE_IDS constant).
func _sv_ids() -> Array:
	return (_eco().get_script() as Script).get_script_constant_map()["UPGRADE_IDS"]


func _sv_rm() -> void:
	if FileAccess.file_exists(SV_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SV_PATH))


func _sv_write(text: String) -> void:
	var f := FileAccess.open(SV_PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _sv_read() -> Dictionary:
	if not FileAccess.file_exists(SV_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SV_PATH))
	return parsed if parsed is Dictionary else {}


## A running farm with saving on and its SaveGame pointed at the scratch file; the fill is frozen so nothing arrives by itself.
## {"ok","m","hive","cent","truck","pile","sg"}.
func _sv_farm() -> Dictionary:
	_set_cfg("save_enabled", true)
	_set_cfg("base_seconds_per_jar", 1.0e9)
	var m: Node = await _mk_main()
	var out: Dictionary = {"ok": false, "m": m}
	if m == null:
		return out
	var sg: Node = m.get("save_game") as Node
	ck(sg != null, "the main scene has a save_game node (spec item 10: a new save_game.gd)")
	var parts: Dictionary = {"hive": _nn(m, "Hive"), "cent": _nn(m, "Centrifuge"), "truck": _nn(m, "Truck"), "pile": _nn(m, "Pile")}
	if sg == null or parts.values().has(null):
		return out
	sg.set("save_path", SV_PATH)
	out.merge(parts)
	out["sg"] = sg
	out["ok"] = true
	return out


## Builds the spec's farm: money, levels, phase 2, Habitat Health (thriving fired), a part-harvested hive (Capped, Uncapped and Extracted cells),
## overflow, pending honey, a pile, a full bucket and a part-loaded truck. The automation upgrades are bought last, so the farm does not act
## before the save.
func _sv_fill(f: Dictionary) -> void:
	var e: Node = _eco()
	var hive: Node = f["hive"]
	var cent: Node = f["cent"]
	var truck: Node = f["truck"]
	var pile: Node = f["pile"]
	var ids: Array = _sv_ids()
	for i in ids.size():
		var id: String = str(ids[i])
		if SV_AUTOMATION.has(id):
			continue
		e.call("set_level", id, mini(i % 3 + 1, int(e.call("max_level", id))))
	hive.call("fill_now")
	var cells: PackedByteArray = (hive.get("frames") as Array)[0]
	var cpf: int = cells.size()
	for c in range(0, cpf, 3):
		hive.call("scrape", 0, c)   # part-harvested: every third cell of frame 0 is Extracted
	cells = (hive.get("frames") as Array)[0]
	cells[1] = SV_UNCAPPED
	(hive.get("frames") as Array)[0] = cells
	hive.set("overflow", float(hive.get("overflow_capacity")) * 0.5)
	hive.set("_pending", float(hive.call("cell_value")) * 0.5)
	pile.call("add", _cpf() + 1, 0.0)
	cent.call("add_cells", int(cent.call("capacity_cells")), 0.0, 0.0)
	e.call("add_habitat", int(cv("habitat_thriving")) - int(e.get("habitat_health")) + 1)   # thriving fires at the threshold
	e.set("money", int(cv("long_fork_cost")) * 3 + 1)
	truck.set("loaded_jars", int(float(truck.get("capacity")) * 0.5))
	truck.set("crate_jars", int(truck.get("capacity")) + 2)
	for id in SV_AUTOMATION:
		e.call("set_level", id, 1)
	e.set("phase", 2)


## Every field the spec lists, read from the live game (never from the save file).
func _sv_capture(f: Dictionary) -> Dictionary:
	var e: Node = _eco()
	var levels: Dictionary = {}
	for id in _sv_ids():
		levels[id] = int(e.call("level", id))
	var frames: Array = []
	for i in int((f["hive"] as Node).call("frame_count")):
		frames.append((f["hive"] as Node).call("frame_cells", i))
	return {"money": int(e.get("money")), "levels": levels, "phase": int(e.get("phase")), "habitat": int(e.get("habitat_health")),
			"thriving": bool(e.get("_thriving_fired")), "frames": frames, "overflow": float((f["hive"] as Node).get("overflow")),
			"pending": float((f["hive"] as Node).get("_pending")), "pile": int((f["pile"] as Node).get("cells")),
			"bucket_cells": int((f["cent"] as Node).get("cells")), "bucket_leftover": float((f["cent"] as Node).get("leftover_jars")),
			"loaded": int((f["truck"] as Node).get("loaded_jars")), "crate": int((f["truck"] as Node).get("crate_jars"))}


func _sv_compare(got: Dictionary, want: Dictionary, label: String) -> void:
	for k in want:
		if want[k] is float:
			near(float(got[k]), float(want[k]), 0.0001, "%s: saved field %s" % [label, k])
		else:
			eq(got[k], want[k], "%s: saved field %s" % [label, k])


## Frees a farm made by _sv_farm (the test makes a second one next).
func _sv_free(f: Dictionary) -> void:
	var m: Node = f["m"]
	if is_instance_valid(m):
		if m.is_inside_tree():
			m.get_parent().remove_child(m)
		m.free()
	_to_free.erase(m)
