# Implements 0.2 item 8 (game/specs/0.2-first-automation.md): the Bee Journal panel, EN/FR through tr().
# Attach to FarmUI (or any ancestor of JournalButton/JournalPanel); nodes are found by name (0.2-node-handoff.md).
# Text keys come from game/translations/journal.csv (exported by _tools/journal_csv.py).
class_name JournalUI
extends Node

const ENTRY_ID: String = "BUMBLE_BEES"
const HudGlyph = preload("res://scripts/hud_glyph.gd")   # 0.3.5 play-test: the drawn bee glyph

var _panel: Control
var _title: Label
var _body: Label
var _close_button: Button
var _open_button: Button
var farm_view: bool = true
var _forced: bool = false   # Dev "Unlock Journal"


func _ready() -> void:
	add_to_group("journal_ui")
	_panel = get_parent().find_child("JournalPanel", true, false) as Control
	if _panel == null:
		_panel = get_tree().root.find_child("JournalPanel", true, false) as Control   # item 23: under PopupLayer
	var panel_root: Node = _panel if _panel != null else get_parent()
	_title = panel_root.find_child("JournalTitle", true, false) as Label
	_body = panel_root.find_child("JournalBody", true, false) as Label
	var open_button: Button = get_parent().find_child("JournalButton", true, false) as Button
	if open_button == null:
		open_button = get_tree().root.find_child("JournalButton", true, false) as Button   # item 23: the Shop sheet (its home) may sit under PopupLayer
	var close_button: Button = panel_root.find_child("JournalCloseButton", true, false) as Button
	if _panel != null:
		_panel.visible = false
		if _panel is ModalPanel:
			(_panel as ModalPanel).refresh_requested.connect(_refresh_text)   # 0.3.1 item 7: ModalPanel opens, closes and wires JournalCloseButton
		else:
			_panel.add_to_group(ModalPanel.GROUP)   # scene not moved onto ModalPanel yet: still counted by main.any_panel_open()
	if open_button != null:
		open_button.pressed.connect(open)
		# 0.3 item 4: hidden until Habitat Health is thriving; habitat_changed also covers Reset.
		_open_button = open_button
		_open_button.text = ""   # 0.3.5 play-test: a gold circle with a drawn bee, no word (UI_DESIGN rule 6)
		HudGlyph.style_circle(_open_button)
		HudGlyph.add_glyph(_open_button, "bee")
		_open_button.offset_top = -272.0   # 120 x 120 above the Shop button (-136 .. -16), 16 px apart
		_open_button.offset_bottom = -152.0
		Economy.habitat_changed.connect(func(h: int) -> void:
			if h <= Economy.config.habitat_health_start:   # a reset ends a Dev unlock
				_forced = false
			_refresh_button())
		_refresh_button()
	_close_button = close_button
	if close_button != null and not _panel is ModalPanel:
		close_button.pressed.connect(close)
	_refresh_text()   # C20: the hidden panel's texts read the current language too


## 0.3.1 item 5 (Dev "Unlock Journal"): shows the Journal icon without thriving, until Health next drops under thriving (a reset).
func unlock() -> void:
	_forced = true
	_refresh_button()


func _refresh_button() -> void:
	if _open_button == null:
		return
	var thriving: bool = Economy.habitat_health >= Economy.config.habitat_thriving
	var unlocked: bool = thriving or _forced
	_open_button.visible = unlocked and farm_view
	if not unlocked:
		close()


## main.gd: false at the second stop (FarmUI stays visible there, the icon must not).
func set_farm_view(on: bool) -> void:
	farm_view = on
	_refresh_button()


func open() -> void:
	_refresh_text()
	if _panel is ModalPanel:
		(_panel as ModalPanel).open()
	elif _panel != null:
		_panel.z_index = 60   # fallback until the scene's JournalPanel carries modal_panel.gd
		_panel.top_level = true
		_panel.visible = true


func close() -> void:
	if _panel is ModalPanel:
		(_panel as ModalPanel).close()
	elif _panel != null:
		_panel.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_text()   # C20: hidden or shown, the panel's labels follow the language


func _refresh_text() -> void:
	if _title != null:
		_title.text = tr("JOURNAL_%s_TITLE" % ENTRY_ID)
	if _body != null:
		_body.text = tr("JOURNAL_%s_BODY" % ENTRY_ID)
	if _close_button != null:
		_close_button.text = tr("settings_close")
