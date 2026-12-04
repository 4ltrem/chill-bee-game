# Implements 0.3.5 item 1 (game/specs/0.3.5-juice-pass.md): the one juice player, a child node "Juice" of main (no autoload).
# Observer (PATTERNS.md): game scripts only call burst/stream/tween (or emit signals Juice listens to); only this script knows meshes.
# Type Object: every effect is a preset in GameConfig.juice_presets (kind burst/stream/tween, mesh, material, count, lifetime...).
# Object Pool: bursts share `juice_pool_size` CPUParticles3D emitters; all busy: the oldest is reused. Past
# `juice_max_live_particles` a new burst shrinks its count (never queues). Off-screen bursts and hidden streams are culled.
class_name Juice
extends Node

const BASE_SIZE: float = 0.1   # mesh size (m) at preset scale 1.0

## The live player (set in _ready, cleared on exit); null in a scene without one, where fire_*() do nothing.
static var instance: Juice

## Accessibility (reduce motion): when true nothing plays. main.gd/settings set it.
var reduce_motion: bool = false

## Ids played, in order, since the last clear_played() (for tests).
var played: Array[String] = []

var _pool: Array[CPUParticles3D] = []
var _busy_until: Dictionary = {}     # CPUParticles3D -> game clock at which its burst ends
var _live: Dictionary = {}           # CPUParticles3D -> particle count of its burst
var _serial: int = 0
var _started: Dictionary = {}        # CPUParticles3D -> serial of its last start
var _streams: Dictionary = {}        # id -> {"emitter": CPUParticles3D, "on": bool, "view": Node}
var _clock: float = 0.0              # game seconds, advanced in _process
var _warned: Dictionary = {}
var _meshes: Dictionary = {}         # mesh name -> Mesh
var _materials: Dictionary = {}      # path -> Material


func _ready() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _cfg() -> GameConfig:
	return GameConfig.live()


## One-shot calls for scripts: do nothing without a player.
static func fire_burst(id: String, world_position: Vector3) -> void:
	if instance != null:
		instance.burst(id, world_position)


func clear_played() -> void:
	played.clear()


## Particles alive now (bursts still running plus streams that are emitting).
func live_particles() -> int:
	var total: int = 0
	for emitter: CPUParticles3D in _live:
		if _clock < float(_busy_until.get(emitter, 0.0)):
			total += int(_live[emitter])
	for id: String in _streams:
		var s: Dictionary = _streams[id]
		if (s["emitter"] as CPUParticles3D).emitting:
			total += (s["emitter"] as CPUParticles3D).amount
	return total


## Plays the burst preset `id` at `world_position`. Returns true when it played.
func burst(id: String, world_position: Vector3) -> bool:
	return burst_with(id, world_position, {})


## Like `burst`, but `overrides` replace preset keys for this call (e.g. count, lifetime, mesh), so a spec's config values
## drive the effect. No Dictionary default argument and no `merged()`: the 0.3.5 C3 version crashed Godot 4.2.1 at start (12/4).
func burst_with(id: String, world_position: Vector3, overrides: Dictionary) -> bool:
	var preset: Dictionary = _preset(id, "burst").duplicate()
	if preset.is_empty() or not _allowed():
		return false
	for key: Variant in overrides:
		preset[key] = overrides[key]
	if _cfg().juice_cull_offscreen and not _on_screen(world_position):
		return false
	var emitter: CPUParticles3D = _take_emitter()
	if emitter == null:
		return false
	_live.erase(emitter)   # a reused emitter's old particles no longer count
	var count: int = int(preset.get("count", 8))
	count = mini(count, _cfg().juice_max_live_particles - live_particles())
	if count <= 0:
		return false
	_configure(emitter, preset, count)
	emitter.global_position = world_position
	emitter.one_shot = true
	_serial += 1
	_started[emitter] = _serial
	_live[emitter] = count
	_busy_until[emitter] = _clock + float(preset.get("lifetime", 0.6))
	emitter.restart()
	emitter.emitting = true
	played.append(id)
	return true


## Starts or stops the stream preset `id`. `at` (a Node3D) carries the emitter and is its view: with culling on, the stream
## stops while `at` is not visible in the tree.
func stream(id: String, on: bool, at: Node3D = null) -> void:
	var preset: Dictionary = _preset(id, "stream")
	if preset.is_empty():
		return
	var s: Dictionary = _streams.get(id, {})
	if s.is_empty():
		if not on:
			return
		var emitter := CPUParticles3D.new()
		emitter.name = "Stream_" + id
		add_child(emitter)
		s = {"emitter": emitter, "on": false, "view": null}
		_streams[id] = s
	var e: CPUParticles3D = s["emitter"]
	if at != null and e.get_parent() != at:
		e.reparent(at, false)
	s["view"] = at
	var was_on: bool = bool(s["on"])
	s["on"] = on and _allowed()
	if bool(s["on"]) and not was_on:
		_configure(e, preset, mini(int(preset.get("count", 8)), maxi(_cfg().juice_max_live_particles - live_particles(), 1)))
		e.one_shot = false
		played.append(id)
	_apply_stream(s)


## Sets a running stream's rate (particles per second) and particle lifetime (0.3.5 item 4); amount is only written when it changes.
func stream_rate(id: String, per_second: float, lifetime: float) -> void:
	if not _streams.has(id):
		return
	var e: CPUParticles3D = (_streams[id] as Dictionary)["emitter"]
	var want: int = maxi(ceili(per_second * lifetime), 1)
	if e.amount != want:
		e.amount = want
	if not is_equal_approx(e.lifetime, lifetime):
		e.lifetime = lifetime


## The emitter of stream `id` (null before its first start), so a script can place it.
func stream_emitter(id: String) -> CPUParticles3D:
	if not _streams.has(id):
		return null
	return (_streams[id] as Dictionary)["emitter"]


## Plays the tween preset `id` on `node` (a pulse of `property` to `to` times its value and back over `lifetime`).
func tween(id: String, node: Node) -> Tween:
	var preset: Dictionary = _preset(id, "tween")
	if preset.is_empty() or node == null or not _allowed() or not node.is_inside_tree():
		return null
	var property: String = str(preset.get("property", "scale"))
	var start: Variant = node.get(property)
	var peak: Variant = start * float(preset.get("to", 1.2))
	var half: float = float(preset.get("lifetime", 0.2)) * 0.5
	var tw: Tween = node.create_tween()
	tw.tween_property(node, property, peak, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, property, start, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	played.append(id)
	return tw


func _process(delta: float) -> void:
	_clock += delta
	for id: String in _streams:
		_apply_stream(_streams[id])


func _apply_stream(s: Dictionary) -> void:
	var e: CPUParticles3D = s["emitter"]
	var shown: bool = true
	if _cfg().juice_cull_offscreen and s["view"] != null:
		shown = is_instance_valid(s["view"]) and (s["view"] as Node3D).is_visible_in_tree()
	e.emitting = bool(s["on"]) and shown and _allowed()


func _allowed() -> bool:
	return _cfg().juice_enabled and not reduce_motion


func _preset(id: String, kind: String) -> Dictionary:
	var presets: Dictionary = _cfg().juice_presets
	if not presets.has(id):
		_warn_once(id, "Juice: no preset for '%s' in config juice_presets." % id)
		return {}
	var preset: Dictionary = presets[id]
	if str(preset.get("kind", "")) != kind:
		_warn_once(id, "Juice: preset '%s' is not a %s." % [id, kind])
		return {}
	return preset


func _on_screen(point: Vector3) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(point):
		return camera == null
	return get_viewport().get_visible_rect().has_point(camera.unproject_position(point))


## A free pooled emitter, a new one while the pool is below its size, else the oldest busy one.
func _take_emitter() -> CPUParticles3D:
	var size: int = maxi(_cfg().juice_pool_size, 1)
	var oldest: CPUParticles3D = null
	for i in mini(_pool.size(), size):
		var e: CPUParticles3D = _pool[i]
		if _clock >= float(_busy_until.get(e, 0.0)):
			return e
		if oldest == null or int(_started[e]) < int(_started[oldest]):
			oldest = e
	if _pool.size() < size:
		var fresh := CPUParticles3D.new()
		fresh.name = "Burst_%d" % _pool.size()
		fresh.emitting = false
		add_child(fresh)
		_pool.append(fresh)
		_started[fresh] = 0
		return fresh
	return oldest


func _configure(e: CPUParticles3D, preset: Dictionary, count: int) -> void:
	e.amount = maxi(count, 1)
	e.lifetime = float(preset.get("lifetime", 0.6))
	e.explosiveness = 1.0 if str(preset.get("kind", "burst")) == "burst" else 0.0
	e.direction = preset.get("direction", Vector3.UP)
	e.spread = float(preset.get("spread", 45.0))
	e.gravity = Vector3(0.0, float(preset.get("gravity", -9.8)), 0.0)
	e.initial_velocity_min = float(preset.get("speed", 1.5)) * 0.6
	e.initial_velocity_max = float(preset.get("speed", 1.5))
	var scale_value: float = float(preset.get("scale", 1.0))
	e.scale_amount_min = scale_value * 0.7
	e.scale_amount_max = scale_value
	e.scale_amount_curve = _grow_curve() if bool(preset.get("grow", false)) else null   # item 6: puffs grow over their life
	e.color_ramp = _fade_ramp() if bool(preset.get("fade", false)) else null            # and fade out (needs a material that uses vertex colour)
	e.mesh = _mesh(str(preset.get("mesh", "sphere")))
	e.material_override = _material(str(preset.get("material", "")))


var _grow: Curve
var _fade: Gradient


func _grow_curve() -> Curve:
	if _grow == null:
		_grow = Curve.new()
		_grow.add_point(Vector2(0.0, 0.3))
		_grow.add_point(Vector2(1.0, 1.0))
	return _grow


func _fade_ramp() -> Gradient:
	if _fade == null:
		_fade = Gradient.new()
		_fade.set_color(0, Color(1, 1, 1, 1))
		_fade.set_color(1, Color(1, 1, 1, 0))
	return _fade


func _mesh(mesh_name: String) -> Mesh:
	if _meshes.has(mesh_name):
		return _meshes[mesh_name]
	var m: Mesh
	if mesh_name == "quad":
		var q := QuadMesh.new()
		q.size = Vector2(BASE_SIZE, BASE_SIZE)
		m = q
	elif mesh_name == "plane":
		var pl := PlaneMesh.new()   # 0.3.5 item 8: petals
		pl.size = Vector2(BASE_SIZE, BASE_SIZE)
		m = pl
	elif mesh_name == "prism":
		var p := PrismMesh.new()
		p.size = Vector3(BASE_SIZE, BASE_SIZE, BASE_SIZE * 0.3)
		m = p
	else:
		var s := SphereMesh.new()
		s.radius = BASE_SIZE * 0.5
		s.height = BASE_SIZE
		s.radial_segments = 6
		s.rings = 3
		m = s
	_meshes[mesh_name] = m
	return m


func _material(path: String) -> Material:
	if path == "":
		return null
	if _materials.has(path):
		return _materials[path]
	var mat: Material = null
	if ResourceLoader.exists(path):
		mat = load(path) as Material
	else:
		_warn_once(path, "Juice: material '%s' missing." % path)
	_materials[path] = mat
	return mat


func _warn_once(key: String, text: String) -> void:
	if not _warned.has(key):
		_warned[key] = true
		push_warning(text)
