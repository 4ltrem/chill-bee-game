# Implements the Prototype 0 spec "Dev mode" (game/specs/prototype-0.md): a developer panel for tuning while playing.
# Open with the backquote key (desktop) or a three-finger tap (phone). One row per exported value in GameConfig,
# generated from the resource's property list, so a new config value appears here without UI work.
# main.gd adds this node only when the project setting chill_bee/dev_mode is true. It builds its own controls in code.
class_name DevPanel
extends CanvasLayer

const OPEN_KEY: int = KEY_QUOTELEFT
const OPEN_TOUCHES: int = 3
## The seven game speeds (0.1.3 spec, item 1), fixed by the spec and not a tunable; never saved.
const SPEEDS: Array[float] = [0.25, 0.5, 1.0, 2.0, 5.0, 10.0, 20.0]
const SPEED_TAG_NODE: String = "DevSpeedTag"   # Bob's Label in main.tscn; shown while the speed is not x1

var config: GameConfig
var hive: Hive
var truck: Truck

var _panel: PanelContainer
var _rows: Dictionary = {}          # value name -> SpinBox or CheckBox
var _touches: Dictionary = {}       # screen-touch index -> true while down
var _defaults: GameConfig
var _building: bool = false
var _bounds: UiBoundsOverlay
var _speed_buttons: Array[Button] = []
var _speed_group := ButtonGroup.new()
var _speed_tag: Control
var recorder: InputRecorder          # the input recorder (0.1.3 spec); F8 or the Record button toggles it
var _recording_label: Label
var _button_layer: CanvasLayer


func _init() -> void:
	layer = 100
	visible = false


## Gives the panel the nodes its actions use. Called by main.gd right after add_child.
func setup(hive_node: Hive, truck_node: Truck) -> void:
	hive = hive_node
	truck = truck_node


func _ready() -> void:
	if not GameConfig.dev_mode_enabled():
		queue_free()
		return
	if config == null:
		config = GameConfig.live()
	_defaults = GameConfig.fresh_default()
	recorder = InputRecorder.new()
	recorder.name = "InputRecorder"
	recorder.config = config
	add_child(recorder)
	_build()
	_add_dev_button.call_deferred()
	recorder.recording_changed.connect(_on_recording_changed)
	if config.record_from_launch:
		recorder.start()


## 0.1.4 item 18: a touch/web way to open the panel (the backtick is unreliable in browsers). Lives in its own sibling
## CanvasLayer so the hidden panel layer does not hide it. Left edge, mid-height: rect (8, 600, 80x80) at 720x1280.
func _add_dev_button() -> void:
	var host: Node = get_parent()
	if host == null or not is_inside_tree():
		return
	_button_layer = CanvasLayer.new()
	_button_layer.name = "DevButtonLayer"
	_button_layer.layer = 50
	_button_layer.add_to_group("dev_button_layer")   # shop_ui hides it while the shop sheet is open
	var b := Button.new()
	b.name = "DevButton"
	b.text = "Dev"
	b.position = Vector2(8.0, 600.0)
	b.size = Vector2(80.0, 80.0)
	b.custom_minimum_size = Vector2(80.0, 80.0)
	b.focus_mode = Control.FOCUS_NONE
	# STYLE_GUIDE tokens: shop panel fill, cream text, ink outline (V10, V12); no dimming so the contrast holds
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.30, 0.22, 0.10)
	fill.set_corner_radius_all(12)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, fill)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, Color(1.0, 0.96, 0.86))
	b.add_theme_color_override("font_outline_color", Color(0.20, 0.12, 0.02))
	b.add_theme_constant_override("outline_size", 6)
	b.add_theme_font_size_override("font_size", 32)
	b.pressed.connect(toggle)
	_button_layer.add_child(b)
	host.add_child(_button_layer)


func _exit_tree() -> void:
	if _button_layer != null and is_instance_valid(_button_layer):
		_button_layer.queue_free()
	Engine.time_scale = 1.0
	if _speed_tag != null and is_instance_valid(_speed_tag):
		_speed_tag.visible = false


# --- the code path the tests use ---

## Sets one config value as an edit in the panel would, and updates its row.
func set_value(value_name: String, value: Variant) -> void:
	config.set(value_name, value)
	var row: Control = _rows.get(value_name) as Control
	if row == null:
		return
	_building = true
	if row is SpinBox:
		(row as SpinBox).value = float(value)
	elif row is CheckBox:
		(row as CheckBox).button_pressed = bool(value)
	_building = false


## Writes only the values that differ from the defaults to user://dev_config.json (name -> value); they load over the
## defaults at the next start, so later default changes still reach the player for every value left alone.
func save_values() -> void:
	var diff: Dictionary = {}
	for value_name in GameConfig.value_names(config):
		var v: Variant = config.get(value_name)
		if (v is bool or v is int or v is float) and v != _defaults.get(value_name):
			diff[value_name] = v
	var f := FileAccess.open(GameConfig.DEV_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(diff, "\t"))
		f.close()


## Deletes the saved file and puts every value back to its default.
func reset_to_defaults() -> void:
	if FileAccess.file_exists(GameConfig.DEV_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameConfig.DEV_PATH))
	GameConfig.apply_from(config, _defaults)
	_set_speed(1.0)
	for value_name in _rows:
		set_value(value_name, config.get(value_name))


## Every value that differs from its default, as "name = value" lines (also printed to the console).
func changed_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for value_name in GameConfig.value_names(config):
		if config.get(value_name) != _defaults.get(value_name):
			lines.append("%s = %s" % [value_name, str(config.get(value_name))])
	return lines


func print_values() -> void:
	var lines: PackedStringArray = changed_lines()
	print("--- Dev mode: changed values ---")
	for line in lines:
		print(line)
	if lines.is_empty():
		print("(none changed)")


# --- actions ---

func _fill_hive_now() -> void:
	if hive != null:
		hive.fill_now()


func _empty_truck() -> void:
	if truck != null:
		truck.reset_home()


func _economy_call(method: String, arg: Variant = null) -> void:
	var economy: Node = get_node_or_null("/root/Economy")   # by path so the script also compiles in --script test runs
	if economy == null:
		return
	if arg == null:
		economy.call(method)
	else:
		economy.call(method, arg)


## "Show UI bounds": outlines every visible Control, the icons' touch rects and anchor points (0.1 Harvest, Dev mode).
func set_ui_bounds(on: bool) -> void:
	if on and _bounds == null:
		_bounds = UiBoundsOverlay.new()
		var host: Node = get_parent() if get_parent() != null else self
		host.add_child(_bounds)
	if not on and _bounds != null:
		_bounds.queue_free()   # a hidden CanvasLayer's Control child still counts as visible in the tree
		_bounds = null
	var fork: UncapFork = get_tree().root.find_child("UncapFork", true, false) as UncapFork if is_inside_tree() else null
	if fork != null:
		fork.set_ui_bounds(on)   # 0.3.3 item 19: the fork's ReachRing shows while UI bounds are on


func ui_bounds_shown() -> bool:
	return _bounds != null and _bounds.visible


## Sets the game speed (Engine.time_scale), marks its button and updates the corner tag. Never saved.
func _set_speed(scale: float) -> void:
	Engine.time_scale = scale
	_refresh_speed_ui()


## One step along the speed row: -1 slower, +1 faster; stops at the ends.
func step_speed(direction: int) -> void:
	var index: int = _speed_index(Engine.time_scale)
	if index < 0:
		# Off the row (a test or another script set it): start from the nearest step at or below.
		index = 0
		for i in SPEEDS.size():
			if SPEEDS[i] <= Engine.time_scale:
				index = i
	_set_speed(SPEEDS[clampi(index + direction, 0, SPEEDS.size() - 1)])


func _speed_index(scale: float) -> int:
	for i in SPEEDS.size():
		if is_equal_approx(SPEEDS[i], scale):
			return i
	return -1


func _refresh_speed_ui() -> void:
	var index: int = _speed_index(Engine.time_scale)
	for i in _speed_buttons.size():
		_speed_buttons[i].set_pressed_no_signal(i == index)
	if _speed_tag == null or not is_instance_valid(_speed_tag):
		var host: Node = get_parent() if get_parent() != null else self
		_speed_tag = host.find_child(SPEED_TAG_NODE, true, false) as Control
	if _speed_tag != null:
		_speed_tag.visible = not is_equal_approx(Engine.time_scale, 1.0)
		if _speed_tag is Label:
			(_speed_tag as Label).text = _speed_text(Engine.time_scale)


static func _speed_text(scale: float) -> String:
	return "×" + String.num(scale)


# --- input ---

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == OPEN_KEY or event.physical_keycode == OPEN_KEY):
		var focus: Control = get_viewport().gui_get_focus_owner()
		if not (focus is LineEdit):
			toggle()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_BRACKETLEFT or event.keycode == KEY_BRACKETRIGHT):
		# Active only while Dev mode is on (checked per key: a panel left in the tree must not step the speed once it is off).
		if GameConfig.dev_mode_enabled() and not (get_viewport().gui_get_focus_owner() is LineEdit):
			step_speed(-1 if event.keycode == KEY_BRACKETLEFT else 1)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = true
			if _touches.size() == OPEN_TOUCHES:
				toggle()
		else:
			_touches.erase(event.index)


func toggle() -> void:
	visible = not visible


# --- building the panel ---

var _phase_label: Label
var _perf_label: Label   # 0.3.5 item 1: FPS and live particles, refreshed while the panel shows


func _process(_delta: float) -> void:
	if not visible or _perf_label == null:
		return
	var juice: Juice = Juice.instance
	_perf_label.text = "FPS: %d   Particles: %d" % [Engine.get_frames_per_second(), 0 if juice == null else juice.live_particles()]


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = 20.0
	_panel.offset_right = -20.0
	_panel.offset_top = 60.0
	_panel.offset_bottom = -60.0
	add_child(_panel)
	var column := VBoxContainer.new()
	_panel.add_child(column)
	var title := Label.new()
	title.text = "Dev mode  (` or three-finger tap closes)"
	column.add_child(title)
	_perf_label = Label.new()
	_perf_label.name = "PerfLabel"
	column.add_child(_perf_label)
	_phase_label = Label.new()
	_phase_label.name = "PhaseLabel"
	column.add_child(_phase_label)
	var economy: Node = get_node_or_null("/root/Economy")
	if economy != null:
		_phase_label.text = "Phase: %d" % int(economy.get("phase"))
		economy.connect("phase_changed", func(p: int) -> void: _phase_label.text = "Phase: %d" % p)
	column.add_child(_actions_row())
	column.add_child(_file_row())
	_recording_label = Label.new()
	_recording_label.name = "RecordingLabel"
	_recording_label.text = "Recording: off (F8)"
	column.add_child(_recording_label)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	_add_sounds_section(list)
	for value_name in GameConfig.value_names(config):
		list.add_child(_make_row(value_name))


## 0.3.4 item 8: a "Sounds" section. One row per moment id in config.sfx_presets: live volume_db and pitch (edited in place,
## applied at the next play; loops read them at once) and a ▶ button that plays it once through SfxPlayer.play_next
## (variant folders step through their files in name order). The flat sfx_* / music_db keys get ordinary rows below.
func _add_sounds_section(list: VBoxContainer) -> void:
	var header := Label.new()
	header.name = "SoundsHeader"
	header.text = "Sounds  (volume_db, pitch, Play plays once)"
	list.add_child(header)
	for id: String in config.sfx_presets.keys():
		list.add_child(_make_sound_row(id))


func _make_sound_row(id: String) -> Control:
	var row := HBoxContainer.new()
	row.name = "SoundRow_" + id
	var label := Label.new()
	label.text = id
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	row.add_child(label)
	var preset: Dictionary = config.sfx_presets[id]
	row.add_child(_sound_spin(id, "volume_db", float(preset.get("volume_db", 0.0)), -80.0, 24.0))
	row.add_child(_sound_spin(id, "pitch", float(preset.get("pitch", 1.0)), 0.1, 4.0))
	var play_button: Button = _button("Play", func() -> void: play_sound(id))
	play_button.name = "PlayButton"
	row.add_child(play_button)
	return row


func _sound_spin(id: String, key: String, start: float, low: float, high: float) -> SpinBox:
	var spin := SpinBox.new()
	spin.name = "Spin_" + key
	spin.min_value = low
	spin.max_value = high
	spin.step = 0.1 if key == "volume_db" else 0.01
	spin.value = start
	spin.value_changed.connect(func(v: float) -> void:
		if not _building:
			(config.sfx_presets[id] as Dictionary)[key] = v)
	return spin


## The ▶ button: plays the moment once through the game's own SfxPlayer (next variant in name order). Public for tests.
func play_sound(id: String) -> void:
	var sfx: SfxPlayer = SfxPlayer.instance
	if sfx != null:
		sfx.play_next(id)


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	return button


func _actions_row() -> Control:
	var flow := HFlowContainer.new()
	flow.add_child(_button("Fill hive", _fill_hive_now))
	flow.add_child(_button("+$100", func() -> void: _economy_call("earn", 100)))
	flow.add_child(_button("Truck home", _empty_truck))
	flow.add_child(_button("Reset progress", func() -> void: _economy_call("reset")))
	flow.add_child(_button("Replay hint", _replay_hint))   # 0.3.1 item 4
	flow.add_child(_button("Show welcome", _show_welcome))   # 0.3.1 item 5: 0.3's six buttons
	flow.add_child(_button("Show victory", _show_victory))
	flow.add_child(_button("+1 patch (free)", _plant_one_patch))
	flow.add_child(_button("+1 Deep Frame (free)", func() -> void: _raise_one("deep_frame")))   # 0.4 Dev buttons
	flow.add_child(_button("+1 Artisanal (free)", func() -> void: _raise_one("artisanal")))
	flow.add_child(_button("+1 Overflow (free)", func() -> void: _raise_one("overflow_storage")))
	flow.add_child(_button("Save now", _save_now))
	flow.add_child(_button("Delete save", _delete_save))
	flow.add_child(_button("Away 1 h", _away_one_hour))
	flow.add_child(_button("Health to thriving − 1 patch", _health_almost_thriving))
	flow.add_child(_button("Reset habitat", reset_habitat))
	flow.add_child(_button("Unlock Journal", _unlock_journal))
	var slot_button: Button = _button("", func() -> void: pass)   # 0.3.2 item 6: switches bottom_slot 0 <-> 1 and shows the value
	slot_button.name = "BottomSlotButton"
	slot_button.text = "Bottom slot: %d" % config.bottom_slot
	slot_button.pressed.connect(func() -> void:
		config.bottom_slot = 0 if config.bottom_slot == 1 else 1
		slot_button.text = "Bottom slot: %d" % config.bottom_slot)
	flow.add_child(slot_button)
	var bounds_button := Button.new()
	bounds_button.text = "Show UI bounds"
	bounds_button.pressed.connect(func() -> void: set_ui_bounds(not ui_bounds_shown()))
	flow.add_child(bounds_button)
	# 0.2 item 8: EN/FR toggle (the game's locale otherwise follows the OS, `en` fallback)
	var locale_button := Button.new()
	locale_button.name = "LocaleButton"
	locale_button.text = "Language: " + TranslationServer.get_locale().substr(0, 2).to_upper()
	locale_button.pressed.connect(func() -> void:
		var next: String = "fr" if TranslationServer.get_locale().begins_with("en") else "en"
		TranslationServer.set_locale(next)
		locale_button.text = "Language: " + next.to_upper())
	flow.add_child(locale_button)
	for speed in SPEEDS:
		var button: Button = _button(_speed_text(speed), func() -> void: _set_speed(speed))
		button.toggle_mode = true
		button.button_group = _speed_group
		_speed_buttons.append(button)
		flow.add_child(button)
	_refresh_speed_ui()
	return flow


## 0.3.1 item 4: turns show_hint on and restarts the hint at the step that fits.
func _replay_hint() -> void:
	config.show_hint = true
	var bubble: HintBubble = get_tree().root.find_child("HintBubble", true, false) as HintBubble
	if bubble != null:
		bubble.replay()


## 0.3.1 item 5: the six 0.3 buttons. Each calls the game's own code path; public so a test can call them.
func _show_welcome() -> void:
	var main: Node = get_parent()
	if main != null and main.has_method("show_welcome"):
		main.call("show_welcome")


func _show_victory() -> void:
	var overlay: VictoryOverlay = get_tree().root.find_child("VictoryOverlay", true, false) as VictoryOverlay
	if overlay != null:
		overlay.show_now()


## The same path as a shop buy and the skip icon: Economy.set_level, then PatchSlots grows the patch in and adds the Health.
func _plant_one_patch() -> void:
	Economy.set_level("plant_patch", Economy.level("plant_patch") + 1)


## 0.4 Dev: one free level of an upgrade, capped at its max.
func _raise_one(id: String) -> void:
	if Economy.level(id) < Economy.max_level(id):
		Economy.set_level(id, Economy.level(id) + 1)


func _save_node() -> SaveGame:
	return get_tree().root.find_child("SaveGame", true, false) as SaveGame


func _save_now() -> void:
	var node: SaveGame = _save_node()
	if node != null:
		node.save()


## Removes the save file; the next launch is a new farm.
func _delete_save() -> void:
	var node: SaveGame = _save_node()
	if node != null and FileAccess.file_exists(node.save_path):
		DirAccess.remove_absolute(node.save_path)


## Item 11's offline step with 3600 s, then item 12's Welcome back sheet.
func _away_one_hour() -> void:
	var node: SaveGame = _save_node()
	if node == null:
		return
	node.apply_away(3600.0)
	var sheet: WelcomeBackSheet = get_tree().root.find_child("WelcomeBackSheet", true, false) as WelcomeBackSheet
	if sheet != null:
		sheet.show_away(node.offline_result)


## Plants patches (free) until one more would reach thriving: Health = thriving − habitat_health_per_patch at most.
func _health_almost_thriving() -> void:
	var target: int = Economy.config.habitat_thriving - Economy.config.habitat_health_per_patch
	while Economy.habitat_health < target and Economy.level("plant_patch") < Economy.max_level("plant_patch"):
		Economy.set_level("plant_patch", Economy.level("plant_patch") + 1)
	if Economy.habitat_health < target:
		Economy.add_habitat(target - Economy.habitat_health)


## Health to start, patches hidden, victory and visitor flags cleared, Journal hidden again, and the toast queue emptied.
func reset_habitat() -> void:
	Economy.reset_habitat()
	for node: Node in get_tree().get_nodes_in_group("farm_ui"):
		if node.has_method("clear_toasts"):
			node.call("clear_toasts")


func _unlock_journal() -> void:
	for node: Node in get_tree().get_nodes_in_group("journal_ui"):
		if node.has_method("unlock"):
			node.call("unlock")


func _file_row() -> Control:
	var flow := HFlowContainer.new()
	flow.add_child(_button("Save", save_values))
	flow.add_child(_button("Reset to defaults", reset_to_defaults))
	flow.add_child(_button("Print values", print_values))
	flow.add_child(_button("Record (F8)", func() -> void: recorder.toggle()))
	return flow


func _on_recording_changed(name_now: String) -> void:
	if _recording_label != null:
		_recording_label.text = "Recording: " + name_now if name_now != "" else "Recording: off (F8)"


# Friendly labels for rows the designer must find (spec 0.3.3 item 28); the row node keeps the key name.
const ROW_LABELS: Dictionary = {
	"zoom_seconds": "Hive zoom (s)",
	"camera_pan_seconds": "Centrifuge zoom (s)",
}

func _make_row(value_name: String) -> Control:
	var row := HBoxContainer.new()
	row.name = "Row_" + value_name
	var label := Label.new()
	label.text = ROW_LABELS.get(value_name, value_name)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	row.add_child(label)
	var current: Variant = config.get(value_name)
	if typeof(current) == TYPE_BOOL:
		var check := CheckBox.new()
		check.button_pressed = bool(current)
		check.toggled.connect(func(on: bool) -> void:
			if not _building:
				config.set(value_name, on))
		row.add_child(check)
		_rows[value_name] = check
	else:
		var spin := SpinBox.new()
		var is_int: bool = typeof(current) == TYPE_INT
		spin.allow_greater = true
		spin.min_value = -100000.0 if value_name.ends_with("_anchor_offset") else 0.0
		spin.max_value = 100000.0
		# The step stays fine so no value is rounded; the arrows use a coarser step.
		spin.step = 1.0 if is_int else 0.01
		if not is_int:
			spin.custom_arrow_step = _float_step(float(current))
		spin.value = float(current)
		spin.value_changed.connect(func(v: float) -> void:
			if _building:
				return
			if is_int:
				config.set(value_name, int(roundf(v)))
			else:
				config.set(value_name, v))
		row.add_child(spin)
		_rows[value_name] = spin
	var default_label := Label.new()
	default_label.text = "(" + str(_defaults.get(value_name)) + ")"
	row.add_child(default_label)
	return row


func _float_step(value: float) -> float:
	var magnitude: float = absf(value)
	if magnitude < 1.0:
		return 0.01
	if magnitude < 10.0:
		return 0.1
	return 0.5
