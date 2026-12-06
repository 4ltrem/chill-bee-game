# Implements 0.3.5 play-test row 4 (UI_DESIGN.md: drawn glyphs, ink outline): the coin glyph left of MoneyLabel, like the Habitat pill's blossom.
# A drawn circle: ink outline, gold rim, gold face, a gold-dark inner ring. farm_ui.gd adds it and bounces it when the sale coins land.
extends Control

const GOLD := Color(1.0, 0.76, 0.12)        # STYLE_GUIDE UI token: gold
const GOLD_DARK := Color(0.82, 0.58, 0.05)  # STYLE_GUIDE UI token: gold dark
const INK := Color(0.25, 0.2, 0.1)          # the HUD labels' outline ink


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Sizes the glyph to a `side` px square.
func set_side(side: float) -> void:
	custom_minimum_size = Vector2(side, side)
	size = Vector2(side, side)
	pivot_offset = size * 0.5
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5
	draw_circle(c, r, INK)
	draw_circle(c, r * 0.88, GOLD_DARK)
	draw_circle(c, r * 0.74, GOLD)
	draw_arc(c, r * 0.5, 0.0, TAU, 24, GOLD_DARK, maxf(r * 0.1, 1.0), true)
