# Final UI polish 12/6 (designer: padding): inner margins for controls whose theme boxes carry only a 4 px border.
# Used as `const UiPad = preload("res://scripts/ui_pad.gd")`; each call copies the box first, so a scene box shared by other controls stays as drawn.
extends RefCounted

const BUTTON_STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled"]


## Left and right content margin of at least `px` on every state box of `b`, so the caption keeps `px` from the box edge.
static func pad_button(b: Button, px: float) -> void:
	var copies: Dictionary = {}   # original box -> its padded copy: states that shared a box keep sharing one
	for state: String in BUTTON_STATES:
		var orig: StyleBox = b.get_theme_stylebox(state)
		if orig == null:
			continue
		var sb: StyleBox = copies.get(orig) as StyleBox
		if sb == null:
			sb = _padded(orig, px, 0.0, px, 0.0)
			copies[orig] = sb
		b.add_theme_stylebox_override(state, sb)


## One state box of `c` (a PanelContainer's "panel", a Label's "normal") with at least these content margins.
static func pad_box(c: Control, state: String, left: float, top: float, right: float, bottom: float) -> void:
	var orig: StyleBox = c.get_theme_stylebox(state)
	c.add_theme_stylebox_override(state, _padded(orig, left, top, right, bottom))


static func _padded(orig: StyleBox, left: float, top: float, right: float, bottom: float) -> StyleBox:
	var sb: StyleBox = orig.duplicate() as StyleBox if orig != null else StyleBoxEmpty.new()
	var want: Array[float] = [left, top, right, bottom]
	var sides: Array[int] = [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]
	for i in 4:
		var have: float = orig.get_margin(sides[i] as Side) if orig != null else 0.0
		if want[i] > have:
			sb.set_content_margin(sides[i] as Side, want[i])
	return sb
