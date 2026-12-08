extends "res://tests/test_swarm_icons.gd"

# Quinn: 0.3.6 item 9 (per-level Flight Endurance icons), written from game/specs/0.3.6-after-final-polish.md before the code.
# An icon choice is a pure function of (id, owned level, max level): nothing runs on its own, so no leave/come-back sequence; it is checked twice.


## PreviewTile.icon_path("flight", owned, max) is flight_<owned + 1>.png for owned 0 .. max - 1 (levels 1-10 from the config), flight_<max>.png at the max,
## and every one of those files exists. Twice.
# goal T9.1
func t_flight_icon_path_is_flight_n_for_each_level_buy_gives_and_file_exists_twice() -> void:
	var maxl: int = int(cv("flight_max_level"))
	var dir: String = PreviewTile.DIR
	var first: Array = []
	for run in [1, 2]:
		var got: Array = []
		for n in range(1, maxl + 1):
			var path: String = PreviewTile.icon_path("flight", n - 1, maxl)
			got.append(path)
			eq(path, dir + "flight_%d.png" % n, "run %d level %d step path: owned %d gives flight_%d.png" % [run, n, n - 1, n])
			ck(ResourceLoader.exists(path), "run %d level %d step file: %s exists" % [run, n, path])
		var at_max: String = PreviewTile.icon_path("flight", maxl, maxl)
		eq(at_max, dir + "flight_%d.png" % maxl, "run %d step max: owned at the max still gives flight_%d.png" % [run, maxl])
		if run == 1:
			first = got
		else:
			eq(got, first, "twice: the second pass gives the same paths as the first")
	_fin()
