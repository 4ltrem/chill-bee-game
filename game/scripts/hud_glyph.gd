# Implements 0.3.5 play-test (UI_DESIGN.md rule 6, STYLE_GUIDE V9/V11): the Journal and Shop buttons as gold circles with drawn ink glyphs, no word.
# `style_circle(button)` gives a Button SettingsButton's gold circle look; `add_glyph(button, "bee" | "stall")` adds the drawn Node2D glyph child
# (centred on the button, like SettingsGlyph). Preload by path; no class_name (headless runs do not see new ones).
extends Node2D

const GLYPH_NAME: String = "HudGlyph"
const GOLD := Color(1.0, 0.76, 0.12)        # STYLE_GUIDE UI token: gold
const GOLD_DARK := Color(0.82, 0.58, 0.05)  # STYLE_GUIDE UI token: gold dark
const INK := Color(0.2, 0.12, 0.02)         # SettingsGlyph ink
const BORDER := Color(0.35, 0.22, 0.05)     # the circle's border
const CREAM := Color(1.0, 0.96, 0.86)

var kind: String = "bee"


## SettingsButton's styleboxes (main.tscn StyleBox_circle / _circle_pressed), built in code.
static func style_circle(button: Button) -> void:
	var normal: StyleBoxFlat = _circle_box(GOLD)
	var pressed: StyleBoxFlat = _circle_box(GOLD_DARK)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", normal)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", normal)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func _circle_box(fill: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(80)
	box.set_border_width_all(4)
	box.border_color = BORDER
	return box


## Adds the glyph as the Button's last child (draws over the PressVisual, which UiPress keeps first).
static func add_glyph(button: Button, glyph_kind: String) -> void:
	var old: Node = button.get_node_or_null(GLYPH_NAME)
	if old != null:
		old.queue_free()
	var g: Node2D = (load("res://scripts/hud_glyph.gd") as GDScript).new() as Node2D
	g.name = GLYPH_NAME
	g.set("kind", glyph_kind)
	g.position = button.custom_minimum_size * 0.5
	button.add_child(g)


func _draw() -> void:
	if kind == "stall":
		_draw_stall()
	else:
		_draw_bee()


func _ellipse(c: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a: float = TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _fill(pts: PackedVector2Array, fill: Color, outline_width: float = 3.0) -> void:
	draw_colored_polygon(pts, fill)
	var loop: PackedVector2Array = pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, INK, outline_width, true)


func _draw_bee() -> void:
	var c := Vector2(0.0, 6.0)
	_fill(_ellipse(Vector2(-7.0, -13.0), 9.0, 14.0), CREAM, 3.0)   # wings, behind the body
	_fill(_ellipse(Vector2(9.0, -13.0), 9.0, 14.0), CREAM, 3.0)
	_fill(PackedVector2Array([Vector2(22.0, 6.0), Vector2(34.0, 6.0), Vector2(22.0, 11.0)]), INK, 2.0)   # stinger
	_fill(_ellipse(c, 24.0, 16.0, 28), GOLD_DARK, 3.0)   # striped oval body
	for band: Vector2 in [Vector2(-10.0, -4.0), Vector2(4.0, 12.0)]:
		var pts := PackedVector2Array()
		for i in 5:
			var x: float = lerpf(band.x, band.y, float(i) / 4.0)
			pts.append(c + Vector2(x, -16.0 * sqrt(maxf(1.0 - pow(x / 24.0, 2.0), 0.0))))
		for i in 5:
			var x: float = lerpf(band.y, band.x, float(i) / 4.0)
			pts.append(c + Vector2(x, 16.0 * sqrt(maxf(1.0 - pow(x / 24.0, 2.0), 0.0))))
		draw_colored_polygon(pts, INK)
	draw_circle(Vector2(-24.0, 4.0), 9.0, INK)   # head


func _draw_stall() -> void:
	for x: float in [-25.0, 25.0]:   # posts
		draw_rect(Rect2(x - 2.5, -10.0, 5.0, 40.0), INK)
	var stripes: int = 6
	var top_half: float = 20.0
	var bot_half: float = 30.0
	for i in stripes:   # the striped awning, a trapezoid in alternating cream and ink bands
		var t0: float = float(i) / float(stripes)
		var t1: float = float(i + 1) / float(stripes)
		var pts := PackedVector2Array([
			Vector2(lerpf(-top_half, top_half, t0), -30.0), Vector2(lerpf(-top_half, top_half, t1), -30.0),
			Vector2(lerpf(-bot_half, bot_half, t1), -10.0), Vector2(lerpf(-bot_half, bot_half, t0), -10.0)])
		draw_colored_polygon(pts, CREAM if i % 2 == 0 else INK)
		draw_circle(Vector2(lerpf(-bot_half, bot_half, (t0 + t1) * 0.5), -10.0), 5.0, CREAM if i % 2 == 0 else INK)   # scallop
	draw_polyline(PackedVector2Array([Vector2(-top_half, -30.0), Vector2(top_half, -30.0), Vector2(bot_half, -10.0), Vector2(-bot_half, -10.0), Vector2(-top_half, -30.0)]), INK, 3.0, true)
	_fill(PackedVector2Array([Vector2(-30.0, 12.0), Vector2(30.0, 12.0), Vector2(30.0, 30.0), Vector2(-30.0, 30.0)]), CREAM, 3.0)   # counter
	draw_circle(Vector2(-10.0, 6.0), 5.0, INK)   # goods on the counter
	draw_circle(Vector2(4.0, 6.0), 5.0, INK)
	draw_circle(Vector2(18.0, 6.0), 5.0, INK)
