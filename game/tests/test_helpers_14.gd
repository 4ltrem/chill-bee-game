extends "res://tests/test_pour.gd"

# Quinn: 0.3.5 item 3 (uncapping pop and particles), shared steps of test_uncap.gd, written from game/specs/0.3.5-juice-pass.md.
# Every number is read from the config. U3_* are the contract line's own numbers (3 cells) and test pacing (a slowed game clock so a
# per-frame sample lands within one frame of a 0.18 s pop), never game values.

const U3_CELLS: int = 3            # contract line T3.1: "a real drag uncapping 3 cells"
const U3_ID: String = "uncap"      # contract line T3.1: "adds 3 `uncap` bursts"
const U3_SLOW_POP: float = 0.05    # Engine.time_scale while one pop is sampled: one frame moves the 0.18 s pop by well under 0.02
const U3_SLOW_SWEEP: float = 0.1   # Engine.time_scale while a whole frame is swept: every cell scrapes inside one particle lifetime


## A main scene (juice on, the global particle cap raised past anything a sweep spawns so only the per-sweep cap can bind), the full hive
## frozen and the first zoom open. {"ok","m","p","tr","hc","cam","hive","juice"}.
func _u3_open() -> Dictionary:
	var out: Dictionary = {"ok": false}
	var big: int = _cpf() * (int(cv("uncap_flake_count")) + int(cv("uncap_droplet_count")) + 1) * 4
	var m: Node = await _jc_main(true, big)
	if m == null:
		return out
	var p: Dictionary = _parts(m)
	if p.is_empty():
		return out
	var tr: Dictionary = _track(p["Hive"])
	_full_hive_frozen(p["Hive"])   # CHEAT (Dev, marked): a full hive so Harvest is available at once
	await _until(func() -> bool: return bool(m.call("fork_available")), 20.0)
	await _frames(10)
	if not await _open_zoom(m, p, tr):
		return out
	out = {"ok": true, "m": m, "p": p, "tr": tr, "hc": m.find_child("Honeycomb", true, false), "cam": root.get_viewport().get_camera_3d(),
			"hive": p["Hive"], "juice": _nn(m, "Juice")}
	return out


## Every MeshInstance3D under the Honeycomb with its rest scale: {node: Vector3}.
func _u3_meshes(hc: Node) -> Dictionary:
	var base: Dictionary = {}
	for n in hc.find_children("*", "MeshInstance3D", true, false):
		base[n] = (n as Node3D).scale
	return base


## One real drag over `rows_in` (screen points per row, as fi.rows gives them): one press, the held fork's arrival, one motion event per frame,
## one release. The clock runs at `slow` (a fraction of the run's speed) from the arrival until the pop has finished; the previous scale is
## restored on return. Samples every frame, from the press on: the largest local x scale per mesh (`peak`), the last one (`last`) and the most
## live particles. Returns {"peak": {mesh: x}, "last": {mesh: x}, "peak_live": int}.
func _u3_drag(rows_in: Array, base: Dictionary, j: Node, slow: float) -> Dictionary:
	var rec: Dictionary = {"peak": {}, "last": {}, "peak_live": 0}
	var cb: Callable = func() -> void:
		for n in base:
			if is_instance_valid(n) and (n as Node3D).visible:   # a departed slot is hidden at scale 1 (honeycomb.gd _depart)
				var x: float = float((n as Node3D).scale.x)
				rec["peak"][n] = maxf(float((rec["peak"] as Dictionary).get(n, 0.0)), x)
				rec["last"][n] = x
		rec["peak_live"] = maxi(int(rec["peak_live"]), int(j.call("live_particles")))
	# `_pop` sets the peak scale inside the input event and its tween starts shrinking it before the next frame, so a
	# per-frame sample never sees the peak; `cell_scraped` is emitted right after `_pop` (honeycomb.gd), so sample there too.
	var comb: Node = (base.keys()[0] as Node) if base.size() > 0 else null
	while comb != null and not comb.has_signal("cell_scraped"):
		comb = comb.get_parent()
	var on_scrape: Callable = func(_c: int, _v: float, _p: Vector3) -> void:
		cb.call()
	if comb != null:
		comb.connect("cell_scraped", on_scrape)
	await fi.wait_fork_hidden()
	var pts: Array = fi.stroke_points(rows_in)
	process_frame.connect(cb)
	fi.mouse_button(pts[0], true)
	await process_frame
	await fi.wait_fork_arrived()
	_clk_tick()
	Engine.time_scale = slow
	for k in range(1, pts.size()):
		fi.mouse_move(pts[k])
		await process_frame
	fi.mouse_button(pts[pts.size() - 1], false)
	await process_frame
	await _wait(float(cv("cell_pop_seconds")) + 0.05)   # game seconds on the slowed clock
	_restore_scale()
	process_frame.disconnect(cb)
	if comb != null and is_instance_valid(comb):
		comb.disconnect("cell_scraped", on_scrape)
	return rec


## How many times `id` is in the Juice player's played list.
func _u3_played(j: Node, id: String) -> int:
	var n: int = 0
	for x in (j.get("played") as Array):
		if str(x) == id:
			n += 1
	return n
