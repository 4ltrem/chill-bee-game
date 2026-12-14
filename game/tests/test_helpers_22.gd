extends "res://tests/test_devbuttons.gd"

# Quinn: shared helpers for the Spigot Flow outlets (0.3.6 item 6, test_spigot_levels.gd). One place for "load a batch of J jars and crank it",
# "run a batch to EMPTY and record its rounds", "the nozzles and streams of a level". Every number is read from the config or the scene.


## The group node a Spigot Flow level shows: level 0 is today's `Spigot`, level n the `SpigotLevel<n>` group.
func _sl_group_name(level: int) -> String:
	return "Spigot" if level == 0 else "SpigotLevel%d" % level


## The topmost scene node of the centrifuge (the main instance), where flying jars and their streams live.
func _sl_scene(c: Object) -> Node:
	var top: Node = c as Node
	while top != null and top.get_parent() != null and top.get_parent() != root:
		top = top.get_parent()
	return top


## Rounds a batch bottles in: each round = min(outlets, whole jars left). 5 jars at 4 outlets = [4, 1].
func _sl_rounds(whole: int, outlets: int) -> Array:
	var out: Array = []
	var left: int = whole
	while left > 0:
		var k: int = mini(outlets, left)
		out.append(k)
		left -= k
	return out


## A batch of `jars` jars (a fraction allowed) into the empty bucket, lid on, cranked until the extraction is over.
func _sl_load_batch(c: Object, jars: float) -> void:
	# add_cells takes its jars from the cell count (jar_amount is informational) and the bucket holds capacity_cells: cells carry what fits,
	# the rest of the batch rides in leftover_jars (which the batch's jars include), so batches of 5, 6 and 7.5 jars are reachable.
	var fj: float = float(cv("frame_jars"))
	var per_frame: float = float(_cpf())
	var cells: int = mini(roundi(jars * per_frame / fj), _bucket_cells())
	c.set("leftover_jars", jars - float(cells) * fj / per_frame)
	c.call("add_cells", cells, jars)
	c.call("close_lid")
	_land_lid(c)
	c.call("begin_crank")
	_crank_done(c)


## Sets the level in use and lets the centrifuge redraw (the scene is quiet, so nothing redraws by itself).
func _sl_set_level(c: Object, level: int) -> void:
	c.set("spigot_level_override", level)
	if c.has_method("update_spigot_level"):
		c.call("update_spigot_level")


## Listens to a centrifuge once: every jar_requested and jar_bottled with the test's clock, every bottling_done argument.
func _sl_hook(c: Object) -> Dictionary:
	var rec: Dictionary = {"clock": 0.0, "req": [], "bot": [], "done": []}
	c.connect("jar_requested", func(_d: Variant = 0.0, _o: Variant = 0) -> void: (rec["req"] as Array).append(float(rec["clock"])))
	c.connect("jar_bottled", func(_k: Variant = 0) -> void: (rec["bot"] as Array).append(float(rec["clock"])))
	c.connect("bottling_done", func(j: Variant = 0) -> void: (rec["done"] as Array).append(int(j)))
	return rec


## Clears the record before a batch is loaded: the first round's jar_requested can come as the crank ends, before _sl_run.
func _sl_reset(rec: Dictionary) -> void:
	rec["clock"] = 0.0
	(rec["req"] as Array).clear()
	(rec["bot"] as Array).clear()
	(rec["done"] as Array).clear()


## Starts bottling and steps advance() by dt until EMPTY (or the limit); fills rec. Returns true when it reached EMPTY.
func _sl_run(c: Object, rec: Dictionary, dt: float, limit: float) -> bool:
	_begin_bottling(c)
	var empty: int = _st(c, "EMPTY")
	while int(c.get("state")) != empty and float(rec["clock"]) < limit:
		rec["clock"] = float(rec["clock"]) + dt
		c.call("advance", dt)
	return int(c.get("state")) == empty


## Sizes of the groups of equal times, in order: the rounds seen in a list of event times.
func _sl_group_sizes(times: Array) -> Array:
	var sizes: Array = []
	var last: float = -1.0
	for t in times:
		if sizes.is_empty() or absf(float(t) - last) > 0.0005:
			sizes.append(1)
			last = float(t)
		else:
			sizes[sizes.size() - 1] = int(sizes[sizes.size() - 1]) + 1
	return sizes


## The time of each group of equal times, in order.
func _sl_group_times(times: Array) -> Array:
	var out: Array = []
	var last: float = -1.0
	for t in times:
		if out.is_empty() or absf(float(t) - last) > 0.0005:
			out.append(float(t))
			last = float(t)
	return out


## One game frame of the centrifuge's own clock: waits a frame, then advances it by the game time that frame took (tweens run on the same time).
func _sl_frame(c: Object, last: Array) -> void:
	await process_frame
	var now: int = _gus()
	c.call("advance", float(now - int(last[0])) / 1.0e6)
	last[0] = now


## Where each nozzle of a level stands (world): the shown group's `Nozzles` children; level 0 has one outlet, over the SpigotJar spot.
func _sl_nozzles(c: Object, level: int) -> Array:
	var out: Array = []
	var scene: Node = _sl_scene(c)
	if level == 0:
		var spot: Node3D = scene.find_child("SpigotJar", true, false) as Node3D
		if spot != null:
			out.append(spot.global_position)
		return out
	var grp: Node = scene.find_child(_sl_group_name(level), true, false)
	var nz: Node = grp.find_child("Nozzles", true, false) if grp != null else null
	if nz != null:
		for n in nz.get_children():
			if n is Node3D:
				out.append((n as Node3D).global_position)
	return out


## The pour streams the player can see now (visible in the tree).
func _sl_streams(c: Object) -> Array:
	var out: Array = []
	for s in _sl_scene(c).find_children("PourStream*","MeshInstance3D", true, false):
		if (s as Node3D).is_visible_in_tree():
			out.append(s)
	return out


## Horizontal (x, z) distance of two world points.
func _sl_dxz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A jar's drawn width: its JarGlass mesh's x size times the world scale.
func _sl_jar_width(jar: Node3D) -> float:
	var g: MeshInstance3D = jar.find_child("JarGlass", true, false) as MeshInstance3D
	if g == null or g.mesh == null:
		return 0.0
	return g.mesh.get_aabb().size.x * g.global_transform.basis.get_scale().x
