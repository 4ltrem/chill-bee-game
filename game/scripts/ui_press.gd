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
	button.button_down.connect(UiPress._squash.bind(button, true))
	button.button_up.connect(UiPress._squash.bind(button, false))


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
	button.pivot_offset = button.size * 0.5
	var target: float = cfg.button_press_scale if down else 1.0
	var tween: Tween = button.create_tween()
	tween.tween_property(button, "scale", Vector2(target, target), maxf(seconds, 0.001))
	button.set_meta(META, tween)
