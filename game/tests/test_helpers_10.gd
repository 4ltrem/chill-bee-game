extends "res://tests/test_habitat_bar.gd"

# Quinn: shared steps of the 0.3.2 item 5 attack tests (game/specs/0.3.2-tests-and-quick-buy.md item 5), written before the code, from the spec's node names only:
# ShopButton/ShopPanel/ShopCloseButton, SettingsButton/SettingsPanel/SettingsCloseButton, JournalButton/JournalPanel/JournalCloseButton, ToolsButton, SkipIcon,
# ForkIcon (Harvest), CentrifugeIcon (Spin), SellIcon, SummaryOkButton, BackButton, QuickBuy, QuickBuyButton. Every press is a real mouse event in the viewport.
# The screen is 720 x 1280 (_portrait); show_hint is set before the scene is made; every number comes from the config.

const ADV_PANELS: Array = [   # [the icon that opens it, the panel, its Close button]
	["ShopButton", "ShopPanel", "ShopCloseButton"],
	["SettingsButton", "SettingsPanel", "SettingsCloseButton"],
	["JournalButton", "JournalPanel", "JournalCloseButton"],
]


## The farm view at 720 x 1280 in English with shop_layout 1, bottom_slot 1 and show_hint `hint`.
func _adv_farm(hint: bool) -> Node:
	_set_cfg("show_hint", hint)
	return await _qb_farm()


## Two presses on the centre of `c`: both inside one frame (same_frame) or one per frame. Then a few frames for the reaction.
func _adv_pair(c: Control, same_frame: bool) -> void:
	var at: Vector2 = c.get_global_rect().get_center()
	if same_frame:
		fi.mouse_move_free(at)
		for i in 2:
			fi.mouse_button(at, true)
			fi.mouse_button(at, false)
		await _frames(3)
	else:
		await fi.tap_at(at)
		await fi.tap_at(at)
		await _frames(3)


## The app goes to the background and comes back (Android/iOS notifications, sent to every node).
func _adv_app_pause() -> void:
	root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)


func _adv_app_resume() -> void:
	root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)


## Names of the Shop, Settings and Journal panels showing now.
func _adv_open_panels(m: Node) -> Array:
	var out: Array = []
	for t in ADV_PANELS:
		var p: Control = m.find_child(t[1], true, false) as Control
		if p != null and p.is_visible_in_tree():
			out.append(t[1])
	return out


## At most one panel open, and the quick-buy bar never over an open one.
func _adv_panel_problems(m: Node, label: String) -> Array:
	var out: Array = []
	var open: Array = _adv_open_panels(m)
	if open.size() > 1:
		out.append("%s: %d panels open at once %s" % [label, open.size(), str(open)])
	if not open.is_empty() and _qb_shown(m):
		out.append("%s: the quick-buy bar shows over the open %s" % [label, str(open)])
	return out


## The camera sits at the pose the game's own state names: second stop, first zoom, or the farm view (any size above the second stop's).
func _adv_pose_problems(m: Node, label: String) -> Array:
	var size: float = _cam().size
	if bool(m.call("at_second_stop")):
		if absf(size - float(cv("pan_zoom_size"))) > 0.05:
			return ["%s: at_second_stop but the camera size is %.3f (want %s)" % [label, size, str(cv("pan_zoom_size"))]]
	elif int(m.get("zoom")) != 0:
		if absf(size - float(cv("zoom_size"))) > 0.05:
			return ["%s: the first zoom is open but the camera size is %.3f (want %s)" % [label, size, str(cv("zoom_size"))]]
	elif size <= float(cv("pan_zoom_size")) + 0.5:
		return ["%s: the farm view but the camera size is %.3f (stuck near the zoom)" % [label, size]]
	return []


## Let every camera move and slide finish.
func _adv_settle() -> void:
	await _wait(_zoom_settle() + float(cv("zoom_seconds")) + float(cv("camera_pan_seconds")))


## A real tap on Back (first zoom or second stop), then the camera settles on the farm view.
func _adv_back_to_farm(m: Node, p: Dictionary) -> void:
	await fi.tap_at((p["BackButton"] as Control).get_global_rect().get_center())
	await _until(func() -> bool: return int(m.get("zoom")) == 0 and not bool(m.call("at_second_stop")), float(cv("zoom_seconds")) + float(cv("camera_pan_seconds")) + 4.0)
	await _adv_settle()


## Real taps in free space until the crank has done (state leaves CRANKING) or `limit` taps; true when it left CRANKING.
func _adv_crank_out(m: Node, cen: Node, limit: int = 400) -> bool:
	var cranking: int = _st(cen, "CRANKING")
	var sent: int = 0
	while int(cen.get("state")) == cranking and sent < limit:
		await fi.tap_at(fi.free_spot(m))
		await _wait(_tap_gap())
		sent += 1
	return int(cen.get("state")) != cranking


## Seconds that bottling the bucket's jars (and the flights) can take.
func _adv_bottle_limit(cen: Node) -> float:
	return float(cv("bottling_seconds_per_jar")) * (float(cen.get("jars")) + 4.0) + float(cv("cell_fly_seconds")) + _zoom_settle() + 5.0
