extends "res://tests/test_helpers_11.gd"

# Quinn: 0.3.3 item 19 (a wider Spigot per level, per-level upgrade icons, the Heated Fork's ReachRing), written from
# game/specs/0.3.3-playtest-fixes.md item 19 before the code. Every expected number is read from the config. A tile, a scale and a ring are looks:
# nothing in them keeps running, so no leave/come-back sequence; each test runs its look twice. Taps and presses are real mouse events.
# Open questions (spec silent, no test): see the report.


## The Spigot's x (and z) scale is 1.0 at level 0 and 1 + level x spigot_widen_per_level at each level (1 + 5 x widen at max); the jar still lands under its tip. Twice.
# goal T19.1
func t_spigot_widens_per_level_and_jar_lands_under_tip_twice() -> void:
	var w: float = float(cv("spigot_widen_per_level"))
	var max_l: int = int(cv("spigot_flow_max_level"))
	ck(w > 0.0, "config: spigot_widen_per_level is positive (%s)" % str(w))
	var first: Array = []
	for run in [1, 2]:
		var got: Array = []
		var tip0: float = 0.0
		var jar0: Vector3 = Vector3.ZERO
		for n in range(0, max_l + 1):
			var lab: String = "run %d Spigot Flow %d" % [run, n]
			_spigot_level(n)
			var c: Object = await _mk_cen()
			if c == null:
				_fin()
				return
			var sp: MeshInstance3D = (c as Node).find_child("Spigot", true, false) as MeshInstance3D
			ck(sp != null, "%s step build: the centrifuge has a Spigot mesh" % lab)
			if sp == null:
				_free_scene_of(c as Node)
				continue
			var sc: Vector3 = sp.transform.basis.get_scale()
			var want: float = 1.0 + w * float(n)
			near(sc.x, want, "%s step scale: Spigot x scale is 1 + widen x level (%.3f)" % [lab, want], 0.001)
			near(sc.z, want, "%s step scale: Spigot z scale is 1 + widen x level (%.3f)" % [lab, want], 0.001)
			if n == 0:
				near(sc.x, 1.0, "%s step scale: x scale is 1.0 at level 0" % lab, 0.001)
			if n == max_l:
				near(sc.x, 1.0 + float(max_l) * w, "%s step scale: x scale is 1 + 5 x widen at max level" % lab, 0.001)
			var bb: AABB = _rc_world_aabb(sp)
			var jp: Vector3 = (c as Object).call("spigot_position")
			# Spec item 19: "its tip still at the bucket wall; the jar still lands under it". The jar sits just past the tip at level 0 too (jar z 0.96, tip 0.896),
			# so: jar x inside the widened Spigot; the tip (z end) and the jar spot the same at every level as at level 0.
			if n == 0:
				tip0 = bb.end.z
				jar0 = jp
			else:
				near(bb.end.z, tip0, "%s step tip: the tip stays at the bucket wall (z %.3f vs level 0 %.3f)" % [lab, bb.end.z, tip0], 0.001)
				ck(jp.is_equal_approx(jar0), "%s step landing: the jar lands where it did at level 0 (jar %s vs %s)" % [lab, str(jp), str(jar0)])
			ck(jp.x >= bb.position.x and jp.x <= bb.end.x, "%s step landing: the jar's x is within the Spigot's width (jar %s, spigot box %s)" % [lab, str(jp), str(bb)])
			ck(jp.y < bb.end.y, "%s step landing: the jar is below the spigot's top (jar y %.3f, top %.3f)" % [lab, jp.y, bb.end.y])
			got.append(snappedf(sc.x, 0.0001))
			_free_scene_of(c as Node)
		if run == 1:
			first = got
		else:
			eq(got, first, "twice: the second pass gives the same Spigot scales as the first")
	_eco().call("reset")
	_fin()


## Shop rows: Spigot Flow, Gearing, Faster Delivery and Heated Fork show <id>_<level + 1>.png (the max icon at max level), Plant patch shows plant_patch.png.
## Level 2, max and 0, each opened and closed twice. The icons must exist (the recipe writes them).
# goal T19.1
func t_upgrade_rows_show_next_level_icon_plant_patch_single_twice() -> void:
	for id in RC_LEVELED:
		for n in range(1, _qb_max(id) + 1):
			ck(ResourceLoader.exists(RC_ICONS + "%s_%d.png" % [id, n]), "icon present: %s_%d.png (levels 1 to max)" % [id, n])
	ck(ResourceLoader.exists(RC_ICONS + "plant_patch.png"), "icon present: plant_patch.png (a look that does not change keeps the single file)")
	eq(_rc_icon("spigot_flow", 2).get_file(), "spigot_flow_3.png", "spec: at level 2 the Spigot Flow row shows spigot_flow_3.png")
	eq(_rc_icon("spigot_flow", _qb_max("spigot_flow")).get_file(), "spigot_flow_%d.png" % _qb_max("spigot_flow"), "spec: at max the Spigot Flow row shows the max icon")
	_eco().call("reset")
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	for run in [1, 2]:
		for which in ["two", "max", "zero"]:
			_rc_set_levels(which)
			await _frames(3)
			var lab: String = "run %d levels %s" % [run, which]
			eq(await _rc_shop_problems(m, lab), [], "%s step rows: every leveled row shows the icon of the level Buy gives, Plant patch its single icon" % lab)
	_eco().call("reset")
	_fin()


## The quick-buy bar's tile shows the icon of the level Buy gives for the row it offers: bought one tap at a time, every level of every leveled upgrade is seen,
## the max icon on the last Buy. Twice (a reset between).
# goal T19.1
func t_quickbuy_preview_shows_icon_of_level_buy_gives_twice() -> void:
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	var first: Dictionary = {}
	for run in [1, 2]:
		e.call("reset")
		await _frames(3)
		_qb_money(1000000000)
		var levels: Dictionary = {}   # id -> the levels the bar was checked at
		var bound: int = 5
		for id in QB_IDS:
			bound += _qb_max(id)
		for i in bound:
			await _frames(3)
			var n: String = _qb_next()
			if n == "" or not _qb_shown(m):
				break
			var lvl: int = int(e.call("level", n))
			var lab: String = "run %d buy %d (%s at level %d)" % [run, i + 1, n, lvl]
			if RC_LEVELED.has(n) or n == "plant_patch":
				var tile: Control = _pv_tile(_qb_bar(m))
				ck(tile != null and tile.is_visible_in_tree(), "%s step before: the bar's tile shows" % lab)
				if tile != null:
					ck(_rc_tile_shows(tile, _rc_icon(n, lvl)), "%s step before: the bar shows %s" % [lab, _rc_icon(n, lvl).get_file()])
				if not levels.has(n):
					levels[n] = []
				(levels[n] as Array).append(lvl)
			await _pt_tap(_qb_btn(m))
		for id in RC_LEVELED:
			var want: Array = range(0, _qb_max(id))
			eq(levels.get(id, []), want, "run %d step end: the bar was checked at every level of %s (0 to max - 1)" % [run, id])
		ck(levels.has("plant_patch"), "run %d step end: the bar was checked on a Plant patch buy" % run)
		if run == 1:
			first = levels
		else:
			eq(levels, first, "twice: the second run checked the same levels as the first")
	e.call("reset")
	_fin()


## ReachRing: hidden in play (zoom, UI bounds off, also while the fork is out), shown in the first zoom after set_ui_bounds(true) (while the fork is out),
## hidden again after set_ui_bounds(false). Twice. (What the ring does while no drag is on is an open question: only the ring's own visible flag is read there.)
# goal T19.1
func t_reach_ring_hidden_in_play_shown_in_ui_bounds_hidden_after_twice() -> void:
	_set_dev_mode(true)
	var s: Dictionary = await _fork_setup(0)
	if s.is_empty():
		_fin()
		return
	var panel: Node = _find_dev_panel(s["m"] as Node)
	ck(panel != null and panel.has_method("set_ui_bounds"), "the Dev panel exists and has set_ui_bounds")
	var fork: Node3D = (s["m"] as Node).find_child("UncapFork", true, false) as Node3D
	ck(fork != null, "UncapFork exists")
	if panel == null or fork == null:
		_fork_drop(s)
		_fin()
		return
	ck(not _rc_ring_on(s), "step play: the ReachRing is hidden in the zoom with UI bounds off")
	var pt: Vector2 = await _rc_press(s, _fork_mid_cell(s))
	ck(fork.visible, "step play: the fork is out during the drag")
	var ring: MeshInstance3D = _rc_ring(s)
	ck(ring == null or not ring.is_visible_in_tree(), "step play: the ReachRing is not shown while the fork is out and UI bounds are off")
	fi.mouse_button(pt, false)
	await _frames(3)
	var cell_order: Array = [_fork_pick(s, "left"), _fork_pick(s, "right")]
	for run in [1, 2]:
		var lab: String = "run %d" % run
		panel.call("set_ui_bounds", true)
		await _frames(3)
		ck(_rc_ring_on(s), "%s step bounds on: the ReachRing is visible" % lab)
		var p2: Vector2 = await _rc_press(s, int(cell_order[run - 1]))
		ck(fork.is_visible_in_tree(), "%s step bounds on: the fork is out during the drag" % lab)
		var r2: MeshInstance3D = _rc_ring(s)
		ck(r2 != null and r2.is_visible_in_tree(), "%s step bounds on: the ReachRing is seen while the fork is out" % lab)
		fi.mouse_button(p2, false)
		await _frames(3)
		panel.call("set_ui_bounds", false)
		await _frames(3)
		ck(not _rc_ring_on(s), "%s step bounds off: the ReachRing is hidden again" % lab)
	_fork_drop(s)
	_eco().call("reset")
	_fin()


## With show_reach the ReachRing shows, its half extents equal the uncap footprint (the head's drawn footprint x reach_radius() / uncap_radius, plus the
## uncap_cell_margin of a cell radius: item 15's rule) at Heated Fork 0 and max (+-2 %), and the ring grows with the level. show_reach off hides it. Twice.
# goal T19.1
func t_reach_ring_size_equals_uncap_footprint_and_grows_with_level_twice() -> void:
	var max_l: int = int(cv("heated_fork_max_level"))
	var first: Array = []
	for run in [1, 2]:
		var halves: Array = []
		for level in [0, max_l]:
			var lab: String = "run %d Heated %d" % [run, level]
			var s: Dictionary = await _fork_setup(level)
			if s.is_empty():
				_fin()
				return
			var fork: Node = (s["m"] as Node).find_child("UncapFork", true, false)
			if fork == null:
				ck(false, "%s: UncapFork exists" % lab)
				_fork_drop(s)
				continue
			ck(not _rc_ring_on(s), "%s step before: the ring is hidden without show_reach" % lab)
			fork.set("show_reach", true)
			await _frames(2)
			ck(_rc_ring_on(s), "%s step show_reach: the ring is visible" % lab)
			var pt: Vector2 = await _rc_press(s, _fork_mid_cell(s), false)
			var hc: Node3D = s["hc"] as Node3D
			var foot: Rect2 = hc.get("last_footprint") as Rect2
			var ring: MeshInstance3D = _rc_ring(s)
			if ring != null and not foot.size.is_equal_approx(Vector2.ZERO):
				var grow: float = float(hc.call("reach_radius")) / maxf(float(cv("uncap_radius")), 0.001)
				var m: float = float(cv("uncap_cell_margin")) * float(hc.get("cell_radius"))
				var want: Vector2 = foot.size * 0.5 * 1.4142135623731 * grow + Vector2.ONE * m   # an ellipse (designer 2026-12-06 row 15c): half-extents x sqrt2 x reach + margin
				var got: Vector2 = _rc_ring_half(hc, ring)
				near(got.x, want.x, "%s step size: ring semi-axis (x) equals the uncap ellipse's (%.3f)" % [lab, want.x], want.x * 0.02)
				near(got.y, want.y, "%s step size: ring semi-axis (z) equals the uncap ellipse's (%.3f)" % [lab, want.y], want.y * 0.02)
				halves.append(snappedf(got.x, 0.0001))
			else:
				ck(false, "%s step size: the ring exists and the uncap recorded a footprint (ring %s, foot %s)" % [lab, str(ring), str(foot)])
			fi.mouse_button(pt, false)
			await _frames(3)
			fork.set("show_reach", false)
			await _frames(2)
			ck(not _rc_ring_on(s), "%s step after: show_reach off hides the ring" % lab)
			_fork_drop(s)
		if halves.size() == 2:
			ck(float(halves[1]) > float(halves[0]), "run %d: the ring at Heated %d (%s) is wider than at Heated 0 (%s)" % [run, max_l, str(halves[1]), str(halves[0])])
		if run == 1:
			first = halves
		else:
			eq(halves, first, "twice: the second run draws the same ring sizes as the first")
	_eco().call("reset")
	_fin()


## Designer 2026-12-06 (play-test row 15c): the fork's reach is an ELLIPSE on the tines' footprint centre. The footprint box's four corners lie
## inside it at Heated 0 (and max); with every cell capped and the fork held over the comb, a cell uncaps exactly when
## (dx/a)^2 + (dz/b)^2 <= 1 (uncap_ellipse()), and the drawn ReachRing's semi-axes equal a and b. At Heated 0 and max.
func t_uncap_reach_is_an_ellipse_and_ring_semi_axes_equal_it_twice() -> void:
	var max_l: int = int(cv("heated_fork_max_level"))
	for run in [1, 2]:
		for level in [0, max_l]:
			var lab: String = "run %d Heated %d" % [run, level]
			var s: Dictionary = await _fork_setup(level)
			if s.is_empty():
				_fin()
				return
			var fork: Node = (s["m"] as Node).find_child("UncapFork", true, false)
			var hc: Honeycomb = s["hc"] as Honeycomb
			if fork == null or hc == null:
				ck(false, "%s: UncapFork and Honeycomb exist" % lab)
				_fork_drop(s)
				continue
			fork.set("show_reach", true)
			var pt: Vector2 = await _rc_press(s, _fork_mid_cell(s), false)
			await _frames(2)
			var ring: MeshInstance3D = _rc_ring(s)
			# every cell capped again, then one uncap with the head where it sits (no await between reading the circle and uncapping)
			for i in (s["cells"] as Dictionary):
				hc.cells[int(i)] = Honeycomb.CAPPED
			var ell: Vector4 = hc.uncap_ellipse()
			var foot: Rect2 = hc.last_footprint
			hc.uncap_footprint()
			ck(ell.z > 0.0 and ell.w > 0.0, "%s: the ellipse has semi-axes (%.3f, %.3f)" % [lab, ell.z, ell.w])
			for corner in [foot.position, foot.position + Vector2(foot.size.x, 0.0), foot.position + Vector2(0.0, foot.size.y), foot.end]:
				var q: Vector2 = Vector2((corner.x - ell.x) / ell.z, (corner.y - ell.y) / ell.w)
				ck(q.length_squared() <= 1.0005, "%s: the tines' footprint corner %s lies inside the ellipse (%.3f)" % [lab, str(corner), q.length_squared()])
			var inside: int = 0
			var outside: int = 0
			for i in (s["cells"] as Dictionary):
				var lp: Vector3 = s["cells"][i]["local"]
				var e: float = pow((lp.x - ell.x) / ell.z, 2.0) + pow((lp.z - ell.y) / ell.w, 2.0)
				var uncapped: bool = hc.cells[int(i)] != Honeycomb.CAPPED
				if absf(e - 1.0) > 0.002:
					ck(uncapped == (e <= 1.0), "%s: cell %d at ellipse value %.3f is %s" % [lab, int(i), e, "uncapped" if uncapped else "capped"])
				if e <= 1.0:
					inside += 1
				else:
					outside += 1
			# at max Heated the ellipse can cover the whole sampled frame, so "some outside" is only asked at level 0 (the per-cell check holds at both)
			ck(inside > 0 and (outside > 0 or level == max_l), "%s: some cells lie inside (%d) and some outside (%d) the ellipse" % [lab, inside, outside])
			if ring != null:
				var got: Vector2 = _rc_ring_half(hc, ring)
				near(got.x, ell.z, "%s: the ring semi-axis (x) equals the rule's (%.3f)" % [lab, ell.z], ell.z * 0.02)
				near(got.y, ell.w, "%s: the ring semi-axis (z) equals the rule's (%.3f)" % [lab, ell.w], ell.w * 0.02)
			else:
				ck(false, "%s: the ReachRing exists" % lab)
			fi.mouse_button(pt, false)
			await _frames(3)
			fork.set("show_reach", false)
			_fork_drop(s)
	_eco().call("reset")
	_fin()
