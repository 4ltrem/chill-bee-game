extends "res://tests/test_reduce_motion.gd"

# Quinn: 0.3.5 item 5 (pour stream and jar landing), written from game/specs/0.3.5-juice-pass.md contract line T5.1.
# The pour stream shows during a fill, its radius follows the Spigot Flow level (pour_stream_radius x the Spigot's x scale, min 0.05), and it
# is gone after the fill; a landing jar's scale dips by jar_land_squash (+-0.02). Every number is read from the config or the scene.

const PourJarFlight := preload("res://scripts/jar_flight.gd")


func _pr_stream(jar: Node3D) -> MeshInstance3D:
	if jar == null or not is_instance_valid(jar) or jar.get_parent() == null:
		return null
	return jar.get_parent().find_child("PourStream", false, false) as MeshInstance3D


# goal T5.1
## A jar fetched to the spigot pours: the stream exists during the fill with the radius of the Spigot Flow level, is gone after the fill,
## and the jar sent on dips its scale by jar_land_squash when it lands. Two jars, at Spigot Flow level 3.
func t_pour_stream_follows_spigot_flow_gone_after_fill_and_landing_jar_squashes_twice() -> void:
	_spigot_level(3)
	var c: Object = await _mk_cen()
	if c == null:
		_fin()
		return
	var host: Node = c as Node
	var sp: Node3D = host.find_child("Spigot", true, false) as Node3D
	ck(sp != null, "step open: the centrifuge has a Spigot")
	if sp == null:
		_free_scene_of(host)
		_fin()
		return
	var fill: float = 1.5
	var rad_want: float = float(cv("pour_stream_radius"))   # spec 0.3.6 item 6: "The stream radius is `pour_stream_radius` at every level (it no longer follows the Spigot's scale)"
	var squash: float = float(cv("jar_land_squash"))
	var tip: Vector3 = sp.global_position + Vector3.DOWN * 0.4
	for run in [1, 2]:
		var L: String = "run %d" % run
		var jar: Node3D = PourJarFlight.fetch(host, tip + Vector3(0.0, 0.0, 0.5), tip, 0.1, 0.0, 0.0, 1.0, fill)
		ck(jar != null, "%s step fetch: a jar came back" % L)
		if jar == null:
			continue
		var seen: bool = await _until(func() -> bool: return _pr_stream(jar) != null, 2.0)
		ck(seen, "%s step fill: the pour stream exists while the jar fills" % L)
		var st: MeshInstance3D = _pr_stream(jar)
		if st != null and st.mesh is CylinderMesh:
			near((st.mesh as CylinderMesh).top_radius, rad_want, "%s step radius: top radius is pour_stream_radius %.3f" % [L, rad_want], 0.002)
			near((st.mesh as CylinderMesh).bottom_radius, rad_want, "%s step radius: bottom radius matches" % L, 0.002)
		elif st != null:
			ck(false, "%s step radius: the stream mesh is a CylinderMesh" % L)
		var gone: bool = await _until(func() -> bool: return _pr_stream(jar) == null, fill + 2.0)
		ck(gone, "%s step end: the stream is gone after the fill (diag: still there %s)" % [L, str(_pr_stream(jar) != null)])
		# the landing: sample the jar's y scale each frame at real speed so the 0.12 s dip is not skipped
		var rest_y: float = jar.scale.y
		var low: Array = [rest_y]
		Engine.time_scale = 1.0
		PourJarFlight.send(host, jar, tip + Vector3(0.0, 0.0, -0.5), 0.15, 0.0, 0.0, jar.scale.x, Callable())
		var guard: int = 0
		while is_instance_valid(jar) and guard < 600:
			low[0] = minf(float(low[0]), jar.scale.y)
			guard += 1
			await process_frame
		Engine.time_scale = _run_scale
		near(float(low[0]) / rest_y, 1.0 - squash, "%s step landing: the jar's y scale dips by jar_land_squash %.2f (min share %.3f)" % [L, squash, float(low[0]) / rest_y], 0.02)
	_free_scene_of(host)
	_fin()


# play-test 12/6 round 2: one stream only. The jar's stream stands over the visible jar (same x/z) with its top at the spigot's height,
# and with external_jars the centrifuge's own stream stays hidden while bottling. Two runs.
func t_one_pour_stream_over_visible_jar_from_spigot_height_twice() -> void:
	for run in [1, 2]:
		var c: Object = await _mk_cen()
		if c == null:
			_fin()
			return
		var host: Node = c as Node
		var sp: Node3D = host.find_child("Spigot", true, false) as Node3D
		ck(sp != null, "run %d: the centrifuge has a Spigot" % run)
		if sp == null:
			_free_scene_of(host)
			_fin()
			return
		c.set("external_jars", true)
		var tip: Vector3 = sp.global_position + Vector3(0.3, -0.4, 0.2)
		var jar: Node3D = PourJarFlight.fetch(host, tip + Vector3(0.0, 0.0, 0.5), tip, 0.1, 0.0, 0.0, 1.0, 1.5)
		ck(jar != null, "run %d: a jar came back" % run)
		if jar == null:
			_free_scene_of(host)
			_fin()
			return
		var seen: bool = await _until(func() -> bool: return _pr_stream(jar) != null, 2.0)
		ck(seen, "run %d: the pour stream exists" % run)
		var st: MeshInstance3D = _pr_stream(jar)
		if st != null:
			near(st.global_position.x, jar.global_position.x, "run %d: stream x is the visible jar's" % run, 0.001)
			near(st.global_position.z, jar.global_position.z, "run %d: stream z is the visible jar's" % run, 0.001)
			near(st.global_position.y + st.scale.y * 0.5, sp.global_position.y, "run %d: stream top is at the spigot's height" % run, 0.001)
			var own: MeshInstance3D = host.find_child("PourStream", true, false) as MeshInstance3D
			ck(own == null or not own.visible, "run %d: the centrifuge's own stream is hidden (one bar)" % run)
		_free_scene_of(host)
	_fin()


# goal T.1
## On jar_bottled the lid pops: its scale peaks at lid_pop_scale x rest within lid_pop_seconds and is back at rest after. Two jars.
func t_lid_pop_peaks_at_lid_pop_scale_and_returns_to_rest_twice() -> void:
	var c: Object = await _mk_cen()
	if c == null:
		_fin()
		return
	var host: Node = c as Node
	var sp: Node3D = host.find_child("Spigot", true, false) as Node3D
	var tip: Vector3 = (sp.global_position if sp != null else Vector3.ZERO) + Vector3.DOWN * 0.4
	var want: float = float(cv("lid_pop_scale"))
	var secs: float = float(cv("lid_pop_seconds"))
	for run in [1, 2]:
		var L: String = "run %d" % run
		var jar: Node3D = PourJarFlight.fetch(host, tip + Vector3(0.0, 0.0, 0.5), tip, 0.1, 0.0, 0.0, 1.0, 0.2)
		ck(jar != null, "%s step fetch: a jar came back" % L)
		if jar == null:
			continue
		var lid: Node3D = jar.find_child("JarLid", true, false) as Node3D
		ck(lid != null, "%s step lid: the jar has a JarLid" % L)
		if lid == null:
			continue
		var rest: float = lid.scale.x
		var peak: float = rest
		Engine.time_scale = 1.0
		PourJarFlight.lid_pop(jar)
		var guard: int = 0
		var t_end: int = int(secs * 3.0 * 1000000.0)
		var t0: int = _gus()
		while guard < 600 and (_gus() - t0) < t_end:
			peak = maxf(peak, lid.scale.x)
			guard += 1
			await process_frame
		Engine.time_scale = _run_scale
		near(peak / rest, want, "%s step peak: the lid scale peaks at lid_pop_scale %.2f (got %.3f)" % [L, want, peak / rest], 0.03)
		near(lid.scale.x / rest, 1.0, "%s step rest: the lid is back at rest after lid_pop_seconds %.2f (got %.3f)" % [L, secs, lid.scale.x / rest], 0.01)
		jar.queue_free()
	_free_scene_of(host)
	_fin()
