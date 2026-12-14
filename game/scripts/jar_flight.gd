# Implements GDD 2 (Stage 2: bottling) for 0.1.2 (game/specs/0.1.2-bottling-and-sale.md, change 5): a jar flies along an arc, from the
# crate to the spigot, or from the spigot or crate onto the truck or back into the crate. Visual only: callers have already counted
# the jar and use on_land to reveal it where it arrives (same convention as CellFlight). Without the jar scene, or outside the tree,
# on_land still fires (at once outside the tree, on time otherwise). Loaded by preload (no class_name): no class cache refresh needed.
extends RefCounted

const JAR_SCENE_PATH := "res://scenes/props/jar.tscn"

const PARTICLE_HONEY := "res://materials/particle_honey.tres"

static var _scene: PackedScene


## A jar instance (not in the tree), or null when jar.tscn is missing.
static func make_jar() -> Node3D:
	if _scene == null:
		if not ResourceLoader.exists(JAR_SCENE_PATH):
			CellFlight.warn_once(JAR_SCENE_PATH, "%s not found (Bob builds it): no jars are drawn." % JAR_SCENE_PATH)
			return null
		_scene = load(JAR_SCENE_PATH) as PackedScene
	return _scene.instantiate() as Node3D


## Flies a jar from `from` to `to` (world space) over `seconds` after `delay`. `full` draws it full with its lid (flying out) or
## empty (flying in). `jar_scale` is the drawn size (the world scale of the jars it flies between).
static func launch(host: Node, from: Vector3, to: Vector3, seconds: float, arc: float, delay: float, full: bool,
		jar_scale: float, on_land: Callable) -> void:
	if not host.is_inside_tree():
		if on_land.is_valid():
			on_land.call()
		return
	var tree: SceneTree = host.get_tree()
	var jar: Node3D = make_jar()
	if jar == null:
		var timer: SceneTreeTimer = tree.create_timer(maxf(delay + seconds, 0.001))
		timer.timeout.connect(func() -> void:
			if is_instance_valid(host) and on_land.is_valid():
				on_land.call())
		return
	var parent: Node = host   # the scene the host belongs to (its topmost node below the root), so the jar lives and dies with it
	while parent.get_parent() != null and parent.get_parent() != tree.root:
		parent = parent.get_parent()
	parent.add_child(jar)
	jar.visible = false
	jar.global_position = from
	jar.scale = Vector3.ONE * jar_scale
	JarFill.set_fraction(jar, 1.0 if full else 0.0)
	var tween: Tween = jar.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_callback(jar.show)
	tween.tween_method(func(t: float) -> void:
		jar.global_position = from.lerp(to, t) + Vector3.UP * (arc * 4.0 * t * (1.0 - t)), 0.0, 1.0, maxf(seconds, 0.001))
	tween.tween_callback(func() -> void:
		if full:
			SfxPlayer.fire("jar_clink")   # 0.3.4: a full jar lands (an empty one flying in is silent)
		if is_instance_valid(host) and on_land.is_valid():
			on_land.call()
		jar.queue_free())


## One jar's whole trip at the spigot: it flies from `from` to `to` (empty), then fills over `fill_seconds` and gets its lid, and waits
## there until send() takes it onward. Returns the jar node (null if no jar scene or outside the tree: the caller then has no carrier).
static func fetch(host: Node, from: Vector3, to: Vector3, seconds: float, arc: float, delay: float, jar_scale: float,
		fill_seconds: float, nozzle: Vector3 = Vector3.INF) -> Node3D:
	if not host.is_inside_tree():
		return null
	var jar: Node3D = make_jar()
	if jar == null:
		return null
	var parent: Node = host
	while parent.get_parent() != null and parent.get_parent() != host.get_tree().root:
		parent = parent.get_parent()
	parent.add_child(jar)
	jar.visible = false
	jar.global_position = from
	jar.scale = Vector3.ONE * jar_scale
	JarFill.set_fraction(jar, 0.0)
	var tween: Tween = jar.create_tween()
	jar.set_meta("trip_tween", tween)
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_callback(jar.show)
	tween.tween_method(func(t: float) -> void:
		jar.global_position = from.lerp(to, t) + Vector3.UP * (arc * 4.0 * t * (1.0 - t)), 0.0, 1.0, maxf(seconds, 0.001))
	tween.tween_callback(func() -> void:
		SfxPlayer.pour_start(jar)   # 0.3.4: honey_pour starts with the fill; JarFill.set_full fades it
		_pour_start(host, jar, to, nozzle))
	tween.tween_method(func(f: float) -> void: JarFill.set_fraction(jar, f), 0.0, 0.999, maxf(fill_seconds, 0.001))
	tween.tween_callback(func() -> void:
		JarFill.set_full(jar)
		_pour_end(jar, true))
	return jar


## 0.3.5 item 5, 0.3.6 item 6: the pour stream, a honey CylinderMesh "PourStream" from the jar's nozzle (`nozzle`, world; Vector3.INF = the
## Spigot's tip) down to the jar. Each filling jar has its own. It stretches down at once when the fill starts and snaps up when it ends
## (or is freed with the jar). Extra streams get readable names PourStream2, PourStream3... (add_child force_readable_name). Radius = pour_stream_radius at every level.
static func _pour_start(host: Node, jar: Node3D, to: Vector3, nozzle: Vector3 = Vector3.INF) -> void:
	if not is_instance_valid(host) or not is_instance_valid(jar) or not jar.is_inside_tree():
		return
	var config: GameConfig = GameConfig.live()
	var spigot: Node3D = host.find_child("Spigot", true, false) as Node3D
	var top: Vector3 = to + Vector3.UP * 0.5
	var radius: float = config.pour_stream_radius
	if nozzle != Vector3.INF:
		top = nozzle
	elif spigot != null and spigot.is_inside_tree():
		top = spigot.global_position
	var length: float = top.y - to.y
	if length <= 0.01:
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 1.0
	mesh.radial_segments = 8
	mesh.rings = 1
	if ResourceLoader.exists(PARTICLE_HONEY):
		mesh.material = load(PARTICLE_HONEY) as Material
	var stream := MeshInstance3D.new()
	stream.name = "PourStream"
	stream.mesh = mesh
	jar.get_parent().add_child(stream, true)
	stream.global_position = Vector3(to.x, top.y - length * 0.5, to.z)   # over the visible jar, from the spigot mouth's height
	stream.scale = Vector3(1.0, length, 1.0)
	jar.set_meta("pour_stream", stream)
	jar.tree_exiting.connect(func() -> void: _pour_end(jar, false))


## Ends the jar's pour stream: snaps it up to the spigot over a blink (`snap`), or frees it at once (the jar is leaving).
static func _pour_end(jar: Node3D, snap: bool) -> void:
	if not is_instance_valid(jar):
		return
	if not jar.has_meta("pour_stream"):
		return
	var stream: Variant = jar.get_meta("pour_stream", null)
	jar.remove_meta("pour_stream")
	if not (stream is MeshInstance3D) or not is_instance_valid(stream):
		return
	var s: MeshInstance3D = stream as MeshInstance3D
	if not snap or not s.is_inside_tree():
		s.queue_free()
		return
	var top_y: float = s.global_position.y + s.scale.y * 0.5
	var tween: Tween = s.create_tween()
	tween.tween_method(func(k: float) -> void:
		var h: float = maxf(s.scale.y * k, 0.001)
		s.scale.y = h
		s.global_position.y = top_y - h * 0.5, 1.0, 0.0, 0.08)
	tween.tween_callback(s.queue_free)


## The seconds an info cue takes: Reduce motion plays it at juice_reduced_seconds_scale of its length (0.3.5 item 2).
static func _cue_seconds(seconds: float) -> float:
	var juice: Juice = Juice.instance
	if juice != null and juice.reduce_motion:
		return seconds * GameConfig.live().juice_reduced_seconds_scale
	return seconds


## 0.3.5 item 5: the lid pops on (JarLid scale up to lid_pop_scale and back over lid_pop_seconds) when the jar is bottled.
static func lid_pop(jar: Node3D) -> void:
	if not is_instance_valid(jar) or not jar.is_inside_tree():
		return
	JarFill.set_fraction(jar, 1.0)
	var lid: Node3D = jar.get_node_or_null("JarLid") as Node3D
	if lid == null:
		return
	var config: GameConfig = GameConfig.live()
	var rest: Vector3 = lid.scale
	var half: float = maxf(_cue_seconds(config.lid_pop_seconds) * 0.5, 0.001)
	var tween: Tween = lid.create_tween()
	tween.tween_property(lid, "scale", rest * config.lid_pop_scale, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(lid, "scale", rest, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


## A landing jar squashes: y down and x/z up by jar_land_squash, then back, over jar_land_seconds. Frees the jar after.
static func _land_squash(jar: Node3D) -> void:
	var config: GameConfig = GameConfig.live()
	var rest: Vector3 = jar.scale
	var half: float = maxf(_cue_seconds(config.jar_land_seconds) * 0.5, 0.001)
	var squash: float = config.jar_land_squash
	var tween: Tween = jar.create_tween()
	tween.tween_property(jar, "scale", rest * Vector3(1.0 + squash, 1.0 - squash, 1.0 + squash), half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(jar, "scale", rest, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(jar.queue_free)


## The jar from fetch() leaves from where it is to `to` after `delay` (full, with its lid), then on_land runs and it is freed.
static func send(host: Node, jar: Node3D, to: Vector3, seconds: float, arc: float, delay: float, to_scale: float,
		on_land: Callable) -> void:
	if not is_instance_valid(jar):
		if on_land.is_valid():
			on_land.call()
		return
	var old: Variant = jar.get_meta("trip_tween", null)
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	JarFill.set_full(jar)
	_pour_end(jar, false)
	jar.show()
	var from: Vector3 = jar.global_position
	var from_scale: float = jar.scale.x
	var tween: Tween = jar.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_method(func(t: float) -> void:
		jar.global_position = from.lerp(to, t) + Vector3.UP * (arc * 4.0 * t * (1.0 - t))
		jar.scale = Vector3.ONE * lerpf(from_scale, to_scale, t), 0.0, 1.0, maxf(seconds, 0.001))
	tween.tween_callback(func() -> void:
		SfxPlayer.fire("jar_clink")   # 0.3.4: a full jar lands on the truck bed or in the crate
		if is_instance_valid(host) and on_land.is_valid():
			on_land.call()
		_land_squash(jar))   # 0.3.5 item 5: squash, then free
