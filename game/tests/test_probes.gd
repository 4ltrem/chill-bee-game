extends "res://tests/test_carried_b.gd"

# Quinn: plan-fast-tests R2. Two probes, NOT in run_tests.gd's registered list: run only by name, e.g. CB_ONLY=t_probe_fixed_fps
# (run_tests.gd lets a `t_probe_` name that exists as a function through; every other unregistered name is UNKNOWN).


## Prints the user data folder (S1 proves each shard gets its own, through APPDATA).
func t_probe_user_dir() -> void:
	print("PROBE user_dir ", OS.get_user_data_dir())
	_checks += 1
	_fin()


## 600 process frames: prints the frame count, the summed delta (game seconds) and the wall ms. Under `--fixed-fps 60` the delta
## must sum to 10.0 s and the wall time sit well under 10 s, or Q2 takes its fallback.
func t_probe_fixed_fps() -> void:
	var summer := GDScript.new()   # a SceneTree has no _process(delta): a node sums the delta each frame
	summer.source_code = "extends Node\nvar frames: int = 0\nvar game_s: float = 0.0\nfunc _process(delta: float) -> void:\n\tframes += 1\n\tgame_s += delta\n"
	summer.reload()
	var node: Node = Node.new()
	node.set_script(summer)
	root.add_child(node)
	var t0: int = Time.get_ticks_msec()
	while node.frames < 600:
		await process_frame
	var wall: int = Time.get_ticks_msec() - t0
	print("PROBE fixed_fps frames=", node.frames, " game_s=", node.game_s, " wall_ms=", wall)
	node.queue_free()
	_checks += 1
	_fin()
