extends "res://tests/test_sale.gd"

# Quinn: shared steps of the 0.3.5 item 8 tests (patch petals and the Habitat bar tween), written from game/specs/0.3.5-juice-pass.md.
# Spec names used: Economy.habitat_health and its habitat_changed signal, PatchSlots (planted_count), HabitatPill / HabitatTrack / HabitatFill /
# HabitatIcon, SkipIcon, the Dev button "+1 patch (free)", the Shop row Row_plant_patch, petals as small PlaneMesh nodes in a petal material,
# config patch_petal_count, patch_grow_seconds, habitat_bar_tween_seconds, habitat_health_per_patch, habitat_thriving.
# Every number is read from the config; planting goes through real input (Shop Buy tap, SkipIcon tap) or the Dev button's `pressed`.


## Every MeshInstance3D under main whose mesh is a PlaneMesh: instance id -> its material's resource path ("" with none).
func _pj_planes(m: Node) -> Dictionary:
	var out: Dictionary = {}
	# Juice draws its bursts as CPUParticles3D whose mesh is the particle shape (spec: "small PlaneMesh"): one petal per particle of `amount`
	for n in m.get_tree().root.find_children("*", "CPUParticles3D", true, false):
		var em: CPUParticles3D = n as CPUParticles3D
		if em.emitting and em.mesh is PlaneMesh:
			var mat: Material = em.material_override
			for i in em.amount:
				out["%d_%d" % [em.get_instance_id(), i]] = mat.resource_path if mat != null else ""
	return out


## One planting through `how` ("dev": the Dev button "+1 patch (free)", "shop": a real tap on the plant row's Buy, "skip": a real tap on SkipIcon),
## recording from just before it until max(tween, grow) + 1 s after: the new PlaneMesh nodes (id -> material path) with the game microseconds the
## first one showed, the Economy Health read at the habitat_changed signal and the bar's fill width then, and per frame since that signal
## [seconds, fill width, icon scale, icon position, icon rotation]. {"ok","added","h0","h_at","fill_old","fill_at","fill_want","samples","petals",
## "first_petal_us","change_us","pill_shown","icon_rest"}.
func _pj_pass(m: Node, how: String) -> Dictionary:
	var rec: Dictionary = {"ok": false, "added": 0, "h0": 0, "h_at": -1, "fill_old": 0.0, "fill_at": -1.0, "fill_want": 0.0, "samples": [], "petals": {},
		"first_petal_us": -1, "change_us": -1, "pill_shown": false, "icon_rest": []}
	var e: Node = _eco()
	var slots: Node = _nn(m, "PatchSlots")
	var pill: Control = _nn(m, "HabitatPill") as Control
	var track: Control = _nn(m, "HabitatTrack") as Control
	var fill: Control = _nn(m, "HabitatFill") as Control
	var icon: Control = _nn(m, "HabitatIcon") as Control
	if slots == null or pill == null or track == null or fill == null or icon == null:
		return rec
	rec["h0"] = int(e.get("habitat_health"))
	rec["fill_old"] = fill.size.x
	rec["icon_rest"] = [icon.scale, icon.position, icon.rotation]
	var before: int = int(slots.call("planted_count"))
	var base: Dictionary = _pj_planes(m)
	var on_change: Callable = func(_h: int) -> void:
		if int(rec["change_us"]) < 0:
			rec["change_us"] = _gus()
			rec["h_at"] = int(e.get("habitat_health"))
			rec["fill_at"] = fill.size.x
	e.connect("habitat_changed", on_change)
	var cb: Callable = func() -> void:
		var now: int = _gus()
		var planes: Dictionary = _pj_planes(m)
		for id in planes:
			if not base.has(id) and not (rec["petals"] as Dictionary).has(id):
				(rec["petals"] as Dictionary)[id] = planes[id]
				if int(rec["first_petal_us"]) < 0:
					rec["first_petal_us"] = now
		if int(rec["change_us"]) >= 0:
			(rec["samples"] as Array).append([float(now - int(rec["change_us"])) / 1.0e6, fill.size.x, icon.scale, icon.position, icon.rotation])
	process_frame.connect(cb)
	var done: bool = false
	if how == "dev":
		var b: Button = _cb_dev_button(m, "+1 patch (free)")
		if b != null:
			b.pressed.emit()
			done = true
	elif how == "shop":
		if await _pt_open_shop(m):
			done = await _cb_buy_patch_in_shop(m)
	elif how == "skip":
		var s: Control = _nn(m, "SkipIcon") as Control
		if s != null and s.is_visible_in_tree():
			await fi.tap_at(s.get_global_rect().get_center())
			done = true
	await _wait(maxf(float(cv("habitat_bar_tween_seconds")), float(cv("patch_grow_seconds"))) + 1.0)
	process_frame.disconnect(cb)
	e.disconnect("habitat_changed", on_change)
	if how == "shop":
		await _pt_close_shop(m)
	rec["added"] = int(slots.call("planted_count")) - before
	rec["fill_want"] = track.size.x * minf(float(int(e.get("habitat_health"))) / float(int(cv("habitat_thriving"))), 1.0)
	rec["pill_shown"] = pill.is_visible_in_tree() and pill.modulate.a > 0.05
	rec["ok"] = done
	return rec


## The first sample at or after `t` seconds since the change: [seconds, fill, ...] ([] with none).
func _pj_at(rec: Dictionary, t: float) -> Array:
	for s in rec["samples"]:
		if float((s as Array)[0]) >= t:
			return s
	return []


## The seconds since the change at which the fill is first within half a pixel of its final value (-1 with none).
func _pj_reach(rec: Dictionary) -> float:
	for s in rec["samples"]:
		if absf(float((s as Array)[1]) - float(rec["fill_want"])) <= 0.5:
			return float((s as Array)[0])
	return -1.0


## The checks every planting of 0.3.5 item 8 shares; `L` names the run and `how` the way it was planted; `one` is one frame in game seconds.
func _pj_assert(r: Dictionary, L: String, one: float) -> void:
	var per: int = int(cv("habitat_health_per_patch"))
	var tween: float = float(cv("habitat_bar_tween_seconds"))
	var added: int = int(r["added"])
	ck(bool(r["ok"]), "%s step plant: the planting input was made" % L)
	ck(added >= 1, "%s step plant: at least one patch was planted (added %d)" % [L, added])
	# Economy's Health changed at once; the drawn bar has not jumped with it
	eq(int(r["h_at"]), int(r["h0"]) + per * added, "%s step health: Economy's Health is already new when the bar is told (habitat_health_per_patch x patches)" % L)
	ck(float(r["fill_want"]) - float(r["fill_old"]) >= 4.0, "%s step bar: the fill has room to move (%.1f -> %.1f px), else the tween proves nothing" % [L, float(r["fill_old"]), float(r["fill_want"])])
	ck(float(r["fill_at"]) <= float(r["fill_old"]) + 0.5, "%s step bar: the fill has not jumped when Health changes (%.1f, was %.1f)" % [L, float(r["fill_at"]), float(r["fill_old"])])
	var q: Array = _pj_at(r, tween * 0.25)
	if q.size() > 0:
		ck(float(q[1]) > float(r["fill_old"]) + 0.05 and float(q[1]) < float(r["fill_want"]) - 0.25, "%s step tween: a quarter of the way (%.2f s) the fill (%.1f) is between old %.1f and new %.1f" % [L, float(q[0]), float(q[1]), float(r["fill_old"]), float(r["fill_want"])])
	else:
		ck(false, "%s step tween: no sample a quarter of the way through" % L)
	var h: Array = _pj_at(r, tween * 0.5)
	if h.size() > 0:
		ck(float(h[1]) < float(r["fill_want"]) - 0.1, "%s step tween: half way (%.2f s) the fill (%.1f) is not at the new value %.1f yet" % [L, float(h[0]), float(h[1]), float(r["fill_want"])])
	var reach: float = _pj_reach(r)
	ck(reach >= 0.0, "%s step tween: the fill reaches the new value" % L)
	near(reach, tween, 0.1 + one, "%s step tween: the fill reaches the new value habitat_bar_tween_seconds after Health changed (+-0.1 s)" % L)
	var last: Array = (r["samples"] as Array)[-1] if (r["samples"] as Array).size() > 0 else []
	ck(last.size() > 0 and absf(float(last[1]) - float(r["fill_want"])) <= 0.5, "%s step settled: the fill stays at the new value" % L)
	ck(bool(r["pill_shown"]), "%s step seen: the Habitat pill is visible in the tree while it tweens" % L)
	# petals
	var petals: Dictionary = r["petals"]
	eq(petals.size(), int(cv("patch_petal_count")) * added, "%s step petals: patch_petal_count PlaneMesh petals per planted patch appeared" % L)
	for id in petals:
		ck(str(petals[id]).contains("petal"), "%s step petals: a petal uses a petal material (got '%s')" % [L, str(petals[id])])
	if int(r["first_petal_us"]) >= 0 and int(r["change_us"]) >= 0:
		var dt: float = float(int(r["first_petal_us"]) - int(r["change_us"])) / 1.0e6
		ck(dt <= float(cv("patch_grow_seconds")) and dt >= -2.0 * one, "%s step petals: the first petal shows as the patch grows in (%.2f s from the change, grow %.2f s)" % [L, dt, float(cv("patch_grow_seconds"))])
	else:
		ck(false, "%s step petals: no petal was seen" % L)
