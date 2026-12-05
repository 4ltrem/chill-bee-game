extends "res://tests/test_uncap.gd"

# Quinn: 0.3.5 item 4 (honey streams on the centrifuge glass), written from game/specs/0.3.5-juice-pass.md contract line T4.1.
# Spec: while `spin_speed` > 0.01 droplets are thrown for `spin_stream_lifetime` at `spin_stream_rate_max` x spin_speed / top speed per second;
# the stream stops when the barrel stops or the centrifuge is not in view. The test reads spin_speed and Juice.live_particles(), never pixels.
# Every number comes from the config. The barrel is cranked with the hold the crank tests use (_to_cranking, tap, set_holding).

const SS_SPIN_ON: float = 0.01   # the spec's threshold, a literal of the spec text


## Live particles of the juice player now (0 when there is no player).
func _ss_live() -> int:
	return int(Juice.instance.call("live_particles")) if Juice.instance != null else -1


## The sampled peak of live particles over `secs` game seconds, one sample per frame.
func _ss_peak(secs: float) -> int:
	var peak: int = 0
	var t0: int = _gus()
	while float(_gus() - t0) / 1.0e6 < secs:
		peak = maxi(peak, _ss_live())
		await process_frame
	return peak


## True when the world point projects inside the viewport and in front of the camera.
func _ss_in_view(p: Vector3) -> bool:
	var cam: Camera3D = _cam()
	return not cam.is_position_behind(p) and Rect2(Vector2.ZERO, Vector2(root.get_visible_rect().size)).has_point(cam.unproject_position(p))


# goal T4.1
## Sequence: the barrel spins under the hold: droplets live (never more than rate x lifetime allows); the hold ends and the barrel coasts to a stop:
## while it spins the camera leaves the centrifuge: no droplets while the barrel keeps spinning; the camera comes back: the stream resumes; the hold ends,
## the barrel coasts to a stop and the stream is gone a lifetime after spin_speed <= 0.01. Two fresh runs, the second matches the first.
func t_spin_stream_runs_while_spinning_stops_with_barrel_and_when_camera_leaves_twice() -> void:
	_portrait()
	var life: float = float(cv("spin_stream_lifetime"))
	var bound: int = int(ceil(float(cv("spin_stream_rate_max")) * life)) + 2
	var peaks: Array[int] = []
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco().call("reset")
		var m: Node = await _jc_main(true)
		if m == null:
			_fin()
			return
		var p: Dictionary = _parts(m)
		if p.is_empty() or Juice.instance == null:
			ck(false, "%s step open: the scene has its parts and a Juice node" % L)
			_pt_drop(m)
			_fin()
			return
		var c: Node = p["Centrifuge"]
		var barrel: Vector3 = (c as Node3D).global_position
		var cam: Camera3D = _cam()
		ck(_ss_in_view(barrel), "%s step open: the centrifuge is in view of the camera (screen %s)" % [L, str(cam.unproject_position(barrel))])
		eq(_ss_live(), 0, "%s step open: nothing is alive before the barrel spins" % L)
		# (1) start: the barrel spins, droplets appear within the lifetime, never above rate x lifetime (+2)
		_to_cranking(c)
		c.call("tap")
		c.call("set_holding", true)
		var spun: bool = await _until(func() -> bool: return float(c.get("spin_speed")) > SS_SPIN_ON, 3.0)
		ck(spun, "%s step start: spin_speed rises above %.2f under the hold" % [L, SS_SPIN_ON])
		var shown: bool = await _until(func() -> bool: return _ss_live() > 0, life + 1.0)
		ck(shown, "%s step start: droplets are alive while the barrel spins (spin_speed %.3f)" % [L, float(c.get("spin_speed"))])
		await _until(func() -> bool: return float(c.get("spin_speed")) >= float(cv("spin_max")) * 0.9 or int(c.get("state")) != _st(c, "CRANKING"), 8.0)
		var peak: int = await _ss_peak(life * 2.0)
		peaks.append(peak)
		ck(peak > 0 and peak <= bound, "%s step rate: live droplets peak %d, within 1..%d (spin_stream_rate_max x lifetime, +2)" % [L, peak, bound])
		# (2a) the camera leaves while the barrel spins: the stream stops, the barrel keeps spinning
		var home: Vector3 = cam.global_position
		cam.global_position = home + Vector3(0.0, 0.0, 1000.0)
		ck(not _ss_in_view(barrel), "%s step camera away: the centrifuge is out of view" % L)
		await _wait(life + 0.3)
		ck(float(c.get("spin_speed")) > SS_SPIN_ON, "%s step camera away: the barrel still spins (%.3f), only the stream stopped" % [L, float(c.get("spin_speed"))])
		eq(_ss_live(), 0, "%s step camera away: no droplets while the centrifuge is not in view" % L)
		# (3) come back: the stream resumes, and no more than the rate allows
		cam.global_position = home
		var back: bool = await _until(func() -> bool: return _ss_live() > 0 and float(c.get("spin_speed")) > SS_SPIN_ON, life + 1.0)
		ck(back, "%s step camera back: the stream resumes while the barrel spins" % L)
		var again: int = await _ss_peak(life * 2.0)
		ck(again <= bound, "%s step camera back: live droplets peak %d, still within %d (nothing runs twice)" % [L, again, bound])
		# (2b) leave by releasing the hold: the barrel coasts down, then the stream is gone
		c.call("set_holding", false)
		var stopped: bool = await _until(func() -> bool: return float(c.get("spin_speed")) <= SS_SPIN_ON, 30.0)
		ck(stopped, "%s step release: the barrel coasts to spin_speed <= %.2f (now %.4f)" % [L, SS_SPIN_ON, float(c.get("spin_speed"))])
		await _wait(life + 0.3)
		eq(_ss_live(), 0, "%s step release: no droplets a lifetime after the barrel stopped" % L)
		_pt_drop(m)
		await _frames(2)
	if peaks.size() == 2:
		ck(absi(peaks[0] - peaks[1]) <= 2, "step twice: the second run's peak %d matches the first's %d (+-2)" % [peaks[1], peaks[0]])
	_eco().call("reset")
	_fin()
