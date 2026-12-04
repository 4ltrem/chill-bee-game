extends "res://tests/test_previews.gd"

# Quinn: 0.3.2 item 9 (Habitat Health you can see), written from game/specs/0.3.2-tests-and-quick-buy.md item 9 before the code.
# Node names: HabitatPill, HabitatIcon (the glyph), HabitatTrack, HabitatFill, HabitatCountLabel, SettingsButton, SkipIcon, MoneyLabel, PatchSlots.
# Numbers come from the config: habitat_health_start, habitat_health_per_patch, habitat_thriving; the screen from ProjectSettings.


## The label text the spec names: "health/thriving".
func _hb_want(health: int) -> String:
	return "%d/%d" % [health, int(cv("habitat_thriving"))]


## 0.3.5 item 8: "the Habitat bar tweens to its new value over `habitat_bar_tween_seconds` (0.4; info cue)" replaces the jump, so the
## drawn fill is read after the tween: wait that long in game time (scales with --time-scale), plus a margin, then check.
func _hb_settle(m: Node) -> void:
	var fill: Control = _nn(m, "HabitatFill") as Control
	var track: Control = _nn(m, "HabitatTrack") as Control
	var e: Node = _eco()
	if fill == null or track == null:
		return
	var want: float = track.size.x * minf(float(int(e.get("habitat_health"))) / float(int(cv("habitat_thriving"))), 1.0)
	await _until(func() -> bool: return absf(fill.size.x - want) <= 1.0, float(cv("habitat_bar_tween_seconds")) + 0.5)


## The fill's width share must equal min(health / thriving, 1) of the track (+-1 px); `step` names the moment.
func _hb_check(m: Node, step: String) -> void:
	var e: Node = _eco()
	var pill: Control = _nn(m, "HabitatPill") as Control
	var track: Control = _nn(m, "HabitatTrack") as Control
	var fill: Control = _nn(m, "HabitatFill") as Control
	var lab: Label = _nn(m, "HabitatCountLabel") as Label
	if pill == null or track == null or fill == null or lab == null:
		return
	var h: int = int(e.get("habitat_health"))
	eq(lab.text, _hb_want(h), "%s: HabitatCountLabel reads health/thriving" % step)
	var share: float = minf(float(h) / float(int(cv("habitat_thriving"))), 1.0)
	var want: float = track.size.x * share
	ck(absf(fill.size.x - want) <= 1.0, "%s: HabitatFill width %.1f is health/thriving (%.3f) of the track %.1f (want %.1f +-1 px)" % [step, fill.size.x, share, track.size.x, want])
	ck(fill.get_global_rect().position.x >= track.get_global_rect().position.x - 1.0, "%s: the fill starts at the track's left" % step)
	ck(track.is_visible_in_tree() and lab.is_visible_in_tree(), "%s: the track and its label show" % step)


## Label and fill at start, after "+1 patch (free)" (a real tap on the Dev button) and at thriving (full, and still full past it); twice from a new farm.
# goal T9.1
func t_habitat_bar_label_and_fill_follow_health_at_start_patch_thriving_twice() -> void:
	_set_dev_mode(true)
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	var bs: Dictionary = await _cc_buttons(m)
	var thr: int = int(cv("habitat_thriving"))
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		eq(int(e.get("habitat_health")), int(cv("habitat_health_start")), "%s step start: Health is habitat_health_start" % L)
		await _hb_settle(m)
		_hb_check(m, "%s step start" % L)
		if bs.has("+1 patch (free)"):
			await _cc_press(bs["+1 patch (free)"])
		else:
			ck(false, "%s step patch: the Dev panel has '+1 patch (free)'" % L)
		await _frames(2)
		eq(int(e.get("habitat_health")), int(cv("habitat_health_start")) + int(cv("habitat_health_per_patch")), "%s step patch: Health is up by habitat_health_per_patch" % L)
		await _hb_settle(m)
		_hb_check(m, "%s step patch" % L)
		e.call("add_habitat", thr)
		await _frames(2)
		await _hb_settle(m)
		_hb_check(m, "%s step thriving" % L)
		var track: Control = _nn(m, "HabitatTrack") as Control
		var fill: Control = _nn(m, "HabitatFill") as Control
		if track != null and fill != null:
			ck(absf(fill.size.x - track.size.x) <= 1.0, "%s step thriving: the fill is full (fill %.1f, track %.1f)" % [L, fill.size.x, track.size.x])
		e.call("add_habitat", thr)
		await _frames(2)
		await _hb_settle(m)
		_hb_check(m, "%s step past thriving" % L)
		if track != null and fill != null:
			ck(fill.size.x <= track.size.x + 1.0, "%s step past thriving: the fill never overflows the track" % L)
	e.call("reset")
	_fin()


## The glyph is petals around a centre, not the old single circle: HabitatIcon has several parts at different places, left of the track.
# goal T9.1
func t_habitat_glyph_is_petals_around_a_centre_not_one_circle() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	await _frames(3)
	var icon: Control = _nn(m, "HabitatIcon") as Control
	var track: Control = _nn(m, "HabitatTrack") as Control
	if icon == null or track == null:
		_fin()
		return
	var parts: Array[Control] = []
	for c in icon.get_children():
		if c is Control:
			parts.append(c as Control)
	ck(parts.size() >= 3, "step parts: the glyph is built from several primitives (petals and a centre), got %d" % parts.size())
	var seen: Dictionary = {}
	for p in parts:
		seen[str(p.get_global_rect().get_center().snapped(Vector2(0.5, 0.5)))] = true
	ck(seen.size() >= 2, "step spread: the parts are at different places around a centre, got %d distinct centres" % seen.size())
	ck(icon.is_visible_in_tree(), "step shown: the glyph shows")
	ck(icon.get_global_rect().get_center().x < track.get_global_rect().get_center().x, "step order: the glyph sits at the left of the track")
	_fin()


## The wider pill clears the gear, the skip icon and the money at the project's portrait size, with the longest text ("thriving/thriving") on it.
# goal T9.1
func t_habitat_bar_pill_clears_gear_skip_icon_and_money_at_720_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	var vp: Rect2 = Rect2(Vector2.ZERO, Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")), float(ProjectSettings.get_setting("display/window/size/viewport_height"))))
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		var pill: Control = _nn(m, "HabitatPill") as Control
		if pill == null:
			break
		for stage in ["start", "thriving"]:
			if stage == "thriving":
				e.call("add_habitat", int(cv("habitat_thriving")))
				await _frames(3)
			var pr: Rect2 = pill.get_global_rect()
			ck(pill.is_visible_in_tree(), "%s step %s: the pill shows on the farm view" % [L, stage])
			ck(vp.encloses(pr), "%s step %s: the pill %s lies inside the screen %s" % [L, stage, str(pr), str(vp)])
			for nm in ["SettingsButton", "SkipIcon", "MoneyLabel"]:
				var c: Control = _nn(m, nm) as Control
				if c != null and c.is_visible_in_tree():
					ck(not pr.intersects(c.get_global_rect()), "%s step %s: the pill %s clears %s %s" % [L, stage, str(pr), nm, str(c.get_global_rect())])
	e.call("reset")
	_fin()
