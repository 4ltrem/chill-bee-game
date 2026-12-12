extends "res://tests/test_flight_icon.gd"

# Quinn, 0.3.6 item 3: every mutation in tests/mutations.json can still apply. mutate.py needs its `find` to occur exactly once in its file
# (paths are relative to the game folder = res://), so a stale line fails here, not silently as BROKEN in a mutation run.

const MUTATIONS: String = "res://tests/mutations.json"
const SETTINGS_SAVE_NAME: String = "0.3.4 item 7: the choice is never saved to the file"
const SETTINGS_SAVE_FILE: String = "scripts/settings_ui.gd"
const QUICK_BUY_FILE: String = "scripts/quick_buy_ui.gd"
const SETTINGS_SAVE_TEST: String = "t_settings_audio_choice_survives_reload_of_settings_json_twice"


func _mutation_list() -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MUTATIONS))
	if parsed is Dictionary:
		return (parsed as Dictionary).get("mutations", (parsed as Dictionary).values())
	return parsed if parsed is Array else []


func _read_lf(rel: String) -> String:
	return FileAccess.get_file_as_string("res://" + rel).replace("\r\n", "\n")


# goal T3.1
func t_settings_choice_never_saved_mutation_matches_the_current_save_line_and_is_expected_caught() -> void:
	var found: Dictionary = {}
	for m in _mutation_list():
		if str(m.get("name", "")) == SETTINGS_SAVE_NAME:
			found = m
	ck(not found.is_empty(), "the mutation '%s' is in mutations.json" % SETTINGS_SAVE_NAME)
	if not found.is_empty():
		eq(str(found["file"]), SETTINGS_SAVE_FILE, "it mutates the Settings script")
		var src: String = _read_lf(SETTINGS_SAVE_FILE)
		eq(src.count(str(found["find"])), 1, "its find occurs exactly once in the current settings_ui.gd (the save line)")
		ck(str(found["find"]).begins_with("f.store_string("), "its find is the file-write line")
		ck(str(found["replace"]).replace(" ", "") == "f.store_string(\"{}\")", "its replace still writes an empty object: %s" % found["replace"])
		ck((found["expect"] as Array).has(SETTINGS_SAVE_TEST), "it expects %s to catch it" % SETTINGS_SAVE_TEST)
		ck(has_method(SETTINGS_SAVE_TEST), "that catching test exists")
	_fin()


# goal T3.1
func t_every_mutation_find_occurs_exactly_once_in_its_file() -> void:
	var muts: Array = []
	for m in _mutation_list():   # designer 12/12, option B: only the Settings save mutation and every quick_buy_ui.gd one are checked; other stale finds are listed in the report
		if str(m.get("file", "")) == QUICK_BUY_FILE or str(m.get("name", "")) == SETTINGS_SAVE_NAME:
			muts.append(m)
	ck(muts.size() > 1, "the Settings save mutation and the quick_buy_ui.gd mutations are listed (%d)" % muts.size())
	var bad: PackedStringArray = []
	for m in muts:
		var rel: String = str(m.get("file", ""))
		var name: String = str(m.get("name", "?"))
		if not FileAccess.file_exists("res://" + rel):
			bad.append("%s: file %s is missing" % [name, rel])
			continue
		var n: int = _read_lf(rel).count(str(m.get("find", "")).replace("\r\n", "\n"))
		if n != 1:
			bad.append("%s: find occurs %d times in %s" % [name, n, rel])
	ck(bad.is_empty(), "%d of %d mutations have a stale find: %s" % [bad.size(), muts.size(), " || ".join(bad)])
	_fin()
