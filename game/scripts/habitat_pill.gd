# Implements 0.3.2 item 9 (Habitat Health bar) on 0.3.1 item 1: "health/thriving" label and a fill share; no + (the ShopButton is the only way into the Shop).
# Attach to the HabitatPill node in TopInfo. Children by name: HabitatCountLabel (Label), HabitatTrack (Control) holding HabitatFill (Control, left-anchored, width set here). main.gd hides the pill in the first zoom and at the second stop.
class_name HabitatPill
extends Control

var _label: Label
var _track: Control
var _fill: Control
var _icon: Control
var _bar_tween: Tween


func _ready() -> void:
	_label = find_child("HabitatCountLabel", true, false) as Label
	_track = find_child("HabitatTrack", true, false) as Control
	_fill = find_child("HabitatFill", true, false) as Control
	if _fill != null:
		_fill.anchor_right = _fill.anchor_left   # equal opposite anchors: the width is set by size.x below, no size-override warning
	_icon = find_child("HabitatIcon", true, false) as Control
	Economy.habitat_changed.connect(_on_habitat_changed)
	if _track != null:
		_track.resized.connect(_refresh)
	_refresh()


## 0.3.5 item 8: the fill tweens to its new value over habitat_bar_tween_seconds and the blossom icon bounces once
## (no bounce while hint_habitat's glow shows: no second pulse; none with reduce motion). Health is read from Economy.
func _on_habitat_changed(_h: int) -> void:
	var from_x: float = _fill.size.x if _fill != null else 0.0
	_refresh()
	if _fill == null or _track == null:
		return
	var juice: Juice = Juice.instance
	var secs: float = Economy.config.habitat_bar_tween_seconds
	if juice == null or juice.reduce_motion or not Economy.config.juice_enabled or secs <= 0.0 or not is_inside_tree():
		return
	var to_x: float = _fill.size.x
	if is_equal_approx(from_x, to_x):
		return
	if _bar_tween != null and _bar_tween.is_valid():
		_bar_tween.kill()
	_fill.size.x = from_x
	_bar_tween = create_tween()
	_bar_tween.tween_property(_fill, "size:x", to_x, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _icon != null and to_x > from_x and not _glow_showing():
		_icon.pivot_offset = _icon.size * 0.5
		_icon.scale = Vector2.ONE
		juice.tween("pulse", _icon)


func _glow_showing() -> bool:
	for node: Node in get_tree().get_nodes_in_group("habitat_glow"):
		if (node as Control).is_visible_in_tree():
			return true
	return false


func _refresh() -> void:
	var thriving: int = maxi(Economy.config.habitat_thriving, 1)
	if _label != null:
		_label.text = "%d/%d" % [Economy.habitat_health, thriving]
	if _track != null and _fill != null:
		if _bar_tween != null and _bar_tween.is_valid():
			_bar_tween.kill()
		var share: float = clampf(float(Economy.habitat_health) / float(thriving), 0.0, 1.0)
		_fill.position.x = 0.0
		_fill.size.x = _track.size.x * share
