# Implements 0.4 item 12 (game/specs/0.4-full-automation.md): the Welcome back sheet, ui-screens.md board 4.
# Attach to WelcomeBackSheet (PopupLayer). It is a ModalPanel (group modal_panels, so toasts wait while it is open);
# main.gd calls show_away(SaveGame.offline_result) after Play. The money is already credited; this only reports it.
# Nodes by name: WelcomeBackTitle (optional), AwayLabel, EarnedLabel, CapLabel, WelcomeBackOkButton.
class_name WelcomeBackSheet
extends ModalPanel

var _result: Dictionary = {}
var _title: Label
var _away: Label
var _earned: Label
var _cap: Label


func _ready() -> void:
	super()
	_title = find_child("WelcomeBackTitle", true, false) as Label
	_away = find_child("AwayLabel", true, false) as Label
	_earned = find_child("EarnedLabel", true, false) as Label
	_cap = find_child("CapLabel", true, false) as Label
	var ok: Button = find_child("WelcomeBackOkButton", true, false) as Button
	if ok != null:
		ok.pressed.connect(close)
	refresh_requested.connect(_refresh)
	_refresh()


## True when `result` (SaveGame.offline_result) counted at least welcome_back_min_seconds.
static func should_show(result: Dictionary) -> bool:
	return float(result.get("seconds", 0.0)) >= GameConfig.live().welcome_back_min_seconds


func show_away(result: Dictionary) -> void:
	_result = result
	open()


func _notification(what: int) -> void:
	# A hidden sheet still follows the language (ModalPanel only re-emits while visible).
	if what == NOTIFICATION_TRANSLATION_CHANGED and not visible and is_node_ready():
		_refresh()


func _refresh() -> void:
	var secs: int = int(float(_result.get("seconds", 0.0)))
	var hours: int = secs / 3600
	var mins: int = (secs % 3600) / 60
	var span: String = ("%d h %d min" % [hours, mins]) if hours > 0 else ("%d min" % mins)
	if _title != null:
		_title.text = tr("welcome_back_title")
	if _away != null:
		_away.text = tr("welcome_back_away") % span
	if _earned != null:
		var money: int = int(_result.get("money", 0))
		var jars: int = int(_result.get("jars", 0))
		_earned.text = (tr("welcome_back_money") % money) if money > 0 else (tr("welcome_back_jars") % jars)
	if _cap != null:
		_cap.visible = bool(_result.get("capped", false))
		_cap.text = tr("welcome_back_cap")
	var ok: Button = find_child("WelcomeBackOkButton", true, false) as Button
	if ok != null:
		ok.text = tr("welcome_back_ok")
