# Implements 0.3.5 item 6 (game/specs/0.3.5-juice-pass.md): one 2D sale coin, a drawn circle (UI tokens gold fill, gold dark rim).
# farm_ui.gd owns five of them and reuses them (no allocation per sale); this node only draws and flies.
class_name SaleCoin
extends Control

const GOLD := Color(1.0, 0.76, 0.12)        # STYLE_GUIDE UI token: gold
const GOLD_DARK := Color(0.82, 0.58, 0.05)  # STYLE_GUIDE UI token: gold dark

var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_level = true
	visible = false


## Sizes the coin to `diameter` px.
func set_diameter(diameter: float) -> void:
	custom_minimum_size = Vector2(diameter, diameter)
	size = Vector2(diameter, diameter)
	pivot_offset = size * 0.5
	queue_redraw()


## True while the coin is flying.
func is_flying() -> bool:
	return visible


## Flies from `from` to `to` (canvas centres) over `seconds` after `delay`; `landed` is called on arrival; the coin then hides.
func fly(from: Vector2, to: Vector2, seconds: float, delay: float, landed: Callable) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var half: Vector2 = size * 0.5
	position = from - half
	visible = false   # shown when its delay is over
	_tween = create_tween()
	if delay > 0.0:
		_tween.tween_interval(delay)
	_tween.tween_callback(func() -> void: visible = true)
	_tween.tween_property(self, "position", to - half, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void:
		visible = false
		if landed.is_valid():
			landed.call())


## Stops the flight and hides the coin.
func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5
	draw_circle(c, r, GOLD_DARK)
	draw_circle(c, r * 0.8, GOLD)
