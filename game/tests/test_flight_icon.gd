extends "res://tests/test_swarm_icon.gd"

# Quinn: 0.3.6 item 9 (per-level Flight Endurance icons), written from game/specs/0.3.6-after-final-polish.md before the code.
# The level count comes from Economy.max_level("flight") (the spec says 1-10); the icon is the one of the level Buy gives.


## PreviewTile.icon_path("flight", owned, max) is assets/icons/upgrades/flight_<owned + 1>.png for every owned level (the max icon at max), and each file exists.
# goal T9.1
func t_flight_icon_path_is_flight_n_of_the_level_buy_gives_and_file_exists_twice() -> void:
	var max_l: int = int(_eco().call("max_level", "flight"))
	eq(max_l, 10, "the spec's Flight Endurance levels 1-10 (Economy.max_level(flight))")
	var dir: String = str(PreviewTile.DIR)
	for run in 2:
		for owned in range(0, max_l + 1):
			var gives: int = mini(owned + 1, max_l)
			var want: String = dir + "flight_" + str(gives) + ".png"
			var got: String = PreviewTile.icon_path("flight", owned, max_l)
			eq(got, want, "run %d: owned %d, Buy gives level %d: icon_path is flight_%d.png" % [run + 1, owned, gives, gives])
			ck(ResourceLoader.exists(got), "run %d: %s exists" % [run + 1, got])
	_fin()
