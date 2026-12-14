# Implements GDD 2 (Stage 1: the hive lid and the centrifuge lid) for 0.1.1 (game/specs/0.1.1-playtest-fixes.md, change 2).
# One lid's path: it lifts straight up by config.lid_lift_height over lid_lift_seconds, then falls over lid_drop_seconds to the open
# transform (the lid spot marker, position and, if `rotate_fall`, rotation). Closing plays the same path backwards, so a lid that is
# interrupted mid-way carries on from where it is. The path is one progress value `s` (0 closed, 1 open); `apply(s)` is a pure pose
# for it, so tests can sample the path without tweens. The fall moves sideways early and drops late, so a lid clears the body it left.
# Logic never waits on the tween: callers set their own state at the call; this only draws it.
class_name LidMotion
extends RefCounted

const SIDE_PART: float = 0.6   # share of the fall spent moving sideways; the drop starts near its end
const LIFT_RISE_PART: float = 0.8   # share of the lift time spent rising; the rest is a dwell at the top

var config: GameConfig
## Progress along the path: 0 closed, 1 open.
var progress: float = 0.0

var _lid: Node3D
var _spot: Node3D
var _rotate_fall: bool
var _follow_parent_scale: bool
var _tip_late: bool
var _closed_pos: Vector3
var _closed_quat: Quaternion
var _tween: Tween
var _playing_open: bool = false


## `follow_parent_scale` true: the lift height is in parent-space units, so a scaled parent (the hive, hive_scale) lifts the lid further.
## `tip_late` true (the centrifuge lid): the tip waits for the drop, so a tilted lid never swings over the bucket while it moves sideways.
## `rotate_fall` false keeps the lid's own rotation (the centrifuge lid spins while it is on and lands flat).
func _init(lid: Node3D, spot: Node3D, cfg: GameConfig, rotate_fall: bool, follow_parent_scale: bool = false, tip_late: bool = false) -> void:
	_lid = lid
	_spot = spot
	config = cfg
	_rotate_fall = rotate_fall
	_follow_parent_scale = follow_parent_scale
	_tip_late = tip_late
	_closed_pos = lid.position
	_closed_quat = lid.quaternion


## The lid's parent was lifted by `dy` (parent units): the closed pose moves with it (the spot marker moves on its own).
func shift_closed(dy: float) -> void:
	_closed_pos.y += dy


func _parent_scale_y() -> float:
	var parent: Node3D = _lid.get_parent() as Node3D
	if parent != null and parent.is_inside_tree():
		return maxf(parent.global_basis.get_scale().y, 0.001)
	return 1.0


## Seconds of the whole path, lift then fall (config read when used).
static func total_seconds(cfg: GameConfig) -> float:
	return maxf(cfg.lid_lift_seconds, 0.0) + maxf(cfg.lid_drop_seconds, 0.0)


## The lid's pose at progress s (0 to 1), written onto the lid.
func apply(s: float) -> void:
	progress = clampf(s, 0.0, 1.0)
	var lift_s: float = maxf(config.lid_lift_seconds, 0.0)
	var drop_s: float = maxf(config.lid_drop_seconds, 0.0)
	var total: float = lift_s + drop_s
	var split: float = lift_s / total if total > 0.0 else 0.0
	var lifted: Vector3 = _closed_pos + Vector3.UP * (config.lid_lift_height / (1.0 if _follow_parent_scale else _parent_scale_y()))   # world units, or parent units when it follows the parent
	var open_pos: Vector3 = _spot.position if _spot != null else _closed_pos
	if progress <= split and split > 0.0:
		var k: float = progress / split
		var rise: float = minf(k / LIFT_RISE_PART, 1.0)   # the rise ends early and the lid dwells at the full height before any sideways move
		_lid.position = _closed_pos.lerp(lifted, rise * rise * (3.0 - 2.0 * rise))   # smoothstep: a gentle start and a gentle top
		_lid.quaternion = _closed_quat   # the lift never turns the lid: closing arrives flat (a tilt left from the open pose clipped the walls)
		return
	var f: float = (progress - split) / (1.0 - split) if split < 1.0 else 1.0
	var sf: float = minf(f / SIDE_PART, 1.0)
	var across: float = 1.0 - (1.0 - sf) * (1.0 - sf)   # sideways first, finished before the lid comes down
	var df: float = maxf((f - SIDE_PART * 0.85) / (1.0 - SIDE_PART * 0.85), 0.0)
	var down: float = df * df                            # then down
	_lid.position = Vector3(lerpf(lifted.x, open_pos.x, across), lerpf(lifted.y, open_pos.y, down), lerpf(lifted.z, open_pos.z, across))
	if _spot != null:   # every lid lands at the spot's rotation (the centrifuge lid's spin ends flat); the lift never turns it
		_lid.quaternion = _closed_quat.slerp(_spot.quaternion, clampf((f - SIDE_PART) / 0.2, 0.0, 1.0) if _tip_late else minf(f / (SIDE_PART * 0.85), 1.0))   # turned before the drop starts, so closing arrives flat


## Closes after a running open tween has finished (never kills it), then waits `delay` and plays the close. Without a running open
## tween it is play(false, delay). A separate timer raced the open tween's last frame and cut the lift short (T2.6).
func close_after_open(delay: float) -> void:
	if _tween != null and _tween.is_valid() and _playing_open and _lid.is_inside_tree():
		var running: Tween = _tween   # a started Tween cannot be appended to: wait for it, then play the close
		running.finished.connect(_close_when_open_done.bind(running, delay), CONNECT_ONE_SHOT)
		return
	play(false, delay)


## Deferred close: does nothing if a newer play() replaced the tween or the lid left the tree.
func _close_when_open_done(finished_tween: Tween, delay: float) -> void:
	if _tween != finished_tween or not _lid.is_inside_tree():
		return
	play(false, delay)


## Plays the path to open or closed, starting after `delay` seconds. Without a tree the lid jumps there.
func play(open: bool, delay: float = 0.0) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_playing_open = open
	var target: float = 1.0 if open else 0.0
	if not _lid.is_inside_tree():
		apply(target)
		return
	var seconds: float = total_seconds(config) * absf(target - progress)
	_tween = _lid.create_tween()
	if delay > 0.0:
		_tween.tween_interval(delay)
	if seconds <= 0.0:
		_tween.tween_callback(apply.bind(target))
		return
	_tween.tween_method(apply, progress, target, seconds)
