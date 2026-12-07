# Implements 0.3.1 item 7 (game/specs/0.3.1-playtest-fixes.md): the shared base of the sheets that open over the farm view
# (Settings, Journal; the Shop, welcome and victory move onto it when a later item touches them).
# Attach to a hidden panel named <Name>Panel. It finds <Name>CloseButton under itself (and wires it), joins the group "modal_panels"
# (main.gd any_panel_open() asks that group), sits above the Shop sheet (z 51) and its dim (z 50), and with `with_dim` a tap outside closes it.
# Its owner script sets the texts when `refresh_requested` fires (on open and on a locale change while open).
class_name ModalPanel
extends Control

signal refresh_requested

const PANEL_Z: int = 60   # above the Shop sheet (z 51) and its dim (z 50), so Close takes the press
const DIM_Z: int = 59
const GROUP: StringName = &"modal_panels"
const DIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.35)   # same dim as the Shop sheet (ShopDim)

## A dim behind the panel that closes it on a tap; built at the first open, named <Name>Dim.
@export var with_dim: bool = false

var _dim: ColorRect
var _slide_tween: Tween
var _slide_offset: float = 0.0:   # px below the rest position; tweened to 0 by _slide_in
	set(value):
		# Shift both vertical offsets by the change: writing position.y on this centred, grow-both panel re-laid out its size (1415 px tall).
		var delta: float = value - _slide_offset
		_slide_offset = value
		offset_top += delta
		offset_bottom += delta


func _ready() -> void:
	add_to_group(GROUP)
	visible = false
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_view_resized):
		vp.size_changed.connect(_on_view_resized)   # final UI polish 12/6: the panel's anchors follow the viewport; its dim is sized by hand
	var close_button: Button = find_child(_prefix() + "CloseButton", true, false) as Button
	if close_button != null:
		close_button.pressed.connect(close)


func _prefix() -> String:
	return String(name).trim_suffix("Panel")


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		refresh_requested.emit()
		return
	z_index = PANEL_Z
	top_level = true   # GUI root sorted by z, like ShopPanel: tree order does not decide picking
	if with_dim:
		_show_dim(true)
	refresh_requested.emit()
	visible = true
	SfxPlayer.fire("panel_open")   # 0.3.4 item 3
	_slide_in()


## 0.3.5 item 7: the sheet slides up from below the view over sheet_slide_seconds (info cue); input is never switched off during it.
func _slide_in() -> void:
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	var rest_y: float = position.y - _slide_offset   # a reopen mid-slide keeps the true rest
	_slide_offset = maxf(get_viewport_rect().size.y - rest_y, 0.0)   # first frame already off the bottom
	_slide_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(self, "_slide_offset", 0.0, slide_seconds())


## sheet_slide_seconds, scaled by Reduce motion (juice_reduced_seconds_scale); shared with ShopUI.
static func slide_seconds() -> float:
	var cfg: GameConfig = GameConfig.live()
	var seconds: float = cfg.sheet_slide_seconds
	if Juice.instance != null and Juice.instance.reduce_motion:
		seconds *= cfg.juice_reduced_seconds_scale
	return maxf(seconds, 0.001)


func close() -> void:
	if not visible:
		return
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide_offset = 0.0
	visible = false
	_show_dim(false)
	SfxPlayer.fire("panel_close")


func _show_dim(on: bool) -> void:
	if on and _dim == null:
		_dim = ColorRect.new()
		_dim.name = _prefix() + "Dim"
		_dim.color = DIM_COLOR
		_dim.z_index = DIM_Z
		_dim.top_level = true
		_dim.mouse_filter = Control.MOUSE_FILTER_STOP
		_dim.gui_input.connect(func(e: InputEvent) -> void:
			if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
				close())
		var holder: Node = get_parent()
		if holder != null:
			holder.add_child(_dim)
			holder.move_child(_dim, get_index())   # a sibling before the panel: a child would draw over its parent's panel
	if _dim != null and is_instance_valid(_dim):
		_dim.position = Vector2.ZERO
		_dim.size = get_viewport_rect().size
		_dim.visible = on


func _on_view_resized() -> void:
	if _dim != null and is_instance_valid(_dim) and _dim.visible:
		_dim.size = get_viewport_rect().size


func _exit_tree() -> void:
	if _dim != null and is_instance_valid(_dim) and _dim.get_parent() != null:
		_dim.queue_free()
	_dim = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and visible:
		refresh_requested.emit()
