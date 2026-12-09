extends "res://tests/test_lidstill.gd"

# Quinn: 0.2 item 12 (Spigot Flow), written from game/specs/0.2-first-automation.md before the code.
# Every expected number comes from the config. Spigot Flow is a one-tap shop buy: its real-click test is item 1's (t_shop_buy_button_real_click_twice).


func _spigot_level(n: int) -> void:
	_eco().call("reset")
	_eco().call("set_level", "spigot_flow", n)


## Seconds at which each jar of a two-frame load is bottled, at Spigot Flow level n (real advance() steps, no jar_fly shortcuts).
func _spigot_times(n: int) -> Array:
	_spigot_level(n)
	var c: Object = await _mk_cen()
	var t: Object = await _mk_truck()
	if c == null or t == null:
		return []
	var cells: int = _cpf() * 2
	var jars: int = int(floorf(_jars_of(cells) + 0.000001))
	_to_cranking(c, cells)
	_crank_done(c)
	var times: Array = []
	var clock: Array = [0.0]
	c.connect("jar_bottled", func(_k: Variant) -> void:
		times.append(clock[0])
		t.call("receive_jar"))
	_begin_bottling(c)
	var dt: float = 0.02
	var spj: float = float(cv("bottling_seconds_per_jar"))
	for i in int((spj * float(jars) + 2.0) / dt):
		clock[0] += dt
		c.call("advance", dt)
	_free_scene_of(c as Node)   # plan-fast-tests Q1: each level's two scenes are freed before the next level builds its own
	_free_scene_of(t as Node)
	return times


## Spigot Flow cost at levels 0..max is floor(30 x 1.30^level); the config holds 30, 1.30 (upgrade-max-levels.md) and max 5.
# goal T12.1
func t_spigot_cost_floor_levels() -> void:
	var base: float = float(cv("spigot_flow_base_cost"))
	var growth: float = float(cv("spigot_flow_cost_growth"))
	var max_l: int = int(cv("spigot_flow_max_level"))
	eq(base, 30.0, "config: Spigot Flow base cost is the spec's $30")
	ck(absf(growth - 1.30) < 0.00001, "config: Spigot Flow growth is 1.30, upgrade-max-levels.md (%s)" % str(growth))
	eq(max_l, 3, "config: Spigot Flow max level is 3")   # spec 0.3.6 item 6: "`spigot_flow_max_level` is 3 ... Cost is unchanged"
	for n in range(0, max_l + 1):
		_spigot_level(n)
		eq(int(_eco().call("cost", "spigot_flow")), int(floor(base * pow(growth, float(n)) + 0.000001)), "Spigot Flow level %d: cost is floor(30 x 1.30^level)" % n)
	_eco().call("reset")
	_fin()


## Spec 0.3.6 item 6: "A round fills as many jars as the smaller of the level's outlets and the whole jars of honey left ... The round time is today's
## per-jar cycle ..., the same at every level." So round r (r = 1, 2, ...) bottles its jars together at r x bottling_seconds_per_jar, at every level.
# goal T12.1
func t_spigot_bottling_time_by_level() -> void:
	var spj: float = float(cv("bottling_seconds_per_jar"))
	var outlets: Array = cv("spigot_jars_at_once")
	var max_l: int = int(cv("spigot_flow_max_level"))
	near(spj, 3.0, "config: base bottling time is the spec's 3.0 s", 0.0001)
	eq(outlets, [1, 2, 4, 6], "config: spigot_jars_at_once is [1, 2, 4, 6] (levels 0-3)")
	var dt: float = 0.02
	for n in range(0, max_l + 1):
		var times: Array = await _spigot_times(n)
		ck(times.size() >= 2, "Spigot Flow %d: at least two jars bottled (%d)" % [n, times.size()])
		var left: int = times.size()
		var idx: int = 0
		var round_no: int = 0
		while left > 0:
			round_no += 1
			var k: int = mini(int(outlets[n]), left)
			for j in range(idx, idx + k):
				near(float(times[j]), float(round_no) * spj, "Spigot Flow %d: jar %d is bottled with round %d at %.2f s" % [n, j + 1, round_no, float(round_no) * spj], dt * 2.0 + 0.01)
			idx += k
			left -= k
	_eco().call("reset")
	_fin()


## The jar's flight time stays jar_fly_seconds at every Spigot Flow level: no jar shows at the spigot before it lands, one does right after.
# goal T12.1
func t_spigot_jar_flight_unchanged() -> void:
	var fly: float = float(cv("jar_fly_seconds"))
	eq(fly, 0.5, "config: jar flight time is 0.5 s (unchanged by item 12)")
	for n in range(0, int(cv("spigot_flow_max_level")) + 1):
		_spigot_level(n)
		var c: Object = await _mk_cen()
		if c == null:
			_fin()
			return
		_to_cranking(c, _cpf() * 2)
		_crank_done(c)
		_begin_bottling(c)
		var dt: float = 0.02
		var t: float = 0.0
		var landed_at: float = -1.0
		for i in int((fly + 0.5) / dt):
			c.call("advance", dt)
			t += dt
			if landed_at < 0.0 and float(c.call("spigot_jar_fraction")) >= 0.0:
				landed_at = t
		ck(landed_at >= 0.0, "Spigot Flow %d: the jar lands at the spigot" % n)
		near(landed_at, fly, "Spigot Flow %d: the jar lands after jar_fly_seconds" % n, dt * 2.0 + 0.01)
	_eco().call("reset")
	_fin()
