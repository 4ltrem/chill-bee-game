extends "res://tests/test_helpers_21.gd"

# Quinn: 0.4 item 1 (the Long Fork), written from game/specs/0.4-full-automation.md before the code, contract line T1.1.
# Spec names used: Economy upgrade id `long_fork`, config long_fork_cost, long_fork_unlock_heated_level, grid_cols, gate line "Needs Heated Fork 3",
# the fork's `Head` and `LongHead` groups. Every stroke is real mouse input (farm_input.gd).


## The Long Fork's one-time row: its price is the config's, it is locked below Heated Fork's unlock level (with the gate line) and buyable at it.
# goal T1.1
func t_long_fork_cost_gate_and_buy_at_heated_fork_level_twice() -> void:
	var e: Node = _eco()
	var need: int = int(cv("long_fork_unlock_heated_level"))
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco_reset()
		eq(int(e.call("cost", "long_fork")), floori(float(cv("long_fork_cost"))), "%s step cost: Long Fork costs long_fork_cost" % L)
		e.set("money", int(e.call("cost", "long_fork")) * 2)
		for lv in need:
			e.call("set_level", "heated_fork", lv)
			ck(bool(e.call("is_locked", "long_fork")), "%s step lock: locked at Heated Fork %d" % [L, lv])
			eq(str(e.call("gate_text", "long_fork")), "Needs Heated Fork %d" % need, "%s step lock: gate line at Heated Fork %d" % [L, lv])
			ck(not bool(e.call("can_buy", "long_fork")), "%s step lock: not buyable at Heated Fork %d even with the money" % [L, lv])
			ck(not bool(e.call("buy", "long_fork")), "%s step lock: a buy at Heated Fork %d is refused" % [L, lv])
		e.call("set_level", "heated_fork", need)
		ck(not bool(e.call("is_locked", "long_fork")), "%s step unlock: unlocked at Heated Fork %d" % [L, need])
		var cost: int = int(e.call("cost", "long_fork"))
		e.set("money", cost - 1)
		ck(not bool(e.call("can_buy", "long_fork")), "%s step buy: one short of the price is not buyable" % L)
		e.set("money", cost + 5)
		ck(bool(e.call("buy", "long_fork")), "%s step buy: buyable at Heated Fork %d with the price" % [L, need])
		eq(int(e.call("level", "long_fork")), 1, "%s step buy: level 1 after the buy" % L)
		eq(int(e.get("money")), 5, "%s step buy: the price was taken" % L)
		ck(not bool(e.call("can_buy", "long_fork")), "%s step buy: a one-time row cannot be bought twice" % L)
	_eco_reset()
	_fin()


## One real stroke along a full frame from its first column to its last (Heated Fork 0): with the Long Fork no Capped cell is left on that
## frame, and the head the player sees is LongHead; without it Capped cells are left and Head shows. Fresh scenes, in turn: without, with, without, with.
# goal T1.1
func t_long_fork_stroke_first_to_last_column_leaves_no_capped_cell_only_when_owned_twice() -> void:
	for run in [1, 2]:
		for owned in [false, true]:
			var L: String = "run %d %s" % [run, "with the Long Fork" if owned else "without it"]
			var r: Dictionary = await _lf_stroke(owned)
			if not bool(r["ok"]):
				ck(false, "%s step open: the first zoom opened with a full frame risen" % L)
				continue
			eq(int(r["before"]), _cpf(), "%s step open: the risen frame is completely Capped" % L)
			ck(bool(r["spans"]), "%s step stroke: the stroke runs from the first column to the last" % L)
			if owned:
				eq(int(r["after"]), 0, "%s step stroke: one stroke leaves no Capped cell" % L)
			else:
				ck(int(r["after"]) > 0, "%s step stroke: the same stroke leaves Capped cells (left %d)" % [L, int(r["after"])])
			ck(bool(r["long_shown"]) == owned, "%s step head: LongHead shows in the tree only while owned" % L)
			ck(bool(r["head_shown"]) == (not owned), "%s step head: Head shows in the tree only while the Long Fork is not owned" % L)
	_eco_reset()
	_fin()


## The fork's own groups: LongHead visible and Head hidden when the Long Fork is owned at launch, the reverse when it is not.
# goal T1.1
func t_long_head_visible_and_head_hidden_only_while_owned_twice() -> void:
	for run in [1, 2]:
		for owned in [false, true]:
			var L: String = "run %d %s" % [run, "owned" if owned else "not owned"]
			_eco_reset()
			_eco().call("set_level", "long_fork", 1 if owned else 0)
			var m: Node = await _mk_main(true)
			if m == null:
				continue
			var fork: Node = m.find_child("UncapFork", true, false)
			var head: Node = fork.find_child("Head", true, false) if fork != null else null
			var long_head: Node = fork.find_child("LongHead", true, false) if fork != null else null
			ck(head != null and long_head != null, "%s step scene: the fork has a Head and a LongHead group" % L)
			if head != null and long_head != null:
				eq((long_head as Node3D).visible, owned, "%s step head: LongHead's own visibility" % L)
				eq((head as Node3D).visible, not owned, "%s step head: Head's own visibility" % L)
			m.get_parent().remove_child(m)
			m.free()
			_to_free.erase(m)
	_eco_reset()
	_fin()


## One farm: Heated Fork 0, the Long Fork owned or not, the first zoom open on a full frame, one press-and-stroke along the frame.
## {"ok","before","after","spans","long_shown","head_shown"}; the farm is left by Back.
func _lf_stroke(owned: bool) -> Dictionary:
	_eco_reset()
	_eco().call("set_level", "long_fork", 1 if owned else 0)
	var out: Dictionary = {"ok": false}
	var o: Dictionary = await _u3_open()
	if not bool(o["ok"]):
		return out
	var hive: Node = o["hive"]
	var f: int = int((o["tr"] as Dictionary)["risen"])
	var rows: Array = fi.rows(o["hc"], o["cam"])
	var longest: Array = []
	var min_x: float = INF
	var max_x: float = -INF
	for row in rows:
		if (row as Array).size() > longest.size():
			longest = row
		for p in row:
			min_x = minf(min_x, (p as Vector2).x)
			max_x = maxf(max_x, (p as Vector2).x)
	if longest.size() < 2:
		return out
	var pitch: float = (max_x - min_x) / float(maxi(int(cv("grid_cols")) - 1, 1))
	out["spans"] = absf((longest[0] as Vector2).x - min_x) <= pitch * 0.5 and absf((longest[longest.size() - 1] as Vector2).x - max_x) <= pitch * 0.5
	out["before"] = fi.capped(hive, f)
	var line: Array = []
	for i in int(cv("grid_cols")):
		line.append((longest[0] as Vector2).lerp(longest[longest.size() - 1], float(i) / float(maxi(int(cv("grid_cols")) - 1, 1))))
	await fi.wait_fork_hidden()
	var pts: Array = fi.stroke_points([line])
	fi.mouse_button(pts[0], true)
	await process_frame
	await fi.wait_fork_arrived()
	var fork: Node = (o["m"] as Node).find_child("UncapFork", true, false)
	var head: Node = fork.find_child("Head", true, false)
	var long_head: Node = fork.find_child("LongHead", true, false)
	out["head_shown"] = head != null and (head as Node3D).is_visible_in_tree()
	out["long_shown"] = long_head != null and (long_head as Node3D).is_visible_in_tree()
	for k in range(1, pts.size()):
		fi.mouse_move(pts[k])
		await process_frame
	fi.mouse_button(pts[pts.size() - 1], false)
	await process_frame
	out["after"] = fi.capped(hive, f)
	out["ok"] = true
	await fi.tap_at(((o["p"] as Dictionary)["BackButton"] as Control).get_global_rect().get_center())
	await _wait(float(cv("camera_pan_seconds")) + _zoom_settle())
	var m: Node = o["m"]
	m.get_parent().remove_child(m)
	m.free()
	_to_free.erase(m)
	return out
