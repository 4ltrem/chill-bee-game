# Implements GDD 9 (UI & Screens: floating call-to-action icons) and 8 (one-handed play: touch area of at least 120 x 120).
# A Button that follows a 3D anchor: each frame it places itself at camera.unproject_position(anchor) plus an offset,
# and hides when the anchor is behind the camera. main.gd decides when it is wanted (set_wanted); use the
# Button's own `pressed` signal.
# 0.1 Harvest (game/specs/0.1-harvest.md, Accessibility): the VISIBLE shape is drawn smaller (each dimension is the Button's size minus
# 120 - config.icon_visual_px) by a child Control behind the Button's text, from the Button's own styleboxes, which the script then
# empties. The Button's rect, and so its touch area, stays at least 120 x 120 (GDD 8).
class_name FloatingIcon
extends Button

const MIN_TOUCH: Vector2 = Vector2(120.0, 120.0)   # GDD 8 / spec Accessibility

## The anchor node to follow. Resolved relative to this button, then relative to the scene owner, then by name.
@export var anchor_path: NodePath
@export var screen_offset: Vector2 = Vector2.ZERO
@export var config: GameConfig = GameConfig.live()

const STYLE_NAMES: Array[String] = ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]
const GROUP: StringName = &"anchored_buttons"
const OFFSET_KEYS: Dictionary = {"ForkIcon": "harvest_anchor_offset", "CentrifugeIcon": "spin_anchor_offset", "SellIcon": "sell_anchor_offset"}
const AVOID_NAMES: Array[String] = ["TopInfo", "BackButton", "ShopButton"]   # other controls an anchored button is nudged clear of

var _anchor: Node3D
var _avoid_cache: Dictionary = {}
var _wanted: bool = true   # follows its anchor until main.gd says otherwise
var _styles: Dictionary = {}
var _shape: Control
var _last_mode: int = -1
var _last_px: int = -1
var _anchor_screen: Vector2 = Vector2.ZERO
var _anchor_ok: bool = false
## 0.1.4 item 22: per-view values main.gd sets (Spin only): the drawn size (-1 = config.icon_visual_px) and extra px down.
var view_visual_px: int = -1:
	set(value):
		if value != view_visual_px and _shape != null:
			_shape.queue_redraw()
		view_visual_px = value
var view_offset_y: float = 0.0
## 0.4 item 6: world-space shift of the anchor in one view (Harvest in the deep-frame zoom: the frame rises higher, so the circle rides up with it).
var view_anchor_world_offset: Vector3 = Vector3.ZERO
var _visual: Control
var _text_label: Label
var _press: float = 1.0   # press squash factor, tweened by button_down / button_up
var _press_tween: Tween
var _pop_t: float = 0.0
var _bob_t: float = 0.0   # game seconds since the pop-in ended (scaled delta, so the bob follows Engine.time_scale)
var _shown_last: bool = false
var _icon_blocker_n: int = 0  # how many of _blockers()'s rects are other icons' drawn circles
var view_offset_x: float = 0.0  # 0.3.1: Spin's sideways shift in the farm view (main.gd, spin_farm_offset_x)


func _ready() -> void:
	add_to_group(GROUP)
	if name == &"CentrifugeIcon":
		process_priority = 1   # item 20: Spin places after Harvest, so it nudges against Harvest's current rect, not last frame's
	custom_minimum_size = Vector2(maxf(custom_minimum_size.x, MIN_TOUCH.x), maxf(custom_minimum_size.y, MIN_TOUCH.y))
	_smooth_glyph(self)   # designer 2026-11-23: the drawn glyphs looked pixelated and shimmered while the icon moved
	for style_name in STYLE_NAMES:
		_styles[style_name] = get_theme_stylebox(style_name)
		if _styles[style_name] is StyleBoxFlat:   # designer play-test 11/23: the default 8 corner segments drew a jagged circle
			(_styles[style_name] as StyleBoxFlat).corner_detail = 20   # Godot's maximum (StyleBoxFlat clamps 1-20)
			(_styles[style_name] as StyleBoxFlat).anti_aliasing = true
		add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	_shape = Control.new()
	_shape.name = "VisibleShape"
	_shape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shape.show_behind_parent = true
	_shape.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shape.draw.connect(_draw_shape)
	add_child(_shape)
	move_child(_shape, 0)   # 0.1.4: the shape draws first, so a show_behind_parent child (ForkIcon/HarvestFill) draws over it, under the text
	_build_visual_root()
	button_down.connect(_on_press_down)
	button_up.connect(_on_press_up)


## 0.3.5 item 7: everything drawn (the shape, HarvestFill, glyphs, a mirror of the text) sits under VisualRoot, which squashes, pops and
## bobs. The Button itself never moves or scales, so its touch rect, global_position and the hint tail anchor stay at rest (V11, V13).
func _build_visual_root() -> void:
	var kids: Array[Node] = get_children()
	_visual = Control.new()
	_visual.name = "VisualRoot"
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.show_behind_parent = true
	_visual.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_visual)
	move_child(_visual, 0)
	for kid: Node in kids:
		kid.reparent(_visual, false)
	_visual.pivot_offset = size * 0.5


## The Button's own text is drawn by the Button and cannot move, so a Label under VisualRoot draws it and the Button's own colours go clear.
func _sync_text() -> void:
	if text == "" and _text_label == null:
		return
	if _text_label == null:
		_text_label = Label.new()
		_text_label.name = "TextMirror"
		_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_text_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_text_label.add_theme_color_override("font_color", get_theme_color("font_color"))
		_text_label.add_theme_font_size_override("font_size", get_theme_font_size("font_size"))
		for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
			add_theme_color_override(color_name, Color(0.0, 0.0, 0.0, 0.0))
		_visual.add_child(_text_label)
	if _text_label.text != text:
		_text_label.text = text


## Seconds of an info cue: Reduce motion plays it at juice_reduced_seconds_scale of its length, with no overshoot (0.3.5 item 2).
func _cue(seconds: float) -> float:
	return seconds * config.juice_reduced_seconds_scale if _reduced() else seconds


func _reduced() -> bool:
	return Juice.instance != null and Juice.instance.reduce_motion


func _on_press_down() -> void:
	_press_to(config.button_press_scale)


func _on_press_up() -> void:
	_press_to(1.0)


func _press_to(target: float) -> void:
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	_press_tween = create_tween()
	_press_tween.tween_property(self, "_press", target, maxf(_cue(config.button_press_seconds), 0.001))


## Pop-in (ease-out-back overshoot over icon_pop_in_seconds), then the bob; all icons share one phase so two circles never close up.
func _tick_visual(delta: float) -> void:
	var dur: float = maxf(_cue(config.icon_pop_in_seconds), 0.001)
	_pop_t = minf(_pop_t + delta, dur)
	var x: float = _pop_t / dur
	var pop: float = x if _reduced() else 1.0 + 2.70158 * pow(x - 1.0, 3.0) + 1.70158 * pow(x - 1.0, 2.0)
	var bob: float = 0.0
	if x >= 1.0 and not _reduced() and config.juice_enabled:
		_bob_t += delta
		bob = config.icon_bob_amplitude_px * sin(TAU * _bob_t / maxf(config.icon_bob_seconds, 0.01))
	var s: float = pop * _press
	if _visual.scale.x != s:
		_visual.scale = Vector2(s, s)
	if _visual.position.y != bob:
		_visual.position = Vector2(0.0, bob)
	if _visual.pivot_offset != size * 0.5:
		_visual.pivot_offset = size * 0.5


## Antialiases every drawn line and polygon under the icon (the fork and Spin glyphs are Line2D / Polygon2D).
static func _smooth_glyph(node: Node) -> void:
	for child in node.get_children():
		if child is Line2D:
			(child as Line2D).antialiased = true
		elif child is Polygon2D:
			(child as Polygon2D).antialiased = true
		_smooth_glyph(child)


## The drawn circle in screen space: visible_size() centred in the touch rect.
func visible_global_rect() -> Rect2:
	var vs: Vector2 = visible_size()
	return Rect2(global_position + (size - vs) * 0.5, vs)


## The visible shape's size: the Button's size minus (120 - icon_visual_px) in each dimension, never below 1.
func visible_size() -> Vector2:
	var px: int = view_visual_px if view_visual_px >= 0 else config.icon_visual_px
	var shrink: float = maxf(MIN_TOUCH.x - float(px), 0.0)
	return Vector2(maxf(size.x - shrink, 1.0), maxf(size.y - shrink, 1.0))


func _draw_shape() -> void:
	var style_name: String = "normal"
	match get_draw_mode():
		DRAW_PRESSED:
			style_name = "pressed"
		DRAW_HOVER:
			style_name = "hover"
		DRAW_DISABLED:
			style_name = "disabled"
		DRAW_HOVER_PRESSED:
			style_name = "hover_pressed"
	var style: StyleBox = _styles.get(style_name) as StyleBox
	if style == null:
		return
	var shape_size: Vector2 = visible_size()
	_shape.draw_style_box(style, Rect2((size - shape_size) * 0.5, shape_size))


## 0.1.4: the button's own style for a state ("normal", ...), kept here because the Button's styleboxes are emptied.
func shape_style(style_name: String) -> StyleBox:
	return _styles.get(style_name) as StyleBox


## Where the anchor projects on screen (valid only after place() succeeded this frame).
func anchor_screen_point() -> Vector2:
	return _anchor_screen


func has_anchor_point() -> bool:
	return _anchor_ok


## main.gd shows the icon only when the state table says so.
func set_wanted(value: bool) -> void:
	_wanted = value
	if not value:
		visible = false
		_shown_last = false


func is_wanted() -> bool:
	return _wanted


## Screen position of the anchor's projection, or false when the anchor is missing or behind the camera.
func place() -> bool:
	_anchor_ok = false
	if _anchor == null or not is_instance_valid(_anchor):
		_anchor = _resolve_anchor()
		if _anchor == null:
			return false
	var camera: Camera3D = get_viewport().get_camera_3d()
	var anchor_world: Vector3 = _anchor.global_position + view_anchor_world_offset
	if camera == null or camera.is_position_behind(anchor_world):
		return false
	var screen: Vector2 = camera.unproject_position(anchor_world)
	_anchor_screen = screen
	_anchor_ok = true
	var want: Vector2 = screen - size * 0.5 + screen_offset + Vector2(view_offset_x, _config_offset() + view_offset_y)
	global_position = _clamp_and_nudge(want).round()   # whole pixels: sub-pixel steps made the glyph shimmer during the zoom
	return true


## 0.1.4: the one px offset this button's config key gives (the same in every view), by node name.
func _config_offset() -> float:
	var key: String = OFFSET_KEYS.get(String(name), "")
	if key == "":
		return 0.0
	return float(config.get(key))


## 0.1.4: inside the screen with button_screen_margin, then moved the shortest way (up or down) off any other visible
## anchored button or avoided control; clamped again. No per-view branches.
func _clamp_and_nudge(pos: Vector2) -> Vector2:
	var view: Vector2 = get_viewport_rect().size
	var m: float = config.button_screen_margin
	var lo := Vector2(m, m)
	var hi := Vector2(maxf(view.x - m - size.x, m), maxf(view.y - m - size.y, m))
	pos = pos.clamp(lo, hi)
	var blockers: Array[Rect2] = _blockers()
	var vs: Vector2 = visible_size()
	var inset: Vector2 = (size - vs) * 0.5
	for _pass in 4:   # a nudge for one blocker can land on another: repeat until nothing overlaps (bounded)
		var moved: bool = false
		for i in blockers.size():
			var other: Rect2 = blockers[i]
			# designer 2026-11-23: icons are compared by their drawn circles, other controls by this icon's touch rect
			var icon_pair: bool = i < _icon_blocker_n
			var box := Rect2(pos + inset, vs) if icon_pair else Rect2(pos, size)
			if not box.intersects(other):
				continue
			moved = true
			var up: float = other.position.y - (inset.y + vs.y if icon_pair else size.y)
			var down: float = other.end.y - (inset.y if icon_pair else 0.0)
			pos.y = up if absf(up - pos.y) <= absf(down - pos.y) else down
			if name == &"CentrifugeIcon":
				pos.y = down + config.button_gap_px   # 0.1.4 item 20: Spin yields downward, clear of Harvest by button_gap_px
			if pos.y < lo.y or pos.y > hi.y:
				pos.y = down if pos.y < lo.y else up
			pos = pos.clamp(lo, hi)
		if not moved:
			break
	return pos


## The other icons' drawn circles first (_icon_blocker_n of them), then the avoided controls' rects.
func _blockers() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for node in get_tree().get_nodes_in_group(GROUP):
		var c := node as FloatingIcon
		if name == &"ForkIcon" and c != null and c.name == &"CentrifugeIcon":
			continue   # item 20: Harvest never yields to Spin
		if c != null and c != self and c.is_visible_in_tree() and c._wanted:
			rects.append(c.visible_global_rect())
	_icon_blocker_n = rects.size()
	for avoid_name in AVOID_NAMES:
		var cached: Variant = _avoid_cache.get(avoid_name)   # may hold a freed control: check before the cast
		var c: Control = cached as Control if is_instance_valid(cached) else null
		if c == null:
			c = get_tree().root.find_child(avoid_name, true, false) as Control
			_avoid_cache[avoid_name] = c
		if c != null and c.is_visible_in_tree():
			rects.append(c.get_global_rect())
	return rects


func _resolve_anchor() -> Node3D:
	if anchor_path.is_empty():
		return null
	var found: Node = get_node_or_null(anchor_path)
	if found == null and owner != null:
		found = owner.get_node_or_null(anchor_path)
	if found == null:
		found = get_tree().root.find_child(String(anchor_path.get_name(anchor_path.get_name_count() - 1)), true, false)
	return found as Node3D


func _process(_delta: float) -> void:
	if not _wanted:
		_shown_last = false
		return
	visible = place()
	var shown: bool = is_visible_in_tree()
	if shown and not _shown_last:   # 0.3.5 item 7: every show pops in again
		_pop_t = 0.0
		_press = 1.0
	_shown_last = shown
	if shown:
		_sync_text()
		_tick_visual(_delta)
	if _shape != null and (get_draw_mode() != _last_mode or config.icon_visual_px != _last_px):
		_last_mode = get_draw_mode()
		_last_px = config.icon_visual_px
		_shape.queue_redraw()
