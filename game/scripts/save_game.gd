# Implements GDD 7 ("Until a save system exists, every launch is a new farm"), 0.4 item 10 (game/specs/0.4-full-automation.md): save and load.
# Writes user://save.json (`save_path`; tests point it at a scratch file): a version, the device-clock time stamp and what each part of the
# farm gives through its own `save_state()` (Economy, Hive, Pile, Centrifuge, Truck, HintBubble). Saves every save_interval_seconds, after
# each purchase and sale, and when the app is paused or closed. main.gd calls load_game() at launch, before the welcome screen: a missing,
# unreadable or newer-version file leaves the new farm as it is (no crash). With config save_enabled false nothing is read or written.
class_name SaveGame
extends Node

const SAVE_VERSION: int = 1

## Where the file lives (tests set a scratch path before load_game / save).
const DEFAULT_PATH: String = "user://save.json"
var save_path: String = DEFAULT_PATH
## Why the last load_game() started a new farm ("" after a good load): "disabled", "missing", "unreadable", "newer".
var last_result: String = ""

var _hive: Hive
var _pile: Pile
var _centrifuge: Centrifuge
var _truck: Truck
var _hint: Node
var _timer: float = 0.0
var _queued: bool = false
var _loading: bool = false

## The fields each part must give, by type (a file with a wrong type anywhere is unreadable, and nothing of it is applied).
const SCHEMA: Dictionary = {
	"economy": {"money": "num", "levels": "dict", "phase": "num", "habitat": "num", "thriving": "bool"},
	"hive": {"frames": "arr", "overflow": "num", "pending": "num"},
	"pile": {"cells": "num"},
	"centrifuge": {"cells": "num", "leftover": "num", "batch": "bool", "bottled": "num"},
	"truck": {"loaded": "num", "crate": "num", "held": "num"},
	"hint": {"done": "bool"},
}
const OPTIONAL: Array[String] = ["hint"]


func setup(hive: Hive, centrifuge: Centrifuge, truck: Truck, pile: Pile, hint: Node = null) -> void:
	_hive = hive
	_centrifuge = centrifuge
	_truck = truck
	_pile = pile
	_hint = hint
	Economy.money_changed.connect(_on_money_changed)   # a purchase or a sale's payment
	if _truck != null:
		_truck.sold.connect(request_save)


## A scripted run (`--script` or `-s`: godot_run.py passes `-s`, :162; the test and shot runs) never touches the player's real user://save.json: a farm left by an earlier run
## would load into the next one. A test that points `save_path` at a scratch file still saves and loads.
static var _scripted_run: bool = OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")


func enabled() -> bool:
	if _scripted_run and save_path == DEFAULT_PATH:
		return false
	return Economy.config.save_enabled


## Saves soon (end of this frame), once however many events ask.
func request_save(_arg: Variant = null) -> void:
	if _queued or _loading or not enabled():
		return
	_queued = true
	save.call_deferred()


func _on_money_changed(_money: int) -> void:
	request_save()


func _process(delta: float) -> void:
	if not enabled():
		return
	_timer += delta
	if _timer >= maxf(Economy.config.save_interval_seconds, 0.1):
		save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


## The whole file as a Dictionary (also what the tests read back).
func snapshot() -> Dictionary:
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"saved_at": int(Time.get_unix_time_from_system()),
		"economy": Economy.save_state(),
	}
	if _hive != null:
		data["hive"] = _hive.save_state()
	if _pile != null:
		data["pile"] = _pile.save_state()
	if _centrifuge != null:
		data["centrifuge"] = _centrifuge.save_state()
	if _truck != null:
		data["truck"] = _truck.save_state()
	if _hint != null and _hint.has_method("save_state"):
		data["hint"] = _hint.call("save_state")
	return data


## Writes the file. Returns true if it was written.
func save() -> bool:
	_queued = false
	_timer = 0.0
	if _loading or not enabled():
		return false
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("save_game.gd: cannot write %s (error %d)." % [save_path, FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(snapshot()))
	file.close()
	return true


## Reads the file and gives each part its state. Returns true if a farm was loaded; false leaves the new farm untouched.
func load_game() -> bool:
	last_result = "disabled"
	if not enabled():
		return false
	last_result = "missing"
	if not FileAccess.file_exists(save_path):
		return false
	last_result = "unreadable"
	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return false
	var text: String = file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return false
	var data: Dictionary = json.data
	if not _is_num(data.get("version")) or int(data["version"]) < 1:
		return false
	if int(data["version"]) > SAVE_VERSION:
		last_result = "newer"
		return false
	if not _valid(data):
		return false
	_loading = true
	Economy.load_state(data["economy"])
	if _hive != null:
		_hive.load_state(data["hive"])
	if _pile != null:
		_pile.load_state(data["pile"])
	if _centrifuge != null:
		_centrifuge.load_state(data["centrifuge"])
	if _truck != null:
		_truck.load_state(data["truck"])   # after Economy: the money held for a trip is credited on top of the saved money
	if _hint != null and _hint.has_method("load_state") and data.get("hint") is Dictionary:
		_hint.call("load_state", data["hint"])
	_apply_offline(data)
	_loading = false
	_timer = 0.0
	last_result = ""
	return true


## 0.4 item 11 (GDD 6, 2): time away = now - saved stamp, capped at offline_cap_seconds, 0 if the clock went back. Not all of motor,
## auto-scraper and Auto-Sell owned: the hive advances at fill_multiplier() (frames, then overflow), no money. All owned: the farm sells,
## money += floor(away x fill_multiplier / base_seconds_per_jar x jar value x offline_efficiency), the hive stays as saved.
## The result is kept in `offline_result` for item 12: {seconds, jars, money, capped}.
var offline_result: Dictionary = {"seconds": 0.0, "jars": 0, "money": 0, "capped": false}
## Test hook: a fixed "now" (unix seconds); -1 reads the device clock.
var now_override: float = -1.0


func _apply_offline(data: Dictionary) -> void:
	offline_result = {"seconds": 0.0, "jars": 0, "money": 0, "capped": false}
	if not _is_num(data.get("saved_at")) or _hive == null:
		return
	var cfg: GameConfig = Economy.config
	var now: float = Time.get_unix_time_from_system() if now_override < 0.0 else now_override
	var raw: float = now - float(data["saved_at"])
	if raw <= 0.0:
		return
	var cap: float = maxf(cfg.offline_cap_seconds, 0.0)
	var away: float = minf(raw, cap)
	var mult: float = Economy.fill_multiplier()
	var automated: bool = Economy.owns_motor() and Economy.owns_auto_scraper() and Economy.level("auto_sell") >= 1   # bought or Dev toggle
	var jars: float = away * mult / cfg.base_seconds_per_jar
	offline_result["seconds"] = away
	offline_result["capped"] = raw > cap
	if automated:
		var money: int = floori(jars * float(Economy.jar_value()) * cfg.offline_efficiency)
		offline_result["jars"] = floori(jars)
		offline_result["money"] = money
		if money > 0:
			Economy.earn(money)
	else:
		var before: float = _hive.storage + _hive.overflow
		_hive.advance(away, mult)
		offline_result["jars"] = floori(maxf(_hive.storage + _hive.overflow - before, 0.0) + 0.0001)


## Dev "Away 1 h": runs the offline step as if the saved stamp were `seconds` ago; the result lands in `offline_result`.
func apply_away(seconds: float) -> void:
	var now: float = Time.get_unix_time_from_system() if now_override < 0.0 else now_override
	var data: Dictionary = {}
	data["saved_at"] = now - seconds
	_apply_offline(data)


func _valid(data: Dictionary) -> bool:
	for section: String in SCHEMA:
		if not data.has(section):
			if OPTIONAL.has(section):
				continue
			return false
		if not data[section] is Dictionary:
			return false
		var part: Dictionary = data[section]
		var fields: Dictionary = SCHEMA[section]
		for key: String in fields:
			var value: Variant = part.get(key)
			var ok: bool = false
			match fields[key]:
				"num": ok = _is_num(value)
				"bool": ok = value is bool
				"arr": ok = value is Array
				"dict": ok = value is Dictionary
			if not ok:
				return false
	return true


static func _is_num(value: Variant) -> bool:
	return typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT
