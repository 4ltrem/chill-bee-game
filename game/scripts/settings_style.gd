# Implements 0.3.5 post-tag settings pass (designer request 12/6): the drawn pill switch and the volume slider look,
# in the STYLE_GUIDE UI tokens (ink outline, gold, cream). Static helpers only; textures are drawn once and cached.
# Used by settings_ui.gd; preload it by path (no class_name).
extends RefCounted

const INK: Color = Color(0.20, 0.12, 0.02)
const GOLD: Color = Color(1.0, 0.76, 0.12)
const GOLD_DARK: Color = Color(0.82, 0.58, 0.05)
const CREAM: Color = Color(1.0, 0.96, 0.86)
const GREY: Color = Color(0.72, 0.70, 0.64)
const PILL_SIZE: Vector2i = Vector2i(140, 72)     # drawn toggle; the CheckButton's minimum size is this, so the touch rect matches
const GRABBER_SIZE: int = 56                      # round slider grabber (also the slider's touch height)
const TRACK_HEIGHT: int = 24                      # thick slider track
const OUTLINE: float = 5.0

static var _cache: Dictionary = {}


static func pill_texture(on: bool) -> Texture2D:
	var key: String = "pill_on" if on else "pill_off"
	if _cache.has(key):
		return _cache[key]
	var w: int = PILL_SIZE.x
	var h: int = PILL_SIZE.y
	var r: float = h * 0.5
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var fill: Color = GOLD if on else GREY
	var knob_x: float = (w - r) if on else r
	for y: int in h:
		for x: int in w:
			var p: Vector2 = Vector2(x + 0.5, y + 0.5)
			var q: Vector2 = Vector2(clampf(p.x, r, w - r), r)
			var d: float = p.distance_to(q) - (r - 0.5)
			var a: float = clampf(0.5 - d, 0.0, 1.0)
			if a <= 0.0:
				continue
			var col: Color = fill.lerp(INK, clampf(d + OUTLINE + 0.5, 0.0, 1.0))
			var dk: float = p.distance_to(Vector2(knob_x, r)) - (r - 9.0)
			var ck: float = clampf(0.5 - dk, 0.0, 1.0)
			if ck > 0.0:
				col = col.lerp(CREAM.lerp(INK, clampf(dk + 4.5, 0.0, 1.0)), ck)
			col.a = a
			img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func grabber_texture() -> Texture2D:
	if _cache.has("grabber"):
		return _cache["grabber"]
	var s: int = GRABBER_SIZE
	var c: float = s * 0.5
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y: int in s:
		for x: int in s:
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(Vector2(c, c)) - (c - 0.5)
			var a: float = clampf(0.5 - d, 0.0, 1.0)
			if a <= 0.0:
				continue
			var col: Color = GOLD.lerp(INK, clampf(d + 4.5 + 0.5, 0.0, 1.0))
			col.a = a
			img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["grabber"] = tex
	return tex


static func style_switch(sw: CheckButton) -> void:
	var on_tex: Texture2D = pill_texture(true)
	var off_tex: Texture2D = pill_texture(false)
	for icon_name: String in ["checked", "checked_disabled", "checked_mirrored", "checked_disabled_mirrored"]:
		sw.add_theme_icon_override(icon_name, on_tex)
	for icon_name: String in ["unchecked", "unchecked_disabled", "unchecked_mirrored", "unchecked_disabled_mirrored"]:
		sw.add_theme_icon_override(icon_name, off_tex)
	for style_name: String in ["normal", "pressed", "hover", "hover_pressed", "disabled", "focus", "hover_mirrored", "pressed_mirrored", "normal_mirrored"]:
		sw.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	sw.custom_minimum_size = Vector2(
			maxf(sw.custom_minimum_size.x, PILL_SIZE.x), maxf(sw.custom_minimum_size.y, PILL_SIZE.y))


static func style_slider(sl: HSlider) -> void:
	var track: StyleBoxFlat = _track_box(CREAM)
	var fill: StyleBoxFlat = _track_box(GOLD)
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	var g: Texture2D = grabber_texture()
	for icon_name: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		sl.add_theme_icon_override(icon_name, g)
	sl.custom_minimum_size = Vector2(maxf(sl.custom_minimum_size.x, 280.0), maxf(sl.custom_minimum_size.y, float(GRABBER_SIZE)))


static func _track_box(color: Color) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = color
	b.set_border_width_all(3)
	b.border_color = INK
	b.set_corner_radius_all(TRACK_HEIGHT / 2)
	b.content_margin_top = TRACK_HEIGHT / 2.0
	b.content_margin_bottom = TRACK_HEIGHT / 2.0
	return b
