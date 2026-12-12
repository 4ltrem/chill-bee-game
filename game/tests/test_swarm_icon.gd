extends "res://tests/test_audio_exit.gd"

# Quinn: 0.3.6 item 8 (per-level Swarm icons), written from game/specs/0.3.6-after-final-polish.md before the code.
# The level count comes from Economy.max_level("swarm") (the spec says 1-10); the icon is the one of the level Buy gives.


## PreviewTile.icon_path("swarm", owned, max) is assets/icons/upgrades/swarm_<owned + 1>.png for every owned level (the max icon at max), and each file exists.
# goal T8.1
func t_swarm_icon_path_is_swarm_n_of_the_level_buy_gives_and_file_exists_twice() -> void:
	var max_l: int = int(_eco().call("max_level", "swarm"))
	eq(max_l, 10, "the spec's Swarm levels 1-10 (Economy.max_level(swarm))")
	var dir: String = str(PreviewTile.DIR)
	for run in 2:
		for owned in range(0, max_l + 1):
			var gives: int = mini(owned + 1, max_l)
			var want: String = dir + "swarm_" + str(gives) + ".png"
			var got: String = PreviewTile.icon_path("swarm", owned, max_l)
			eq(got, want, "run %d: owned %d, Buy gives level %d: icon_path is swarm_%d.png" % [run + 1, owned, gives, gives])
			ck(ResourceLoader.exists(got), "run %d: %s exists" % [run + 1, got])
	_fin()
