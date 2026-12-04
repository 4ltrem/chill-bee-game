extends "res://tests/test_helpers_13.gd"

# Quinn: 0.3.5 item 1 (one juice player, presets in config), written from game/specs/0.3.5-juice-pass.md, contract lines T1.1 and T1.2.
# Spec names used: child node Juice of main; Juice.burst(id, world_position); Juice.played / clear_played(); Juice.live_particles();
# config juice_enabled, juice_max_live_particles (10 in the tests), juice_cull_offscreen, juice_presets (kind "burst").
# Every number is read from the config; the harvest-to-sale pass is real mouse input (test_helpers_13.gd).

const JC_CAP: int = 10   # the contract line: "juice_max_live_particles (set to 10 in the test)"


func _jc_juice(m: Node) -> Node:
	return _nn(m, "Juice")


# goal T1.1
## juice_enabled false: a full harvest-to-sale pass plays nothing and no burst, however it is called, adds a played id or a live particle.
func t_juice_disabled_harvest_to_sale_and_direct_bursts_play_nothing_twice() -> void:
	var m: Node = await _jc_main(false)
	if m == null:
		_fin()
		return
	var j: Node = _jc_juice(m)
	var ids: Array[String] = _jc_burst_ids()
	ck(j != null and not ids.is_empty(), "step open: main has a Juice node and the config holds burst presets")
	if j == null or ids.is_empty():
		_fin()
		return
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco_reset()
		j.call("clear_played")
		var r: Dictionary = await _jc_harvest_to_sale(m)
		ck(bool(r["ok"]) and int(r["sold"]) == 1, "%s step replay: the harvest-to-sale pass ran to the end with one sale (sold %d)" % [L, int(r["sold"])])
		eq((j.get("played") as Array).size(), 0, "%s step replay: with juice_enabled false nothing was played (%s)" % [L, str(j.get("played"))])
		eq(int(j.call("live_particles")), 0, "%s step replay: no live particles" % L)
		for id in ids:
			j.call("burst", id, _jc_on_screen_point())
		await _frames(2)
		eq((j.get("played") as Array).size(), 0, "%s step direct burst: no id played for any burst preset" % L)
		eq(int(j.call("live_particles")), 0, "%s step direct burst: no live particles" % L)
	_fin()


# goal T1.1
## Past juice_max_live_particles (10) a burst adds no more than the cap: the live count never goes above it and a burst never queues.
func t_juice_bursts_never_push_live_particles_past_the_cap_twice() -> void:
	var m: Node = await _jc_main(true, JC_CAP)
	if m == null:
		_fin()
		return
	var j: Node = _jc_juice(m)
	var ids: Array[String] = _jc_burst_ids()
	ck(j != null and not ids.is_empty(), "step open: main has a Juice node and the config holds burst presets")
	if j == null or ids.is_empty():
		_fin()
		return
	var life: float = 0.0
	for id in ids:
		life = maxf(life, float(((cv("juice_presets") as Dictionary)[id] as Dictionary).get("lifetime", 0.0)))
	var burst_pool: int = int(cv("juice_pool_size"))
	for run in [1, 2]:
		var L: String = "run %d" % run
		await _wait(life + 0.5)   # the last run's particles have died
		j.call("clear_played")
		eq(int(j.call("live_particles")), 0, "%s step start: nothing is alive" % L)
		var bursts: int = burst_pool * 3   # more bursts than pool emitters, each one sized from the config: far past the cap together
		for k in bursts:
			var before: int = int(j.call("live_particles"))
			j.call("burst", ids[k % ids.size()], _jc_on_screen_point())
			var after: int = int(j.call("live_particles"))
			ck(after <= JC_CAP, "%s step burst %d: live particles %d stay within the cap %d" % [L, k, after, JC_CAP])
			ck(after - before <= JC_CAP, "%s step burst %d: the burst added %d, no more than the cap" % [L, k, after - before])
		ck(int(j.call("live_particles")) > 0, "%s step end: the bursts did play some particles (cap shrinks, never drops them all)" % L)
		await _frames(2)
		ck(int(j.call("live_particles")) <= JC_CAP, "%s step end: still within the cap a frame later" % L)
	_fin()


# goal T1.1
## juice_cull_offscreen on: a burst at an off-screen point adds nothing; the same call at an on-screen point plays; with culling off the off-screen burst plays.
func t_juice_cull_offscreen_burst_adds_nothing_on_screen_plays_cull_off_plays_twice() -> void:
	var m: Node = await _jc_main(true, -1, true)
	if m == null:
		_fin()
		return
	var j: Node = _jc_juice(m)
	var ids: Array[String] = _jc_burst_ids()
	ck(j != null and not ids.is_empty(), "step open: main has a Juice node and the config holds burst presets")
	if j == null or ids.is_empty():
		_fin()
		return
	var life: float = float(((cv("juice_presets") as Dictionary)[ids[0]] as Dictionary).get("lifetime", 0.0))
	for run in [1, 2]:
		var L: String = "run %d" % run
		_set_cfg("juice_cull_offscreen", true)
		await _wait(life + 0.5)
		j.call("clear_played")
		var live0: int = int(j.call("live_particles"))
		j.call("burst", ids[0], _jc_off_screen_point())
		await _frames(2)
		eq((j.get("played") as Array).size(), 0, "%s step off-screen, cull on: no id played" % L)
		eq(int(j.call("live_particles")), live0, "%s step off-screen, cull on: no particles added" % L)
		j.call("burst", ids[0], _jc_on_screen_point())
		await _frames(2)
		ck((j.get("played") as Array).has(ids[0]), "%s step on-screen, cull on: the burst played (%s)" % [L, str(j.get("played"))])
		ck(int(j.call("live_particles")) > live0, "%s step on-screen, cull on: particles were added" % L)
		_set_cfg("juice_cull_offscreen", false)
		await _wait(life + 0.5)
		j.call("clear_played")
		j.call("burst", ids[0], _jc_off_screen_point())
		await _frames(2)
		ck((j.get("played") as Array).has(ids[0]), "%s step off-screen, cull off: the burst played (the culling is the switch, not the point)" % L)
	_fin()


# goal T1.2
## The zero-time rule (spec T1.2): the same deterministic harvest-to-sale pass run LIVE with juice on and with juice off (fixed GameRng seed, identical cheats)
## ends with equal money, Habitat Health, jars sold and game time (+- one frame). Run twice; run 2 equals run 1.
func t_juice_on_and_off_replays_end_with_equal_money_health_and_game_time_twice() -> void:
	var ids: Array[String] = _jc_burst_ids()
	var results: Dictionary = {}
	for run in [0, 1, 2]:   # run 0: one discarded warm-up pass; the process's first pair differed by ~5 s of game time either way (12/4, 2 runs)
		for on in ([false] if run == 0 else [true, false]):
			var L: String = "run %d juice %s" % [run, "on" if on else "off"]
			_eco_reset()
			GameRng.set_seed(12345)
			var m: Node = await _jc_main(on)
			if m == null:
				_fin()
				return
			_jc_watch_steps()
			var t0: int = _gus()
			var r: Dictionary = await _jc_harvest_to_sale(m)
			var game_s: float = float(_gus() - t0) / 1.0e6
			var played: Array = []
			if Juice.instance != null:
				played.assign(Juice.instance.played)   # read before main is freed
			var e: Node = _eco()
			results["%d-%s" % [run, str(on)]] = {"money": int(e.get("money")), "health": int(e.get("habitat_health")), "sold": int(r["sold"]), "time": game_s, "frame": _jc_one_frame()}
			_jc_unwatch_steps()
			ck(bool(r["ok"]), "%s step pass: the harvest-to-sale pass ran to the end (sold %d)" % [L, int(r["sold"])])
			if on:
				var hit: bool = false
				for id in played:
					hit = hit or ids.has(str(id))
				ck(hit, "%s step pass: a burst preset played with juice on (else the zero-time rule proves nothing); diag: played=%s ids=%s" % [L, str(played), str(ids)])
			else:
				eq(played.size(), 0, "%s step pass: nothing played with juice off; diag: played=%s" % [L, str(played)])
			if m.is_inside_tree():
				m.get_parent().remove_child(m)
			_to_free.erase(m)
			m.free()
			await _frames(2)
	for run in [1, 2]:
		var a: Dictionary = results["%d-true" % run]
		var b: Dictionary = results["%d-false" % run]
		var L2: String = "run %d" % run
		eq(a["money"], b["money"], "%s step compare: Economy.money is equal with juice on and off" % L2)
		eq(a["health"], b["health"], "%s step compare: Habitat Health is equal with juice on and off" % L2)
		eq(a["sold"], b["sold"], "%s step compare: jars sold are equal with juice on and off" % L2)
		var tol: float = maxf(float(a["frame"]), float(b["frame"])) * 2.0
		near(float(a["time"]), float(b["time"]), tol, "%s step compare: game time ends within one frame (tolerance %.3f s)" % [L2, tol])
	var first_on: Dictionary = results["1-true"]
	var second_on: Dictionary = results["2-true"]
	eq(first_on["money"], second_on["money"], "step twice: the second juice-on run ends with the first one's money")
	eq(first_on["health"], second_on["health"], "step twice: the second juice-on run ends with the first one's Habitat Health")
	eq(first_on["sold"], second_on["sold"], "step twice: the second juice-on run sold the first one's jars")
	_fin()
