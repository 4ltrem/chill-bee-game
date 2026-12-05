extends "res://tests/test_helpers_14.gd"

# Quinn: 0.3.5 item 3 (uncapping pop), written from game/specs/0.3.5-juice-pass.md, contract line T3.1.
# Spec names used: Juice.played / live_particles() / clear_played(), preset id `uncap` (contract line), config cell_pop_scale, frame_scale,
# cell_pop_seconds, uncap_burst_cap_per_sweep, uncap_flake_count, uncap_droplet_count. Every drag is real mouse input (farm_input.gd).


# goal T3.1
## A real drag over U3_CELLS cells of the risen frame uncaps exactly that many and plays that many `uncap` bursts; each scraped cell's x scale
## peaks at cell_pop_scale x frame_scale (+- 0.02) and is back at frame_scale (+- 0.02) after cell_pop_seconds. Two drags (two rows) on one zoom.
func t_uncap_three_cells_play_three_uncap_bursts_and_pop_peaks_at_cell_pop_scale_twice() -> void:
	var o: Dictionary = await _u3_open()
	ck(bool(o["ok"]), "step open: the first zoom opened with a frame risen")
	if not bool(o["ok"]):
		_fin()
		return
	var hive: Node = o["hive"]
	var j: Node = o["juice"]
	# fi.rows groups by height, so some groups are short half-rows; run 2 takes the long row farthest from run 1's, so the
	# fork's wide box (it uncaps cells under its ends too) never eats into it first
	var rows: Array = fi.rows(o["hc"], o["cam"]).filter(func(r: Array) -> bool: return r.size() >= U3_CELLS)
	if rows.size() >= 2:
		rows = [rows[0], rows[rows.size() - 1]]
	ck(j != null and rows.size() >= 2, "step open: a Juice node and at least two rows of %d+ cells (rows %d)" % [U3_CELLS, rows.size()])
	if j == null or rows.size() < 2:
		_fin()
		return
	var f: int = int((o["tr"] as Dictionary)["risen"])
	var base: Dictionary = _u3_meshes(o["hc"])
	var fs: float = float(cv("frame_scale"))
	var peak_want: float = float(cv("cell_pop_scale")) * fs
	for run in [1, 2]:
		var L: String = "run %d" % run
		var row: Array = rows[run - 1]
		ck(row.size() >= U3_CELLS, "%s step open: row %d has %d cells, at least the %d to drag over" % [L, run - 1, row.size(), U3_CELLS])
		if row.size() < U3_CELLS:
			continue
		var before: int = fi.capped(hive, f)
		j.call("clear_played")
		var rec: Dictionary = await _u3_drag([row.slice(0, U3_CELLS)], base, j, U3_SLOW_POP)
		var after: int = fi.capped(hive, f)
		# Spec: "Item 15's footprint and the uncap timing are unchanged": the fork's box is wider than one cell, so a drag over
		# U3_CELLS cell centres may also uncap cells under its ends. Wrong expectation was "exactly 3"; the rule is one burst per scraped cell.
		var scraped: int = before - after
		ck(scraped >= U3_CELLS, "%s step drag: the real drag uncapped at least %d cells (capped %d -> %d)" % [L, U3_CELLS, before, after])
		eq(_u3_played(j, U3_ID), scraped, "%s step drag: %d `%s` bursts played, one per scraped cell (played %s)" % [L, scraped, U3_ID, str(j.get("played"))])
		var popped: int = 0
		for n in (rec["peak"] as Dictionary):
			var rest: float = float((base[n] as Vector3).x)
			if rest > 0.0001 and float(rec["peak"][n]) / rest > 1.05:
				popped += 1
				near(float(rec["peak"][n]), peak_want, 0.02, "%s step pop: a scraped cell's x scale peaks at cell_pop_scale x frame_scale (%.3f)" % [L, peak_want])
				near(float(rec["last"][n]), fs, 0.02, "%s step pop: it is back at frame_scale (%.3f) after cell_pop_seconds" % [L, fs])
		eq(popped, scraped, "%s step pop: every scraped cell (%d) popped (%d)" % [L, scraped, popped])
	await fi.tap_at(((o["p"] as Dictionary)["BackButton"] as Control).get_global_rect().get_center())
	await _wait(float(cv("camera_pan_seconds")) + _zoom_settle())
	_fin()


# goal T3.1
## One sweep over every cell of a frame never has more live particles than uncap_burst_cap_per_sweep (the global cap is raised past it, and
## the sweep uncaps far more cells than the cap holds, so the per-sweep cap is what binds); the next sweep, on the next frame, spawns again.
func t_uncap_sweep_never_makes_more_live_particles_than_the_per_sweep_cap_twice() -> void:
	var o: Dictionary = await _u3_open()
	ck(bool(o["ok"]), "step open: the first zoom opened with a frame risen")
	if not bool(o["ok"]):
		_fin()
		return
	var hive: Node = o["hive"]
	var j: Node = o["juice"]
	var cap: int = int(cv("uncap_burst_cap_per_sweep"))
	var per_cell: int = int(cv("uncap_flake_count")) + int(cv("uncap_droplet_count"))
	ck(j != null and _cpf() * per_cell > cap, "step open: a full-frame sweep (%d cells x %d particles) would spawn more than the cap %d" % [_cpf(), per_cell, cap])
	if j == null:
		_fin()
		return
	var tr: Dictionary = o["tr"]
	for run in [1, 2]:
		var L: String = "run %d" % run
		var f: int = int(tr["risen"])
		ck(f >= 0, "%s step open: a frame is risen" % L)
		if f < 0:
			break
		await _wait(float(cv("uncap_particle_lifetime")) + 0.5)
		var before: int = fi.capped(hive, f)
		var rows: Array = fi.rows(o["hc"], o["cam"])
		j.call("clear_played")
		var rec: Dictionary = await _u3_drag(rows, _u3_meshes(o["hc"]), j, U3_SLOW_SWEEP)
		var after: int = fi.capped(hive, f)
		var holds: int = int(float(cap) / float(maxi(per_cell, 1)))
		ck(before - after > holds + 1, "%s step sweep: the sweep uncapped %d cells, more than the cap holds (%d) plus one" % [L, before - after, holds])
		# live particles die on the slowed clock before the sweep ends, so count bursts too: once the sweep's budget is spent
		# no `uncap` burst plays, so at most holds + 1 (the last one partial) play however many cells the sweep uncaps
		var bursts: int = _u3_played(j, U3_ID)
		ck(bursts <= holds + 1, "%s step sweep: %d `%s` bursts played over %d cells, at most %d (the per-sweep cap)" % [L, bursts, U3_ID, before - after, holds + 1])
		ck(int(rec["peak_live"]) <= cap, "%s step sweep: the most live particles seen, %d, never passes uncap_burst_cap_per_sweep %d" % [L, int(rec["peak_live"]), cap])
		ck(int(rec["peak_live"]) > 0, "%s step sweep: particles did spawn (peak %d), so the cap is measured, not an empty run" % [L, int(rec["peak_live"])])
		await _next_frame(tr, f)
	await fi.tap_at(((o["p"] as Dictionary)["BackButton"] as Control).get_global_rect().get_center())
	await _wait(float(cv("camera_pan_seconds")) + _zoom_settle())
	_fin()
