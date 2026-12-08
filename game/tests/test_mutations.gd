extends "res://tests/test_flight_icons.gd"

# Quinn: 0.3.6 item 3 (a stale Settings mutation fixed), written from game/specs/0.3.6-after-final-polish.md before the code.
# A check over tests/mutations.json: nothing runs on its own, so no leave/come-back sequence; it is read twice.
# "Caught by" needs mutate.py (Rex runs it); here we check the fixed entry's shape and that every `find` is applicable (mutate.py needs exactly one).


func _mu_entries() -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/mutations.json"))
	return parsed if parsed is Array else []


## The game-folder file text as mutate.py reads it (text mode: CRLF becomes LF); "" when the file can't be read.
func _mu_text(rel: String) -> String:
	var path: String = ProjectSettings.globalize_path("res://").path_join(rel).simplify_path()
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path).replace("\r\n", "\n")


## The names of every entry whose `find` does not occur exactly once in its `file`, with the count.
func _mu_stale() -> Array:
	var bad: Array = []
	for m in _mu_entries():
		var text: String = _mu_text(String(m.get("file", "")))
		var find: String = String(m.get("find", ""))
		var n: int = 0 if find == "" or text == "" else text.count(find)
		if n != 1:
			bad.append("%s (%d in %s)" % [String(m.get("name", "?")), n, String(m.get("file", "?"))])
	return bad


## Item 3: the "choice is never saved" entry matches the save line settings_ui.gd has now, still writes an empty object and is expected to be caught by
## the reload test (which exists); and the stale entries (a `find` not occurring exactly once in its file) are printed as a list, not failed. Twice.
# goal T3.1
func t_mutations_choice_never_saved_entry_applies_and_no_find_is_stale_twice() -> void:
	var first: Array = []
	for run in [1, 2]:
		var entries: Array = _mu_entries()
		ck(entries.size() > 0, "run %d step read: tests/mutations.json parses to a non-empty list" % run)
		var hit: Dictionary = {}
		for m in entries:
			if String(m.get("name", "")) == "0.3.4 item 7: the choice is never saved to the file":
				hit = m
		ck(not hit.is_empty(), "run %d step entry: the '0.3.4 item 7: the choice is never saved to the file' mutation is still listed (not removed)" % run)
		var src: String = _mu_text("scripts/settings_ui.gd")
		ck(src != "", "run %d step file: scripts/settings_ui.gd is readable" % run)
		var find: String = String(hit.get("find", ""))
		eq(src.count(find), 1, "run %d step find: the entry's find occurs exactly once in settings_ui.gd now" % run)
		ck(find.contains("store_string"), "run %d step find: it targets the line that writes the file (store_string)" % run)
		var rep: String = String(hit.get("replace", ""))
		ck(rep.contains("store_string") and rep.contains("{}"), "run %d step replace: it still writes an empty object (got %s)" % [run, rep])
		var expect: Array = hit.get("expect", [])
		ck(expect.has("t_settings_audio_choice_survives_reload_of_settings_json_twice"), "run %d step expect: caught by the reload test" % run)
		ck(has_method("t_settings_audio_choice_survives_reload_of_settings_json_twice"), "run %d step expect: that test still exists" % run)
		var stale: Array = _mu_stale()
		# designer 12/8 "report now, fix later": the other stale entries are listed, they do not fail the suite (the fixed entry is asserted above)
		print("STALE MUTATIONS run %d: %d entries whose find does not occur exactly once in its file" % [run, stale.size()])
		for s in stale:
			print("  stale: ", s)
		if run == 1:
			first = stale
		else:
			eq(stale, first, "twice: the second pass finds the same stale list as the first")
	_fin()
