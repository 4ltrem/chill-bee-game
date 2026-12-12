extends "res://tests/test_helpers_20.gd"

# Quinn: 0.3.6 item 2 (the Heated Fork icon's ellipse sits on the tines), written from game/specs/0.3.6-after-final-polish.md before the code.
# An icon is a look: nothing in it keeps running, so no leave/come-back sequence; the shot is staged twice per level (each run from a fresh scene).
# Open questions (spec silent, no test): see the report.


## With no Honeycomb and the icon recipe's camera, the ReachRing's projected centre is within 2 px of the tines' footprint's projected centre
## at Heated Fork levels 1, the middle level and the max level (config heated_fork_max_level). Twice.
# goal T2.1
func t_fork_icon_ring_centre_on_tines_footprint_at_levels_1_mid_max_twice() -> void:
	var max_l: int = int(cv("heated_fork_max_level"))
	for run in [1, 2]:
		for level in [1, (1 + max_l) / 2, max_l]:
			var lab: String = "run %d Heated %d" % [run, level]
			var s: Dictionary = await _ic_stage(level, lab)
			if s.is_empty():
				_fin()
				return
			ck(s["ring"] != null, "%s step stage: the ReachRing exists with show_reach and no Honeycomb" % lab)
			ck(not (s["tines"] as Array).is_empty(), "%s step stage: the Head has Tine meshes" % lab)
			ck(get_root().find_child("Honeycomb", true, false) == null, "%s step stage: no Honeycomb in the tree" % lab)
			if s["ring"] != null and not (s["tines"] as Array).is_empty():
				ck((s["ring"] as MeshInstance3D).is_visible_in_tree(), "%s step stage: the ring is visible" % lab)
				var off: float = _ic_offset_px(s)
				ck(off <= IC_TOL_PX, "%s step measure: the ring's centre is %.2f px from the tines' footprint centre (max %.1f px at %d px) %s" % [lab, off, IC_TOL_PX, int(s["px"]), _ic_diag(s)])
			_ic_drop(s)
	_fin()
