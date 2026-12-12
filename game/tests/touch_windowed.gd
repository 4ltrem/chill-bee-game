# Quinn: windowed touch test for the crank (spec L61-L62), added in the r3 run, updated for 0.1 Harvest (the centrifuge is the one of main.tscn;
# the bucket is loaded with add_cells() and closed with close_lid(), fill() is gone).
#   Godot --path game --script res://tests/touch_windowed.gd
# Sends ScreenTouch events through Input.parse_input_event + flush, so the engine's touch->mouse emulation runs too
# (the headless run_tests.gd cannot: headless, Input.parse_input_event dispatches nothing). One press arrives as a
# touch AND its emulated mouse twin; it must count ONE turn, and a hold must count 1 + T x max_tap_rate turns.
# Expected numbers come from the live config. Exit 0 only if no check failed AND "COMPLETED" printed.
extends SceneTree

var fails: int = 0
var checks: int = 0


var _g: float = 0.0        # game seconds since start (real frame time x Engine.time_scale)
var _last_us: int = 0


func _initialize() -> void:
	var sc: String = OS.get_environment("CB_TIME_SCALE")
	if sc != "":
		Engine.time_scale = maxf(float(sc), 0.01)
	_last_us = Time.get_ticks_usec()
	process_frame.connect(_tick)
	_run()


func _tick() -> void:
	var now: int = Time.get_ticks_usec()
	_g += float(now - _last_us) / 1.0e6 * Engine.time_scale
	_last_us = now


func ck(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL  ", msg)
	else:
		print("PASS  ", msg)


func _to_window() -> Vector2:
	return Vector2(root.size) / root.get_visible_rect().size


func _touch(pressed: bool, vp_pos: Vector2) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = pressed
	t.position = vp_pos * _to_window()
	Input.parse_input_event(t)
	Input.flush_buffered_events()


var _main: Node


func _mk() -> Node:
	preload("res://tests/flow.gd").no_welcome(self)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)   # _process runs, as in the game
	var c: Node = _main.find_child("Centrifuge", true, false)
	var cfg: Object = root.get_node("Economy").get("config")
	var cpf: int = int(cfg.get("grid_cols")) * int(cfg.get("grid_rows"))
	var n: int = cpf * int(cfg.get("centrifuge_capacity_frames"))   # a full bucket: enough turns for the 2 s hold
	c.call("add_cells", n, float(n * int(cfg.get("frame_jars"))) / float(cpf))
	c.call("close_lid")
	await preload("res://tests/flow.gd").wait_lid_on(self, c)   # spec 0.3.2 item 11: cranking starts only once the lid is fully on
	c.call("begin_crank")
	return c


func _run() -> void:
	await process_frame
	var stale: bool = load("res://tests/farm_input.gd").call("reset_dev_config")
	print("Dev config reset: a stale user://dev_config.tres was ", "FOUND and removed" if stale else "not present")
	var cfg: Object = load("res://scripts/game_config.gd").call("live")
	var rate: float = float(cfg.get("max_tap_rate"))
	var spot := Vector2(360.0, 640.0)
	# --- N touch taps spaced past the cap count exactly N turns
	var c: Node = await _mk()
	var n: int = 6
	var gap_s: float = 1.0 / rate + 0.08   # game seconds
	for i in n:
		_touch(true, spot)
		await process_frame
		_touch(false, spot)
		await create_timer(gap_s).timeout
	ck(int(c.get("turns_counted")) == n, "%d touch taps spaced past the cap count exactly %d turns (got %d) diag: rate=%s gap_s=%s game_s=%s" % [n, n, int(c.get("turns_counted")), str(rate), str(gap_s), str(_g)])
	_main.queue_free()
	await process_frame
	# --- a touch hold of T s counts 1 + T x max_tap_rate turns (+-1 frame), never more
	c = await _mk()
	var hold_s: float = 2.0
	var t0: float = _g
	_touch(true, spot)
	while _g - t0 < hold_s:
		await process_frame
	var held: float = _g - t0   # game seconds
	_touch(false, spot)
	await process_frame
	var got: int = int(c.get("turns_counted"))
	var expect: float = 1.0 + held * rate
	ck(absf(float(got) - expect) <= 1.5, "touch hold of %.2f s counts about 1 + T x rate = %.1f turns (got %d)" % [held, expect, got])
	var after_release: int = got
	await create_timer(0.6).timeout
	ck(int(c.get("turns_counted")) == after_release, "releasing the touch stops the counting (%d -> %d)" % [after_release, int(c.get("turns_counted"))])
	ck(not bool(c.get("holding")), "not holding after release")
	_main.queue_free()
	await process_frame
	print("---- %d checks, %d failed" % [checks, fails])
	if fails == 0:
		print("COMPLETED")
	quit(1 if fails > 0 else 0)
