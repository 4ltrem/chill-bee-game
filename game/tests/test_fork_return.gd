extends "res://tests/test_journal.gd"

# Quinn: 0.2 item 10 (the fork goes back into the Harvest icon), written from game/specs/0.2-first-automation.md (item 10) and
# game/specs/0.2-node-handoff.md, not from the code. Expected numbers are read from the config (fork_return_seconds, button_screen_margin).
# Black box: real mouse events in window pixels; the prop is the node named UncapFork; the icon is ForkIcon; the zoom ended is main.zoom == 0.


## One run in an open zoom (frames raised, Harvest tapped): a released drag hides the fork; then one held press over every cell of the
## last frame; sample every frame until the zoom ends and the fork hides; then release. Returns the measurements.
func _fork_return_run(m: Node, p: Dictionary, tr: Dictionary, fork: Node3D, label: String) -> Dictionary:
	var out: Dictionary = {}
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var hc: Node = m.find_child("Honeycomb", true, false)
	# step 1: a drag that is released, wherever it ends, leaves no fork on screen
	var rows: Array = fi.rows(hc, cam)
	await fi.drag_row(rows[0])
	# 0.3.3 item 13: on a release the fork flies back into the circle over fork_return_seconds, then hides (game time, any --time-scale)
	await _until(func() -> bool: return not fork.visible, float(cv("fork_return_seconds")) + 0.5)
	out["hidden_after_release"] = not fork.visible
	ck(bool(out["hidden_after_release"]), "%s: after a released drag the fork prop is hidden" % label)
	# step 2: the press stays held while the last frame ends
	var held: Dictionary = await _drag_last_frame_held(m, p, tr)
	ck(bool(held["ok"]), "%s: every frame was uncapped by real drags and the last one by a press that is still held" % label)
	var zoom_ended: int = -1
	var hidden_at: int = -1
	var shown_at_end: bool = false
	var last_pt: Vector2 = Vector2(-1.0e6, -1.0e6)
	var end_pt: Vector2 = Vector2(-1.0e6, -1.0e6)
	var secs: float = float(cv("fork_return_seconds"))
	var t0: int = _gms()
	var deadline: float = float(cv("zoom_seconds")) + _zoom_settle() + 8.0 + secs
	while float(_gms() - t0) < deadline * 1000.0:
		await process_frame
		var now: int = _gms()
		var ended: bool = int(m.get("zoom")) == 0
		if ended and zoom_ended < 0:
			zoom_ended = now
			shown_at_end = fork.visible
			end_pt = cam.unproject_position(fork.global_position)
		if fork.visible:
			last_pt = cam.unproject_position(fork.global_position)
		if zoom_ended >= 0 and not fork.visible:
			hidden_at = now
			# the last frame shown is a frame (a --time-scale step) short of the end of an ease-in flight: the prop stays where the flight
			# ended, so that spot is "where it was last shown"
			last_pt = cam.unproject_position(fork.global_position)
			break
	out["zoom_ended"] = zoom_ended >= 0
	out["shown_at_end"] = shown_at_end
	out["hidden_in_time"] = hidden_at >= 0 and float(hidden_at - zoom_ended) <= (secs + 0.1) * 1000.0
	var icon: Control = p["ForkIcon"] as Control
	var icon_c: Vector2 = icon.get_global_rect().get_center()
	var margin: float = float(cv("button_screen_margin"))
	out["near_icon"] = last_pt.distance_to(icon_c) <= margin
	ck(zoom_ended >= 0, "%s: the zoom ended (zoom NONE) with the press still held" % label)
	ck(shown_at_end, "%s: the fork prop is still on screen when the zoom ends (it flies into the icon)" % label)
	ck(bool(out["hidden_in_time"]), "%s: the fork prop is hidden within fork_return_seconds (%.2f) + 0.1 s of the zoom ending (took %s ms)" % [label, secs, str(hidden_at - zoom_ended) if hidden_at >= 0 else "never"])
	ck(bool(out["near_icon"]), "%s: the fork's last shown screen point %s is within button_screen_margin (%.0f px) of the Harvest icon's centre %s | diag: hidden %s ms after zoom end (cap %.0f ms), fork_return_seconds %.2f, icon visible %s, icon rect %s, fork scale %s, fork screen pt now %s, zoom %s, fork screen pt at zoom end %s, cam pos %s" % [label, str(last_pt), margin, str(icon_c), str(hidden_at - zoom_ended) if hidden_at >= 0 else "never", (secs + 0.1) * 1000.0, secs, str(icon.is_visible_in_tree()), str(icon.get_global_rect()), str(fork.scale), str(cam.unproject_position(fork.global_position)), str(m.get("zoom")), str(end_pt), str(cam.global_position)])
	# step 3: releasing the press afterwards leaves it hidden and the prop at its normal scale
	fi.mouse_button(held["hold"], false)
	await _frames(3)
	out["hidden_after_hold_release"] = not fork.visible
	ck(bool(out["hidden_after_hold_release"]), "%s: after the held press is released the fork prop stays hidden" % label)
	return out


## Held press at the last frame's end, twice in one session: the fork goes back into the Harvest icon, hides in time, comes back at its
## normal size for the second run, and the second run matches the first. Exits mid-drag (Back, app pause) are open questions.
# goal T10.1
func t_fork_returns_to_icon_twice() -> void:
	_portrait()
	var z: Dictionary = await _zoom_open_main()
	if z.is_empty():
		_fin()
		return
	var m: Node = z["m"]
	var p: Dictionary = z["p"]
	var tr: Dictionary = z["tr"]
	var fork: Node3D = m.find_child("UncapFork", true, false) as Node3D
	ck(fork != null, "FarmWorld/UncapFork exists (handoff)")
	if fork == null:
		_fin()
		return
	var scale0: Vector3 = fork.scale
	var runs: Array = []
	for n in 2:
		var label: String = "run %d" % (n + 1)
		var r: Dictionary = await _fork_return_run(m, p, tr, fork, label)
		eq(fork.scale, scale0, "%s: once hidden the fork prop is back at its normal scale" % label)
		runs.append(r)
		if n == 0:
			await _wait(_zoom_settle() + 0.3)
			tr["risen"] = -1
			_full_hive_frozen(p["Hive"])
			await _frames(3)
			var raised: bool = await _open_zoom(m, p, tr)
			ck(raised, "Harvest again for run 2: a frame rises")
			await _wait(_zoom_settle())
	eq(runs[1], runs[0], "twice: the second run hides and returns the fork as the first run did")
	_eco().call("reset")
	_fin()


# ---------------------------------------------------------------- 0.3.3 item 13 (spec game/specs/0.3.3-playtest-fixes.md, item 13)
# The fork comes out of the Harvest circle and goes back into it. Black box: real mouse events; the prop is UncapFork, the circle ForkIcon;
# every number is read from the config (fork_return_seconds, button_screen_margin) or ProjectSettings.

const _FO_ARRIVE_PX: float = 1.0   # "has reached the drag point": the fork's screen point is within this many px of where it ends
const _FO_TOL: float = 0.05        # the spec's tolerance on fork_return_seconds


## ForkIcon in the first zoom: visible, on screen, and clear of every other visible control the spec names.
func _fo_placement(m: Node, p: Dictionary, label: String) -> void:
	var vp: Rect2 = _vp()
	eq(vp.size, Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")), float(ProjectSettings.get_setting("display/window/size/viewport_height"))), "%s step placement: the viewport is the project's portrait size" % label)
	var icon: Control = p["ForkIcon"] as Control
	ck(icon.is_visible_in_tree(), "%s step placement: ForkIcon is visible in the first zoom" % label)
	ck(vp.encloses(icon.get_global_rect()), "%s step placement: ForkIcon is on screen %s" % [label, str(icon.get_global_rect())])
	var checked: int = 0
	for nm in ["BackButton", "CentrifugeIcon", "ShopButton", "ToolsButton", "HiveCountLabel", "HintBubble"]:
		var c: Control = _node(m, nm) as Control
		if c == null or not c.is_visible_in_tree():
			continue
		checked += 1
		ck(not icon.get_global_rect().intersects(c.get_global_rect()), "%s step placement: ForkIcon %s clears %s %s" % [label, str(icon.get_global_rect()), nm, str(c.get_global_rect())])
	ck((p["BackButton"] as Control).is_visible_in_tree() and checked >= 1, "%s step placement: BackButton was among the controls checked" % label)


## Free a Main the test is done with (the earlier first Main's icons would nudge the next Main's; same as _pt_drop in test_helpers_6.gd, which is later in the chain).
func _fo_drop(m: Node) -> void:
	if m != null and is_instance_valid(m):
		if m.is_inside_tree():
			m.get_parent().remove_child(m)
		_to_free.erase(m)
		m.free()


## Drag rows of the risen frame (the box aimed over the cells) whose first and last point are not under a Control that takes the press.
func _fo_free_rows(m: Node, hc: Node, cam: Camera3D) -> Array:
	var out: Array = []
	for r in fi.rows(hc, cam):
		var row: Array = fi.aimed(r)
		if not fi.blocked(m, row[0]) and not fi.blocked(m, row[row.size() - 1]):
			out.append(row)
	return out


## Sample every rendered frame for `seconds` of game time from now: time since the call, the fork's screen point, visible, scale.x, Capped total.
func _fo_sample(fork: Node3D, hive: Node, seconds: float, stop_when_hidden: bool = false) -> Array:
	var out: Array = []
	var t0: int = _gus()
	while float(_gus() - t0) / 1.0e6 < seconds:
		await process_frame
		var vis: bool = fork.visible
		out.append({"t": float(_gus() - t0) / 1.0e6, "pt": _cam().unproject_position(fork.global_position), "vis": vis, "sx": fork.scale.x, "cap": fi.capped_total(hive, _frames_n())})
		if stop_when_hidden and not vis:
			break
	return out


## Index of the first sample within _FO_ARRIVE_PX of `fin`, -1 if none.
func _fo_arrived_at(s: Array, fin: Vector2) -> int:
	for i in s.size():
		if (s[i]["pt"] as Vector2).distance_to(fin) <= _FO_ARRIVE_PX:
			return i
	return -1


## True when the samples' screen distance to `to` never grows by more than 0.5 px from one frame to the next.
func _fo_closing(s: Array, to: Vector2) -> bool:
	for i in range(1, s.size()):
		if (s[i]["pt"] as Vector2).distance_to(to) > (s[i - 1]["pt"] as Vector2).distance_to(to) + 0.5:
			return false
	return true


## One run in the open zoom: placement, a real press (fork out of the circle), the drag uncaps, a real release (fork back in the circle),
## then a press during a return. Returns booleans only, so the second run can be compared with the first. `n` picks this run's rows.
func _fo_run(m: Node, p: Dictionary, n: int, label: String) -> Dictionary:
	var out: Dictionary = {}
	var cam: Camera3D = _cam()
	var hc: Node = m.find_child("Honeycomb", true, false)
	var fork: Node3D = m.find_child("UncapFork", true, false) as Node3D
	var icon: Control = p["ForkIcon"] as Control
	var hive: Node = p["Hive"]
	var secs: float = float(cv("fork_return_seconds"))
	var margin: float = float(cv("button_screen_margin"))
	await fi.wait_fork_hidden()
	var scale0: Vector3 = fork.scale
	out["hidden_at_start"] = not fork.visible
	ck(bool(out["hidden_at_start"]), "%s step start: the fork prop is hidden before a press" % label)
	_fo_placement(m, p, label)
	var free: Array = _fo_free_rows(m, hc, cam)
	ck(free.size() >= 2 * (n + 1), "%s step start: the risen frame has %d drag rows clear of the controls (%d)" % [label, 2 * (n + 1), free.size()])
	if free.size() < 2 * (n + 1):
		return out
	var row_a: Array = free[2 * n]
	var row_b: Array = free[2 * n + 1]
	# step press: the fork grows out of the circle's centre and reaches the drag point after fork_return_seconds; nothing uncaps on the way
	var c0: Vector2 = icon.get_global_rect().get_center()
	var cap0: int = fi.capped_total(hive, _frames_n())
	var first: Vector2 = row_a[0]
	fi.mouse_button(first, true)
	var s1: Array = await _fo_sample(fork, hive, secs + 0.3)
	var fin: Vector2 = s1[s1.size() - 1]["pt"]
	var i_arr: int = _fo_arrived_at(s1, fin)
	var t_arr: float = float(s1[i_arr]["t"]) if i_arr >= 0 else -1.0
	out["starts_at_icon"] = bool(s1[0]["vis"]) and (s1[0]["pt"] as Vector2).distance_to(c0) <= margin + 0.2 * c0.distance_to(fin)
	ck(bool(out["starts_at_icon"]), "%s step press: the fork shows at the circle's centre %s (first frame at %s, drag point %s)" % [label, str(c0), str(s1[0]["pt"]), str(fin)])
	out["grows"] = float(s1[0]["sx"]) < scale0.x and absf(float(s1[s1.size() - 1]["sx"]) - scale0.x) <= 0.001
	ck(bool(out["grows"]), "%s step press: the fork grows out of the circle to its normal size (%.4f -> %.4f, normal %.4f)" % [label, float(s1[0]["sx"]), float(s1[s1.size() - 1]["sx"]), scale0.x])
	out["arrive_in_time"] = i_arr >= 0 and absf(t_arr - secs) <= _FO_TOL
	ck(bool(out["arrive_in_time"]), "%s step press: it reaches the drag point after fork_return_seconds %.2f +- %.2f s (took %.3f s)" % [label, secs, _FO_TOL, t_arr])
	out["travels"] = _fo_closing(s1, fin)
	ck(bool(out["travels"]), "%s step press: it travels toward the drag point without turning back" % label)
	var early_uncap: bool = false
	for i in maxi(i_arr, 0):
		if int(s1[i]["cap"]) != cap0:
			early_uncap = true
	out["no_uncap_before_arrival"] = not early_uncap and i_arr >= 0
	ck(bool(out["no_uncap_before_arrival"]), "%s step press: no cell uncapped before the fork arrived" % label)
	out["at_drag_point"] = fin.distance_to(first) <= margin
	ck(bool(out["at_drag_point"]), "%s step press: the fork ends at the drag point %s (within button_screen_margin %.0f px of it; at %s)" % [label, str(first), margin, str(fin)])
	# step drag: once there it follows the drag and uncaps as today
	var last: Vector2 = row_a[row_a.size() - 1]
	var steps: int = maxi(row_a.size() * 3, 4)
	for st in range(1, steps + 1):
		fi.mouse_move(first.lerp(last, float(st) / float(steps)))
		await process_frame
	out["uncaps_after_arrival"] = fi.capped_total(hive, _frames_n()) < cap0
	ck(bool(out["uncaps_after_arrival"]), "%s step drag: cells uncap once the fork has arrived (%d Capped before, %d after)" % [label, cap0, fi.capped_total(hive, _frames_n())])
	# step release: wherever it lands the fork flies back to the circle's centre and shrinks into it over fork_return_seconds, then hides
	var c1: Vector2 = icon.get_global_rect().get_center()
	fi.mouse_button(last, false)
	var s2: Array = await _fo_sample(fork, hive, secs + 0.5, true)
	var done2: Dictionary = s2[s2.size() - 1]
	out["hides_in_time"] = not bool(done2["vis"]) and absf(float(done2["t"]) - secs) <= _FO_TOL
	ck(bool(out["hides_in_time"]), "%s step release: the fork hides fork_return_seconds %.2f +- %.2f s after the release (took %.3f s, visible %s) diag: %d samples, first t %.3f vis %s sx %.4f, last sx %.4f, time_scale %.2f, release at %s, c1 %s, last pt %s" % [label, secs, _FO_TOL, float(done2["t"]), str(done2["vis"]), s2.size(), float(s2[0]["t"]), str(s2[0]["vis"]), float(s2[0]["sx"]), float(done2["sx"]), Engine.time_scale, str(last), str(c1), str(done2["pt"])])
	if not bool(out["hides_in_time"]):   # diag for the next check: when the shrink began, the frame count, the frame rate cap
		var t_shrink: float = -1.0
		for smp in s2:
			if float(smp["sx"]) < float(s2[0]["sx"]) - 0.0005:
				t_shrink = float(smp["t"])
				break
		print("DIAG %s release: first shrink at t %.3f, hide at t %.3f, %d frames, s2[0] sx %.4f vs normal %.4f, max_fps %d, physics_ticks %d" % [label, t_shrink, float(done2["t"]), s2.size(), float(s2[0]["sx"]), scale0.x, Engine.max_fps, Engine.physics_ticks_per_second])
	var mid: Dictionary = {}
	for smp in s2:
		if float(smp["t"]) >= secs * 0.5:
			mid = smp
			break
	out["shrinks_mid_return"] = not mid.is_empty() and bool(mid["vis"]) and float(mid["sx"]) < scale0.x
	ck(bool(out["shrinks_mid_return"]), "%s step release: half-way back it is still shown and smaller than its normal size" % label)
	out["flies_to_icon"] = _fo_closing(s2, c1) and _cam().unproject_position(fork.global_position).distance_to(c1) <= margin
	ck(bool(out["flies_to_icon"]), "%s step release: it flies to the circle's centre %s and ends within button_screen_margin %.0f px of it (at %s)" % [label, str(c1), margin, str(_cam().unproject_position(fork.global_position))])
	eq(fork.scale, scale0, "%s step release: once hidden the fork prop is back at its normal scale" % label)
	# step press during a return: it starts out again from where it is (not from the circle, not at the drag point) and arrives, no uncap on the way
	# the drag above can empty the frame: wait (bounded) until the next frame has risen, or the press lands while the comb is inactive
	var t_w: int = _gus()
	while m.zoom != m.Zoom.WORKING and float(_gus() - t_w) / 1.0e6 < 5.0:
		await process_frame
	var b0: Vector2 = row_b[0]
	fi.mouse_button(b0, true)
	await _fo_sample(fork, hive, secs + 0.3)
	fi.mouse_button(b0, false)
	var s3: Array = await _fo_sample(fork, hive, secs * 0.4)
	var at_mid: Vector2 = s3[s3.size() - 1]["pt"]
	out["returning_at_press"] = bool(s3[s3.size() - 1]["vis"])
	ck(bool(out["returning_at_press"]), "%s step restart: the fork is still on its way back when the second press comes" % label)
	var b_last: Vector2 = row_b[row_b.size() - 1]
	var cap1: int = fi.capped_total(hive, _frames_n())
	fi.mouse_button(b_last, true)
	var s4: Array = await _fo_sample(fork, hive, secs + 0.3)
	var fin4: Vector2 = s4[s4.size() - 1]["pt"]
	var i4: int = _fo_arrived_at(s4, fin4)
	out["restart_from_where_it_is"] = bool(s4[0]["vis"]) and (s4[0]["pt"] as Vector2).distance_to(at_mid) <= margin + 0.25 * at_mid.distance_to(fin4)
	ck(bool(out["restart_from_where_it_is"]), "%s step restart: the first frame after the press has the fork near where it was %s (at %s, drag point %s)" % [label, str(at_mid), str(s4[0]["pt"]), str(fin4)])
	var always_shown: bool = true
	var early4: bool = false
	for i in s4.size():
		always_shown = always_shown and bool(s4[i]["vis"])
		if i < maxi(i4, 0) and int(s4[i]["cap"]) != cap1:
			early4 = true
	out["restart_shown_and_no_uncap"] = always_shown and not early4 and i4 >= 0
	ck(bool(out["restart_shown_and_no_uncap"]), "%s step restart: the fork stays shown, and no cell uncaps before it arrives again" % label)
	out["restart_arrives_in_time"] = i4 >= 0 and absf(float(s4[i4]["t"]) - secs) <= _FO_TOL and fin4.distance_to(b_last) <= margin
	ck(bool(out["restart_arrives_in_time"]), "%s step restart: it reaches the new drag point %s after fork_return_seconds %.2f +- %.2f s (took %.3f s, ended at %s)" % [label, str(b_last), secs, _FO_TOL, float(s4[i4]["t"]) if i4 >= 0 else -1.0, str(fin4)])
	fi.mouse_button(b_last, false)
	var s5: Array = await _fo_sample(fork, hive, secs + 0.5, true)
	out["hides_again"] = not bool(s5[s5.size() - 1]["vis"])
	ck(bool(out["hides_again"]), "%s step restart: after the last release the fork hides again" % label)
	return out


## T13.1 (item 13), in the first zoom at the project's portrait size, then the second stop: the fork starts at the circle, arrives after
## fork_return_seconds, returns and hides on release, restarts from where it is on a press during the return; twice, and the second run
## matches the first. Open questions (spec silent): what the fork does on Back or an app pause while a press is held; how the circle
## shows "empty" while the fork is out (no node named for it); how long a restart takes (the test reads fork_return_seconds). The
## zoom's end during a held press is covered by t_fork_returns_to_icon_twice above.
# goal T13.1
func t_fork_icon_first_zoom_fork_out_of_circle_and_back_press_during_return_restarts_twice() -> void:
	Engine.time_scale = 1.0   # per-frame samples against a +-0.05 s tolerance: 1/60 s frames (FIXED_FPS_TESTS in run_tests.gd); the runner restores the run's scale
	_portrait()
	var z: Dictionary = await _zoom_open_main()
	if z.is_empty():
		_fin()
		return
	var m: Node = z["m"]
	var p: Dictionary = z["p"]
	var fork: Node3D = m.find_child("UncapFork", true, false) as Node3D
	ck(fork != null, "UncapFork exists")
	if fork == null:
		_fin()
		return
	var runs: Array = []
	for n in 2:
		runs.append(await _fo_run(m, p, n, "run %d" % (n + 1)))
	eq(runs[1], runs[0], "twice: the second run measures what the first run did")
	# step second stop: Harvest is hidden there, and after Back it sits on its anchor in portrait; the camera settles at pan_zoom_size
	_fo_drop(m)
	await _frames(2)
	var s: Dictionary = await _go_second_stop()
	if s.is_empty():
		_fin()
		return
	var m2: Node = s["m"]
	var p2: Dictionary = s["p"]
	ck(not _shown(p2["ForkIcon"]), "second stop: ForkIcon is hidden")
	near(_cam().size, float(cv("pan_zoom_size")), 0.05, "second stop: the camera settles at pan_zoom_size")
	await fi.tap_at((p2["BackButton"] as Control).get_global_rect().get_center())
	await _until(func() -> bool: return not bool(m2.call("at_second_stop")) and _cam().size > float(cv("pan_zoom_size")) + 0.5, float(cv("camera_pan_seconds")) + _zoom_settle() + 4.0)
	await _wait(_zoom_settle() + float(cv("zoom_seconds")))
	var ic: FloatingIcon = p2["ForkIcon"] as FloatingIcon
	var want: Vector2 = _icon_target(ic)
	ck(_shown(ic) and ic.get_global_rect().get_center().distance_to(want) <= float(cv("button_screen_margin")), "after Back in portrait: ForkIcon %s sits on its anchor's projected point %s" % [str(ic.get_global_rect().get_center()), str(want)])
	_fo_drop(m2)
	_fin()
