# Implements 0.3.5 item 7 (game/specs/0.3.5-juice-pass.md), UI_DESIGN.md rule 11: a pressed button squashes to button_press_scale and
# back, each over button_press_seconds. Hooked to every BaseButton under main by SfxPlayer's button hook (FloatingIcon squashes its own
# VisualRoot instead, so its touch rect never moves). Reduce motion plays it at juice_reduced_seconds_scale of its length.
class_name UiPress
extends RefCounted

const META: StringName = &"ui_press_tween"


static func hook(button: BaseButton) -> void:
	if button is FloatingIcon or button.has_meta(&"ui_press_hooked"):
		return
	button.set_meta(&"ui_press_hooked", true)
	if button.get_class() == "Button" and _drawn_child(button) == null:
		_mirror(button)
	button.button_down.connect(UiPress._squash.bind(button, true))
	button.button_up.connect(UiPress._squash.bind(button, false))


static func _drawn_child(button: Control) -> Control:
	for k in button.get_children():
		if k is Control and (k as Control).visible:
			return k as Control
	return null


## A plain Button draws itself and cannot squash without shrinking its touch rect, so a child "PressVisual" draws its box and text
## and the Button's own box and text go clear (the same trick as FloatingIcon's TextMirror). Redraws with the Button.
static func _mirror(button: Button) -> void:
	var visual: Control = Control.new()
	visual.name = "PressVisual"
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.set_anchors_preset(Control.PRESET_FULL_RECT)
	var label: Label = Label.new()
	label.name = "TextMirror"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	visual.add_child(label)
	var boxes: Dictionary = {}
	for nm in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		boxes[nm] = button.get_theme_stylebox(nm)
	var colors: Dictionary = {}
	for nm in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		colors[nm] = button.get_theme_color(nm)
	for nm in boxes:
		button.add_theme_stylebox_override(nm, StyleBoxEmpty.new())
	for nm in colors:
		button.add_theme_color_override(nm, Color(0.0, 0.0, 0.0, 0.0))
	var font_size: int = button.get_theme_font_size("font_size")
	var sync := func() -> void:
		var key: String = "normal"
		match button.get_draw_mode():
			BaseButton.DRAW_PRESSED: key = "pressed"
			BaseButton.DRAW_HOVER: key = "hover"
			BaseButton.DRAW_HOVER_PRESSED: key = "hover_pressed"
			BaseButton.DRAW_DISABLED: key = "disabled"
		visual.set_meta(&"box", boxes[key])
		var ck: String = {"pressed": "font_pressed_color", "hover": "font_hover_color", "hover_pressed": "font_hover_pressed_color", "disabled": "font_disabled_color"}.get(key, "font_color")
		label.add_theme_color_override("font_color", colors[ck])
		label.add_theme_font_size_override("font_size", font_size)
		label.text = button.text
		visual.queue_redraw()
	visual.draw.connect(func() -> void:
		var box: StyleBox = visual.get_meta(&"box") if visual.has_meta(&"box") else boxes["normal"]
		visual.draw_style_box(box, Rect2(Vector2.ZERO, visual.size)))
	button.draw.connect(sync)
	button.add_child(visual)
	button.move_child(visual, 0)   # first child: glyph children (Node2D, Polygon2D, Line2D) draw above the box, not under it
	sync.call()


static func _squash(button: BaseButton, down: bool) -> void:
	if not is_instance_valid(button) or not button.is_inside_tree():
		return
	var cfg: GameConfig = GameConfig.live()
	var seconds: float = cfg.button_press_seconds
	if Juice.instance != null and Juice.instance.reduce_motion:
		seconds *= cfg.juice_reduced_seconds_scale
	var old: Variant = button.get_meta(META) if button.has_meta(META) else null   # 4.2: a null default counts as none and logs an error
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	var part: Control = _drawn_child(button)   # the drawn part squashes; the Button (the touch rect) never changes
	if part == null:
		part = button
	part.pivot_offset = button.size * 0.5
	var target: float = cfg.button_press_scale if down else 1.0
	var tween: Tween = button.create_tween()
	tween.tween_property(part, "scale", Vector2(target, target), maxf(seconds, 0.001))
	button.set_meta(META, tween)
