# Implements GDD 3 (Heated Uncapping Fork) look for 0.2 (game/specs/0.2-first-automation.md, item 3 look).
# On FarmWorld/UncapFork (scenes/props/uncapping_fork.tscn): follows the drag point over the combs, hidden when the drag ends.
# With Heated Fork >= 1 the shared head material's albedo goes steel -> crank orange -> steel once per fork_pulse_seconds
# (a colour tween only, emission stays off). Nodes used: Head (its meshes share one StandardMaterial3D), Handle.
class_name UncapFork
extends Node3D

## Peak colour: crank orange (STYLE_GUIDE Accent 0.95, 0.50, 0.20); Bob may override from fork-r4-c-hot's head material.
@export var hot_color: Color = Color(0.95, 0.50, 0.20)
## Pulse length when the config has no `fork_pulse_seconds` yet. PLACEHOLDER: the key belongs to the Heated Fork goal.
@export var fallback_pulse_seconds: float = 1.0

var config: GameConfig = GameConfig.live()
## Test hook: a level >= 0 replaces the Economy's Heated Fork level.
var heated_level_override: int = -1
## Test hook: a value >= 0 replaces the Economy's Long Fork level (0.4 item 1).
var long_fork_override: int = -1
var _normal_head: Dictionary = {}
var _long_head: Dictionary = {}

## 0.3.3 item 19: show the ReachRing (the icon recipe sets it; the Dev panel's "Show UI bounds" also shows it).
@export var show_reach: bool = false:
	set(value):
		show_reach = value
		update_reach_ring()
## PLACEHOLDER ring colour (designer confirms at the 0.3.3 play-test).
@export var reach_color: Color = Color(1.0, 0.85, 0.2, 0.35)

var _ui_bounds_on: bool = false
var _reach_ring: MeshInstance3D
var _comb: Honeycomb
var _head_material: StandardMaterial3D
const SQRT2: float = 1.4142135623731
var _head_meshes: Array[MeshInstance3D] = []
var _tine_meshes: Array[MeshInstance3D] = []
var _steel: Color
var _pulse_t: float = 0.0
var _dragging: bool = false
var _return_tween: Tween
var _rest_scale: Vector3 = Vector3.ONE
var _has_rest_scale: bool = false


func _ready() -> void:
	visible = false
	var head: Node = find_child("Head", true, false)
	_normal_head = _collect_head(head)
	if head == null:
		CellFlight.warn_once("ForkHead", "uncap_fork.gd: no Head node (see game/specs/0.2-node-handoff.md).")
	var long_head: Node = find_child("LongHead", true, false)   # 0.4 item 1: Bob's colorbox head whose tines span the frame's rows
	if long_head != null:
		_long_head = _collect_head(long_head)
		(long_head as Node3D).visible = false
	_select_head()
	update_reach_ring()


## One head group's meshes: {"node", "meshes", "tines", "material", "steel"}; the footprint is the tines only (the crossbar and
## ferrule pulled its centre off the tines), and every mesh is collected (the footprint needs all the tines).
func _collect_head(head: Node) -> Dictionary:
	# 12/12 (L73): plain local arrays, no typed Array inside a Dictionary cast back and appended to (Godot 4.2.1 crashed, 0xC0000005)
	var meshes: Array = []
	var tines: Array = []
	var mat: StandardMaterial3D = null
	if head != null:
		for child in head.find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = child as MeshInstance3D
			meshes.append(mesh)
			if String(mesh.name).begins_with("Tine"):
				tines.append(mesh)
			var m: Material = mesh.material_override if mesh.material_override != null else mesh.get_active_material(0)
			if mat == null and m is StandardMaterial3D:
				mat = m as StandardMaterial3D
	var steel: Color = Color.WHITE
	if mat != null:
		steel = mat.albedo_color
		mat.emission_enabled = false
	return {"node": head, "meshes": meshes, "tines": tines, "material": mat, "steel": steel}


## 0.4 item 1: with the Long Fork owned (and a LongHead in the scene) LongHead shows in place of Head; the pulse and the footprint follow it.
func _select_head() -> void:
	var use_long: bool = owns_long_fork() and _long_head.get("node") != null
	var g: Dictionary = _long_head if use_long else _normal_head
	if _head_material != null:
		_apply(0.0)   # put the head we leave back to steel
	var n: Node3D = _normal_head.get("node") as Node3D
	if n != null:
		n.visible = not use_long
	var l: Node3D = _long_head.get("node") as Node3D
	if l != null:
		l.visible = use_long
	_head_meshes.assign(g.get("meshes", []))
	_tine_meshes.assign(g.get("tines", []))
	_head_material = g["material"] as StandardMaterial3D
	_steel = g["steel"]


## True when the fork shows the Long Fork's head (Economy level "long_fork" >= 1, or the test hook).
func owns_long_fork() -> bool:
	return (UpgradeLevel.of("long_fork") if long_fork_override < 0 else long_fork_override) >= 1


## Dev panel's "Show UI bounds" on/off: shows the ring while the fork is out.
func set_ui_bounds(on: bool) -> void:
	_ui_bounds_on = on
	update_reach_ring()


## 0.3.3 item 19: the ReachRing, a flat translucent ring under the head, radius = the real reach (Honeycomb.reach_for_level x cell pitch
## x the comb's scale), lying in the comb's plane. Hidden unless show_reach or UI bounds.
func update_reach_ring() -> void:
	if not is_inside_tree():
		return
	var want: bool = show_reach or _ui_bounds_on
	if _reach_ring == null:
		if not want:
			return
		_reach_ring = MeshInstance3D.new()
		_reach_ring.name = "ReachRing"
		var disc := CylinderMesh.new()   # designer, 2026-12-06: the real uncap circle (Honeycomb.uncap_ellipse) around the tines; unit radius, scaled (a, thin, b)
		disc.top_radius = 1.0
		disc.bottom_radius = 1.0
		disc.height = 1.0
		disc.radial_segments = 48
		disc.rings = 1
		_reach_ring.mesh = disc
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = reach_color
		_reach_ring.material_override = mat
		_reach_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_reach_ring)
	_reach_ring.visible = want
	_place_reach_box()


## Lays the ReachRing over Honeycomb.uncap_box() in the comb's plane, so the drawn box is exactly what uncaps.
func _place_reach_box() -> void:
	if _reach_ring == null or not _reach_ring.visible:
		return
	if _comb == null or not is_instance_valid(_comb):
		_comb = get_tree().root.find_child("Honeycomb", true, false) as Honeycomb
	if _comb == null or not _comb.is_inside_tree():
		_place_reach_box_alone()
		return
	var ell: Vector4 = _comb.uncap_ellipse()
	if ell.z <= 0.0:
		return
	var local := Transform3D(Basis.from_scale(Vector3(ell.z, 0.01, ell.w)), Vector3(ell.x, _comb.cell_plane_y() + 0.02, ell.y))
	_reach_ring.global_transform = _comb.global_transform * local


## 0.3.3 item 19 / designer 2026-12-06: no Honeycomb in the tree (the icon shot): the same circle from config, centred on the tines and
## facing the camera (flat in the fork's plane if there is no camera). The uncap_cell_margin term is dropped (it needs a comb's cell radius).
func _place_reach_box_alone() -> void:
	var rect: Rect2 = head_footprint(global_transform.affine_inverse())
	if rect.size == Vector2.ZERO:
		return
	var grow: float = Honeycomb.reach_for_level(config, heated_level()) / maxf(config.uncap_radius, 0.001)
	var ra: float = rect.size.x * 0.5 * SQRT2 * grow
	var rb: float = rect.size.y * 0.5 * SQRT2 * grow
	var c: Vector2 = rect.get_center()
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam == null:
		_reach_ring.transform = Transform3D(Basis.from_scale(Vector3(ra, 0.01, rb)), Vector3(c.x, 0.02, c.y))
		return
	# facing the camera: the ellipse is the tines' footprint as the camera sees it (screen-right and screen-up extents), centred on it
	var cb: Basis = cam.global_basis.orthonormalized()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var mid := Vector3.ZERO
	var n: int = 0
	for mesh in (_tine_meshes if not _tine_meshes.is_empty() else _head_meshes):
		var box: AABB = mesh.get_aabb()
		for k in 8:
			var p: Vector3 = mesh.global_transform * box.get_endpoint(k)
			var u: float = p.dot(cb.x)
			var v: float = p.dot(cb.y)
			lo = Vector2(minf(lo.x, u), minf(lo.y, v))
			hi = Vector2(maxf(hi.x, u), maxf(hi.y, v))
			mid += p
			n += 1
	mid /= float(maxi(n, 1))
	var cu: float = (lo.x + hi.x) * 0.5
	var cv: float = (lo.y + hi.y) * 0.5
	var centre: Vector3 = mid + cb.x * (cu - mid.dot(cb.x)) + cb.y * (cv - mid.dot(cb.y))
	# C2 (0.3.6 item 2): with a perspective camera the orthographic extents above sit off the footprint the lens shows, so centre the
	# ring on the screen-space centre of the projected tine corners, put back into the world at the tines' depth.
	var slo := Vector2(INF, INF)
	var shi := Vector2(-INF, -INF)
	var projected_ok: bool = true
	for mesh in (_tine_meshes if not _tine_meshes.is_empty() else _head_meshes):
		var sbox: AABB = mesh.get_aabb()
		for k in 8:
			var sp: Vector3 = mesh.global_transform * sbox.get_endpoint(k)
			if cam.is_position_behind(sp):
				projected_ok = false
				continue
			var s: Vector2 = cam.unproject_position(sp)
			slo = Vector2(minf(slo.x, s.x), minf(slo.y, s.y))
			shi = Vector2(maxf(shi.x, s.x), maxf(shi.y, s.y))
	if projected_ok and slo.x < INF:
		var depth: float = (mid - cam.global_position).dot(-cam.global_basis.z)
		var ray_dir: Vector3 = cam.project_ray_normal((slo + shi) * 0.5)
		var cosa: float = ray_dir.dot(-cam.global_basis.z)
		if cosa > 0.0001:
			centre = cam.project_ray_origin((slo + shi) * 0.5) + ray_dir * (depth / cosa)
	# icon only (designer 12/6 "fix it anyways"): the true growth (x6 at Heated 5) zooms the shot out until the fork is a speck, so the icon
	# grows the ellipse by sqrt(grow): each level still visibly bigger, the fork stays the subject. In game the ring is the real reach.
	var icon_grow: float = sqrt(maxf(grow, 0.0))
	ra = (hi.x - lo.x) * 0.5 * SQRT2 * icon_grow
	rb = (hi.y - lo.y) * 0.5 * SQRT2 * icon_grow
	var facing: Basis = cb * Basis(Vector3.RIGHT, PI * 0.5)   # the disc's up axis points back at the camera; its z axis is screen-vertical
	_reach_ring.global_transform = Transform3D(facing * Basis.from_scale(Vector3(ra, 0.01, rb)), centre)   # Basis.scaled_local is 4.3+; this is the same local scale in 4.2


## 0.3.3 item 15: the head's footprint (the tines, as drawn) in `space`'s local x/z: Rect2(min, size). Empty Rect2 when no Head.
## `space` is the comb's global transform inverse, so the rect is in the comb's plane whatever the camera does.
func head_footprint(to_comb_local: Transform3D) -> Rect2:
	if _head_meshes.is_empty():
		return Rect2()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for mesh in (_tine_meshes if not _tine_meshes.is_empty() else _head_meshes):
		var box: AABB = mesh.get_aabb()
		var xf: Transform3D = to_comb_local * mesh.global_transform
		for c in 8:
			var p: Vector3 = xf * box.get_endpoint(c)
			lo.x = minf(lo.x, p.x)
			lo.y = minf(lo.y, p.z)
			hi.x = maxf(hi.x, p.x)
			hi.y = maxf(hi.y, p.z)
	return Rect2(lo, hi - lo)


func heated_level() -> int:
	return heated_level_override if heated_level_override >= 0 else UpgradeLevel.of("heated_fork")


func pulse_seconds() -> float:
	var v: Variant = config.get("fork_pulse_seconds")
	return maxf(float(v) if v != null else fallback_pulse_seconds, 0.05)


## 0.3.3 item 13: main.gd sets a Callable returning the Harvest circle's centre in world space (at the fork's depth), or null-less
## default Vector3 when unknown. The fork grows out of it on a press and flies back into it on a release.
var icon_world: Callable = Callable()
## Emitted when the fork leaves (true) or is back in (false) the circle: main.gd hides the circle's fork glyph while it is out.
signal out_changed(is_out: bool)
## Emitted when the fork reaches the drag point after leaving the circle.
signal arrived

var _out_t: float = 1.0       # 0..1 progress of the trip from the circle (or from where it was) to the drag point
var _out_from: Vector3 = Vector3.ZERO
var _out_scale_from: float = 1.0
var _is_out: bool = false


## True once the fork has reached the drag point (cells uncap only then). Always true when it never flew (no circle to leave).
func has_arrived() -> bool:
	return _out_t >= 1.0


func _set_out(on: bool) -> void:
	if on != _is_out:
		_is_out = on
		out_changed.emit(on)


## The fork follows the drag: on a press it grows out of the circle's centre and travels to `world_position` (the drag point on the
## combs) over fork_return_seconds, then follows it. A press during the return starts out again from where the fork is.
func follow(world_position: Vector3) -> void:
	if not _dragging:
		var was_visible: bool = visible
		if not _has_rest_scale:
			_rest_scale = scale
			_has_rest_scale = true
		var scale_now: float = scale.x / _rest_scale.x if _rest_scale.x != 0.0 else 1.0
		_cancel_return()
		_dragging = true
		_pulse_t = 0.0
		_select_head()   # 0.4 item 1: the Long Fork may have been bought since the last drag
		update_reach_ring()   # the level may have changed since the last drag
		var seconds: float = float(config.fork_return_seconds)
		var origin: Vector3 = icon_world.call() if icon_world.is_valid() else Vector3.INF
		if seconds > 0.0 and (was_visible or origin != Vector3.INF):
			_out_from = global_position if was_visible else origin
			_out_scale_from = scale_now if was_visible else 0.01
			_out_t = 0.0
			global_position = _out_from
			scale = _rest_scale * maxf(_out_scale_from, 0.01)
		else:
			_out_t = 1.0
		visible = true
		_set_out(true)
	if _out_t >= 1.0:
		global_position = world_position
	else:
		_out_to = world_position


var _out_to: Vector3 = Vector3.ZERO


## The drag ended: the fork flies back into the circle, shrinking, then hides and the head returns to steel.
func release() -> void:
	if not visible:
		_dragging = false
		return
	if not _dragging and _return_tween != null and _return_tween.is_running():
		return   # already flying back (e.g. a frame ended after the release, main.gd _on_frame_done): restarting would stretch the return past fork_return_seconds
	var target: Vector3 = icon_world.call() if icon_world.is_valid() else Vector3.INF
	if target == Vector3.INF:
		_cancel_return()
		_dragging = false
		visible = false
		_out_t = 1.0
		_pulse_t = 0.0
		_apply(0.0)
		_set_out(false)
		return
	return_to(target)


## 0.2 item 10: the zoom ended with the fork still shown: it moves to `world_target` (the Harvest icon's spot) and shrinks
## into it over fork_return_seconds, then hides. No-op when hidden.
func return_to(world_target: Vector3) -> void:
	if not visible:
		return
	_dragging = false
	_out_t = 1.0
	_apply(0.0)
	if _return_tween != null:
		_return_tween.kill()
	var seconds: float = float(config.fork_return_seconds)
	if seconds <= 0.0:
		_finish_return()
		return
	if not _has_rest_scale:
		_rest_scale = scale
		_has_rest_scale = true
	_return_target = world_target
	_return_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_return_tween.tween_property(self, "global_position", world_target, seconds)
	_return_tween.tween_property(self, "scale", _rest_scale * 0.01, seconds)
	_return_tween.chain().tween_callback(_finish_return)


func _cancel_return() -> void:
	if _return_tween != null:
		_return_tween.kill()
		_return_tween = null
	if _has_rest_scale:
		scale = _rest_scale


var _return_target: Vector3 = Vector3.INF


func _finish_return() -> void:
	if _return_target != Vector3.INF:
		global_position = _return_target   # land exactly on the icon: a frame hitch must not leave the prop short of it
		_return_target = Vector3.INF
	visible = false
	_dragging = false
	_pulse_t = 0.0
	_apply(0.0)
	if _has_rest_scale:
		scale = _rest_scale
	_set_out(false)


## 0 at the start, 1 at the peak (half the pulse), 0 at the end: the head's blend toward crank orange at pulse time t.
func pulse_blend(t: float) -> float:
	var u: float = fposmod(t / pulse_seconds(), 1.0)
	return 1.0 - absf(2.0 * u - 1.0)


func _process(delta: float) -> void:
	if _out_t < 1.0 and _dragging:   # growing out of the circle toward the (moving) drag point
		var seconds: float = maxf(float(config.fork_return_seconds), 0.01)
		_out_t = minf(_out_t + delta / seconds, 1.0)
		var e: float = sin(_out_t * PI * 0.5)
		global_position = _out_from.lerp(_out_to, e)
		var k: float = lerpf(_out_scale_from, 1.0, e)
		scale = _rest_scale * maxf(k, 0.01)
		if _out_t >= 1.0:
			global_position = _out_to
			arrived.emit()
	_place_reach_box()
	if not _dragging:
		return
	if heated_level() < 1:
		_apply(0.0)
		return
	_pulse_t += delta
	_apply(pulse_blend(_pulse_t))


func _apply(blend: float) -> void:
	if _head_material != null:
		_head_material.albedo_color = _steel.lerp(hot_color, blend)
