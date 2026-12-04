# Implements 0.3.1 item 7 (game/specs/0.3.1-playtest-fixes.md): the Settings icon, its sheet and the language switch.
# Attach to FarmUI (farm_ui.gd adds it if the scene has none); nodes are found by name: SettingsButton (farm view corner),
# SettingsPanel (a ModalPanel) with SettingsTitle, SettingsLanguageLabel, LangEnglishButton, LangFrenchButton, SettingsCloseButton.
# Texts come from game/translations/journal.csv (content/ui-labels.md). The language names are never translated.
class_name SettingsUI
extends Node

const LOCALES: Dictionary = {"LangEnglishButton": "en", "LangFrenchButton": "fr"}
const LANG_KEYS: Dictionary = {"LangEnglishButton": "settings_lang_en", "LangFrenchButton": "settings_lang_fr"}

static var _device_locale_set: bool = false   # once per launch: the farm reset reloads the scene and must not undo the player's pick

var _panel: ModalPanel
var _open_button: Button
var _title: Label
var _row_label: Label
var _close_button: Button
var _lang_buttons: Dictionary = {}   # node name -> Button

# 0.3.4 item 7: Sound / Music switches. Nodes SoundSwitch + SoundRowLabel, MusicSwitch + MusicRowLabel are used if the
# scene has them (Bob); otherwise the rows are built here above the close button (placeholder look, confirmed at play-test).
var settings_path: String = "user://settings.json"   # tests point this at a scratch file
const SWITCHES: Dictionary = {
	"sound": {"bus": "SFX", "key": "settings_sound", "switch": "SoundSwitch", "label": "SoundRowLabel"},
	"music": {"bus": "Music", "key": "settings_music", "switch": "MusicSwitch", "label": "MusicRowLabel"},
	# 0.3.5 item 2: Reduce motion (no bus; sets Juice.reduce_motion). Off by default.
	"motion": {"bus": "", "key": "settings_reduce_motion", "switch": "MotionSwitch", "label": "MotionRowLabel"},
}
const SWITCH_MIN_SIZE: Vector2 = Vector2(120, 120)   # STYLE_GUIDE touch minimum
const SWITCH_FONT_SIZE: int = 28                     # STYLE_GUIDE font minimum
static var _audio_on: Dictionary = {"sound": true, "music": true, "motion": false}
static var _audio_loaded: bool = false
var _switch_buttons: Dictionary = {}   # id -> CheckButton
var _switch_labels: Dictionary = {}    # id -> Label


func _ready() -> void:
	add_to_group("settings_ui")
	apply_device_locale()
	_panel = get_parent().find_child("SettingsPanel", true, false) as ModalPanel
	if _panel == null:
		_panel = get_tree().root.find_child("SettingsPanel", true, false) as ModalPanel   # item 23: under PopupLayer
	_open_button = get_parent().find_child("SettingsButton", true, false) as Button
	if _open_button != null:
		_open_button.focus_mode = Control.FOCUS_NONE
		_open_button.pressed.connect(open)
	if _panel != null:
		_panel.with_dim = true   # a tap on the dim closes the sheet
		_title = _panel.find_child("SettingsTitle", true, false) as Label
		_row_label = _panel.find_child("LangRowLabel", true, false) as Label
		if _row_label == null:
			_row_label = _panel.find_child("SettingsLanguageLabel", true, false) as Label
		_close_button = _panel.find_child("SettingsCloseButton", true, false) as Button
		for button_name: String in LOCALES:
			var b: Button = _panel.find_child(button_name, true, false) as Button
			if b != null:
				_lang_buttons[button_name] = b
				b.toggle_mode = true
				b.focus_mode = Control.FOCUS_NONE
				b.pressed.connect(set_language.bind(String(LOCALES[button_name])))
			_setup_switches()
		_panel.refresh_requested.connect(_refresh_text)
	_load_audio_settings()
	_apply_all_mutes()
	_apply_mute.call_deferred("motion")   # Juice may be added after this node
	_refresh_text()


## The device's language: French when it begins with "fr", else English. Applied once per launch (no save system yet).
static func apply_device_locale() -> void:
	if _device_locale_set:
		return
	_device_locale_set = true
	TranslationServer.set_locale("fr" if OS.get_locale().begins_with("fr") else "en")


func open() -> void:
	if _panel != null:
		_panel.open()


func close() -> void:
	if _panel != null:
		_panel.close()


func is_open() -> bool:
	return _panel != null and _panel.is_open()


## The toggle: every visible label updates at once (NOTIFICATION_TRANSLATION_CHANGED), the open sheet's included.
func set_language(code: String) -> void:
	TranslationServer.set_locale(code)
	_refresh_text()


func is_audio_on(id: String) -> bool:
	return bool(_audio_on.get(id, true))


## Switch one channel ("sound" or "music"): mutes or unmutes its bus at once and saves the choice.
func set_audio_on(id: String, on: bool) -> void:
	if not SWITCHES.has(id):
		return
	_audio_on[id] = on
	_apply_mute(id)
	_save_audio_settings()
	if _switch_buttons.has(id):
		(_switch_buttons[id] as CheckButton).set_pressed_no_signal(on)


func _setup_switches() -> void:
	var column: Node = _close_button.get_parent() if _close_button != null else null
	for id: String in SWITCHES:
		var info: Dictionary = SWITCHES[id]
		var sw: CheckButton = _panel.find_child(String(info["switch"]), true, false) as CheckButton
		var label: Label = _panel.find_child(String(info["label"]), true, false) as Label
		if sw == null and column != null:
			label = Label.new()
			label.name = String(info["label"])
			label.add_theme_font_size_override("font_size", SWITCH_FONT_SIZE)
			sw = CheckButton.new()
			sw.name = String(info["switch"])
			column.add_child(label)
			column.add_child(sw)
			column.move_child(label, _close_button.get_index())
			column.move_child(sw, _close_button.get_index())
		if sw == null:
			continue
		sw.custom_minimum_size = Vector2(maxf(sw.custom_minimum_size.x, SWITCH_MIN_SIZE.x), maxf(sw.custom_minimum_size.y, SWITCH_MIN_SIZE.y))
		sw.focus_mode = Control.FOCUS_NONE
		sw.set_pressed_no_signal(is_audio_on(id))
		if not _switch_buttons.has(id):
			sw.toggled.connect(_on_switch_toggled.bind(id))
		_switch_buttons[id] = sw
		if label != null:
			_switch_labels[id] = label


## Reduce motion on/off (saved; off by default).
func is_reduce_motion() -> bool:
	return is_audio_on("motion")


func set_reduce_motion(on: bool) -> void:
	set_audio_on("motion", on)


func _on_switch_toggled(on: bool, id: String) -> void:
	set_audio_on(id, on)


func _apply_mute(id: String) -> void:
	if id == "motion":
		if Juice.instance != null:
			Juice.instance.reduce_motion = is_audio_on("motion")
		return
	var bus: int = AudioServer.get_bus_index(String(SWITCHES[id]["bus"]))
	if bus >= 0:
		AudioServer.set_bus_mute(bus, not is_audio_on(id))


func _apply_all_mutes() -> void:
	for id: String in SWITCHES:
		_apply_mute(id)


## Re-read the saved choices from settings_path, then apply mutes and the switch positions.
func reload_audio_settings() -> void:
	_audio_loaded = false
	_audio_on = {"sound": true, "music": true, "motion": false}
	_load_audio_settings()
	_apply_all_mutes()
	for id: String in _switch_buttons:
		(_switch_buttons[id] as CheckButton).set_pressed_no_signal(is_audio_on(id))


func _load_audio_settings() -> void:
	if _audio_loaded:
		return
	_audio_loaded = true
	if not FileAccess.file_exists(settings_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(settings_path))
	if parsed is Dictionary:
		for id: String in SWITCHES:
			if (parsed as Dictionary).has(id):
				_audio_on[id] = bool((parsed as Dictionary)[id])


func _save_audio_settings() -> void:
	var f: FileAccess = FileAccess.open(settings_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(_audio_on))
	f.close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_text()


func _refresh_text() -> void:
	if _open_button != null:
		_open_button.tooltip_text = tr("settings_title")
		if "accessibility_name" in _open_button:
			_open_button.set("accessibility_name", tr("settings_title"))
	if _title != null:
		_title.text = tr("settings_title")
	if _row_label != null:
		_row_label.text = tr("settings_language")
	if _close_button != null:
		_close_button.text = tr("settings_close")
	for id: String in _switch_labels:
		(_switch_labels[id] as Label).text = tr(String(SWITCHES[id]["key"]))
	for id: String in _switch_buttons:
		var sw: CheckButton = _switch_buttons[id]
		sw.text = tr(String(SWITCHES[id]["key"])) if not _switch_labels.has(id) else ""
	var current: String = TranslationServer.get_locale().substr(0, 2)
	for button_name: String in _lang_buttons:
		var b: Button = _lang_buttons[button_name]
		b.text = tr(String(LANG_KEYS[button_name]))
		b.set_pressed_no_signal(String(LOCALES[button_name]) == current)
