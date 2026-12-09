extends "res://tests/test_helpers_21.gd"

# Quinn: 0.3.6 item 6 (Spigot Flow fills more jars at once), written from game/specs/0.3.6-after-final-polish.md before the code.
# Every expected number comes from the config (spigot_jars_at_once, bottling_seconds, pour_stream_radius, spigot_flow_max_level) or the scene.


# goal T6.1
## Spigot Flow's max level is 3; with the level forced 0..3 exactly one of Spigot, SpigotLevel1..3 shows, and each group keeps scale 1. Up, then down.
func t_spigot_group_shown_by_level_max_level_three_twice() -> void:
	var max_l: int = int(_eco().call("max_level", "spigot_flow"))
	eq(max_l, 3, "step config: Economy.max_level(spigot_flow) is 3")
	eq(int(cv("spigot_flow_max_level")), 3, "step config: spigot_flow_max_level is 3")
	var c: Object = await _mk_cen()
	if c == null:
		_fin()
		return
	var scene: Node = _sl_scene(c)
	var order: Array = range(0, max_l + 1)
	var back: Array = range(0, max_l + 1)
	back.reverse()
	order.append_array(back)
	var pass_no: int = 0
	for n in order:
		pass_no += 1
		_sl_set_level(c, int(n))
		await _frames(2)
		for g in range(0, max_l + 1):
			var node: Node3D = scene.find_child(_sl_group_name(g), true, false) as Node3D
			ck(node != null, "step %d level %d: node %s exists" % [pass_no, int(n), _sl_group_name(g)])
			if node == null:
				continue
			eq(node.is_visible_in_tree(), g == int(n), "step %d level %d: %s is %s" % [pass_no, int(n), _sl_group_name(g), "the one shown" if g == int(n) else "hidden"])
			if g >= 1:
				ck(node.scale.is_equal_approx(Vector3.ONE), "step %d level %d: %s keeps scale 1 (no widening)" % [pass_no, int(n), _sl_group_name(g)])
	_free_scene_of(c as Node)
	_fin()


# goal T6.2
## Batches of 1, 2, 3, 5, 6 and 7.5 jars at levels 0-3: each round = min(outlets, whole jars left), one jar_requested per jar in each round,
## every round takes bottling_seconds(), bottling_done comes once, a 7.5 batch leaves 0.5. The five whole batches run twice on one centrifuge.
func t_spigot_rounds_by_level_each_round_one_time_done_once_leftover_twice() -> void:
	var batches: Array = [1.0, 2.0, 3.0, 5.0, 6.0, 1.0, 2.0, 3.0, 5.0, 6.0, 7.5]
	var first_run: int = 5   # the batches before this index are run one; the next five repeat them
	var outlets: Array = cv("spigot_jars_at_once")
	eq(outlets, [1, 2, 4, 6], "config: spigot_jars_at_once is [1, 2, 4, 6]")
	var dt: float = 0.02
	for n in range(0, int(_eco().call("max_level", "spigot_flow")) + 1):
		var c: Object = await _mk_cen()
		if c == null:
			_fin()
			return
		_sl_set_level(c, n)
		var rec: Dictionary = _sl_hook(c)
		var per: float = float(c.call("bottling_seconds"))
		near(per, float(cv("bottling_seconds_per_jar")) * (float(c.call("post_auto_multiplier")) if bool(cv("gearing_post_auto_cut_includes_bottling")) else 1.0), "level %d: a round takes bottling_seconds()" % n, 0.0001)
		var sigs: Array = []
		for bi in batches.size():
			var J: float = float(batches[bi])
			var whole: int = floori(J + 0.000001)
			var L: String = "level %d, batch %d (%.1f jars)" % [n, bi + 1, J]
			var want: Array = _sl_rounds(whole, int(outlets[n]))
			_sl_reset(rec)
			_sl_load_batch(c, J)
			var reached: bool = _sl_run(c, rec, dt, per * (float(want.size()) + 2.0) + 2.0)
			ck(reached, "%s step run: the batch bottled out to EMPTY (diag: state %d, clock %.2f s, jars_total %.2f, bottled %d, leftover %.2f)" % [L, int(c.get("state")), float(rec["clock"]), float(c.get("jars_total")), int(c.get("jars_bottled")), float(c.get("leftover_jars"))])
			eq(_sl_group_sizes(rec["req"]), want, "%s step rounds: jars requested together per round" % L)
			eq(_sl_group_sizes(rec["bot"]), want, "%s step rounds: jars bottled together per round" % L)
			var times: Array = _sl_group_times(rec["bot"])
			for r in times.size():
				near(float(times[r]), per * float(r + 1), "%s step time: round %d is bottled after %d x bottling_seconds() (%.2f s)" % [L, r + 1, r + 1, per * float(r + 1)], dt * 2.0 + 0.01)
			eq((rec["bot"] as Array).size(), whole, "%s step count: one jar_bottled per whole jar" % L)
			eq(rec["done"], [whole], "%s step done: bottling_done comes once, with the whole jars" % L)
			near(float(c.get("leftover_jars")), J - float(whole), "%s step leftover: the fraction stays in leftover_jars" % L, 0.000001)
			sigs.append([_sl_group_sizes(rec["req"]), times.duplicate()])
			if bi >= first_run and bi < first_run + 5:
				eq(sigs[bi], sigs[bi - first_run], "%s step twice: the second run of the batch matches the first (rounds and times)" % L)
		_free_scene_of(c as Node)
	_fin()


# goal T6.3
## A round's jars fill the outlets nearest the centre first; each jar stands under its nozzle (0.02 m on x and z), side-by-side jars don't
## overlap, and there is one pour stream per filling jar at pour_stream_radius, none at a shut outlet. Every round size at every level, twice.
func t_spigot_outlets_centre_first_jar_under_nozzle_one_stream_each_twice() -> void:
	var outlets: Array = cv("spigot_jars_at_once")
	var tol: float = 0.02
	var rad: float = float(cv("pour_stream_radius"))
	for n in range(0, int(_eco().call("max_level", "spigot_flow")) + 1):
		var c: Object = await _mk_cen()
		if c == null:
			_fin()
			return
		_sl_set_level(c, n)
		var per: float = float(c.call("bottling_seconds"))
		var noz: Array = _sl_nozzles(c, n)
		eq(noz.size(), int(outlets[n]), "level %d step scene: the shown group has one nozzle per outlet" % n)
		var cx: float = 0.0
		for p in noz:
			cx += (p as Vector3).x / float(maxi(noz.size(), 1))
		for run in [1, 2]:
			for k in range(1, int(outlets[n]) + 1):
				var L: String = "level %d, run %d, %d jar(s)" % [n, run, k]
				_sl_load_batch(c, float(k))
				_begin_bottling(c)
				var last: Array = [_gus()]
				var t0: int = _gus()
				var seen: bool = false
				var pk_vis: int = 0
				var pk_all: int = 0
				var pk_jars: int = 0
				var pk_state: int = -1
				while float(_gus() - t0) < (per + 2.0) * 1.0e6:
					await _sl_frame(c, last)
					var n_all: int = _sl_scene(c).find_children("PourStream*","MeshInstance3D", true, false).size()
					if n_all > pk_all:
						pk_all = n_all
						pk_state = int(c.get("state"))
					pk_vis = maxi(pk_vis, _sl_streams(c).size())
					pk_jars = maxi(pk_jars, _vis_jars(_sl_scene(c)).size())
					if _sl_streams(c).size() >= k:
						seen = true
						break
				ck(seen, "%s step fill: the streams show (%d seen; diag: state %d, jars_total %.2f, leftover %.2f, all PourStream nodes %d, visible jars %d; peak visible streams %d, peak PourStream nodes %d, peak visible jars %d, state at peak %d)" % [L, _sl_streams(c).size(), int(c.get("state")), float(c.get("jars_total")), float(c.get("leftover_jars")), _sl_scene(c).find_children("PourStream*", "MeshInstance3D", true, false).size(), _vis_jars(_sl_scene(c)).size(), pk_vis, pk_all, pk_jars, pk_state])
				var streams: Array = _sl_streams(c)
				eq(streams.size(), k, "%s step streams: one pour stream per filling jar, none at a shut outlet" % L)
				var jars: Array = []
				for j in _vis_jars(_sl_scene(c)):
					for s in streams:
						if _sl_dxz((j as Node3D).global_position, (s as Node3D).global_position) < 0.001 and not jars.has(j):
							jars.append(j)
				eq(jars.size(), k, "%s step jars: one filling jar under each stream" % L)
				var used: Array = []
				for j in jars:
					var jp: Vector3 = (j as Node3D).global_position
					var best: int = -1
					var bd: float = INF
					for i in noz.size():
						var d: float = _sl_dxz(jp, noz[i] as Vector3)
						if d < bd:
							bd = d
							best = i
					ck(best >= 0 and bd <= tol, "%s step spot: jar at x %.3f z %.3f is within %.2f m of its nozzle (off by %.3f)" % [L, jp.x, jp.z, tol, bd])
					ck(not used.has(best), "%s step spot: two jars never share nozzle %d" % [L, best])
					used.append(best)
				for s in streams:
					var hit: int = 0
					for i in noz.size():
						if _sl_dxz((s as Node3D).global_position, noz[i] as Vector3) <= tol:
							hit += 1
					eq(hit, 1, "%s step stream: each stream stands at exactly one nozzle" % L)
					var mesh: Mesh = (s as MeshInstance3D).mesh
					if mesh is CylinderMesh:
						near((mesh as CylinderMesh).top_radius, rad, "%s step radius: pour_stream_radius at every level" % L, 0.002)
				# centre first: every used nozzle is at least as near the centre as every shut one
				var far_used: float = 0.0
				var near_shut: float = INF
				for i in noz.size():
					var dx: float = absf((noz[i] as Vector3).x - cx)
					if used.has(i):
						far_used = maxf(far_used, dx)
					else:
						near_shut = minf(near_shut, dx)
				ck(far_used <= near_shut + 0.001, "%s step order: outlets nearest the centre fill first (farthest used %.2f, nearest shut %.2f)" % [L, far_used, near_shut])
				# side by side jars do not overlap
				for a in jars.size():
					for b in range(a + 1, jars.size()):
						var w: float = _sl_jar_width(jars[a] as Node3D)
						ck(w > 0.0 and _sl_dxz((jars[a] as Node3D).global_position, (jars[b] as Node3D).global_position) >= w - 0.001, "%s step overlap: jars %d and %d are at least a jar width (%.3f) apart" % [L, a, b, w])
				# drain: the round ends, the streams are gone
				var empty: int = _st(c, "EMPTY")
				var t1: int = _gus()
				while (int(c.get("state")) != empty or not _sl_streams(c).is_empty()) and float(_gus() - t1) < (per + 3.0) * 1.0e6:
					await _sl_frame(c, last)
				ck(int(c.get("state")) == empty and _sl_streams(c).is_empty(), "%s step end: the batch ended and no stream is left" % L)
		_free_scene_of(c as Node)
	_fin()
