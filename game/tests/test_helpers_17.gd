extends "res://tests/test_patch.gd"

# Quinn: shared steps of the 0.3.5 item 7 tests (game/specs/0.3.5-juice-pass.md: UI press, icon pop-in, bob and sheet slide), written from the spec.
# Spec names used: ShopButton, ForkIcon (Harvest), CentrifugeIcon (Spin), ShopCloseButton, ShopRows; config button_press_scale, button_press_seconds,
# icon_pop_in_seconds, icon_bob_amplitude_px, icon_bob_seconds, sheet_slide_seconds, juice_enabled. Every press is a real mouse event in the viewport.
# "Touch rect" = the area a press lands in: the Control's own rect carried through its global transform (a scaled Control's hit area shrinks with it).
# "Drawn part" = the first visible child Control of the button if it has one (what a squash, pop and bob move), else the button itself.


## The first visible child Control of `c`: the drawn part. null when it has none.
func _up_drawn_child(c: Control) -> Control:
	for k in c.get_children():
		if k is Control and (k as Control).visible:
			return k as Control
	return null


## The press area of `c` on screen: its rect through its global transform.
func _up_touch(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)


## The scale of the drawn part on screen (its x factor through every parent).
func _up_drawn_scale(c: Control) -> float:
	var d: Control = _up_drawn_child(c)
	return (d if d != null else c).get_global_transform().get_scale().x


## An icon's drawn circle (its visible_size() square, centred in the touch rect) through the drawn part's transform.
func _up_circle(ic: Control) -> Rect2:
	var vs: Vector2 = (ic as FloatingIcon).visible_size()
	var d: Control = _up_drawn_child(ic)
	var xf: Transform2D = (d if d != null else ic).get_global_transform()
	return xf * Rect2((ic.size - vs) * 0.5, vs)


## A point on screen well away from `c`'s rect (a release there cancels the press: no tap, no zoom, no sheet).
func _up_away(c: Control) -> Vector2:
	var view: Vector2 = Vector2(root.get_visible_rect().size)
	var r: Rect2 = c.get_global_rect()
	for corner in [Vector2(2.0, 2.0), view - Vector2(2.0, 2.0), Vector2(view.x - 2.0, 2.0), Vector2(2.0, view.y - 2.0)]:
		if not r.grow(8.0).has_point(corner):
			return corner
	return Vector2(2.0, 2.0)


## One sample of a pressed control: the smallest touch width and height, the largest drift of the touch rect from `rest`, the smallest drawn scale.
func _up_take(c: Control, rest: Rect2, out: Dictionary) -> void:
	var t: Rect2 = _up_touch(c)
	out["touch_w"] = minf(float(out["touch_w"]), t.size.x)
	out["touch_h"] = minf(float(out["touch_h"]), t.size.y)
	var g: Rect2 = c.get_global_rect()
	out["drift"] = maxf(float(out["drift"]), maxf(t.position.distance_to(rest.position), g.position.distance_to(rest.position)))
	out["drawn_min"] = minf(float(out["drawn_min"]), _up_drawn_scale(c))


## Samples every frame for `secs` game seconds.
func _up_sample_for(c: Control, rest: Rect2, out: Dictionary, secs: float) -> void:
	var t_end: int = _gus() + int(secs * 1.0e6)
	while _gus() < t_end:
		_up_take(c, rest, out)
		await process_frame
	_up_take(c, rest, out)


## One real press-and-hold on the centre of `c`, then a release away from it. {rest (touch Rect2), rest_scale, touch_w, touch_h, drift, drawn_min (during the hold),
## drawn_held (when the squash is done), drawn_after (a button_press_seconds after the release)}.
func _up_press_hold(c: Control) -> Dictionary:
	var dur: float = float(cv("button_press_seconds"))
	var rest: Rect2 = c.get_global_rect()
	var out: Dictionary = {"rest": rest, "rest_scale": _up_drawn_scale(c), "touch_w": INF, "touch_h": INF, "drift": 0.0, "drawn_min": INF}
	var at: Vector2 = rest.get_center()
	fi.mouse_move_free(at)
	await process_frame
	out["down_seen"] = false
	var seen: Callable = func() -> void: out["down_seen"] = true
	(c as BaseButton).button_down.connect(seen)
	fi.mouse_button(at, true)
	await _up_sample_for(c, rest, out, dur + 0.15)
	(c as BaseButton).button_down.disconnect(seen)
	out["drawn_held"] = _up_drawn_scale(c)
	fi.mouse_button(_up_away(c), false)
	await _up_sample_for(c, rest, out, dur + 0.15)
	out["drawn_after"] = _up_drawn_scale(c)
	return out


## The first Buy button of the Shop's visible rows (ShopRows holds them), or null.
func _up_first_buy(m: Node) -> Button:
	var holder: Node = m.find_child("ShopRows", true, false)
	if holder == null:
		return null
	for c in holder.get_children():
		if c is Control and c.name != &"RowTemplate" and (c as Control).is_visible_in_tree():
			return _row_buy(c)
	return null
