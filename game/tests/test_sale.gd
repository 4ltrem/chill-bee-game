extends "res://tests/test_helpers_15.gd"

# Quinn: 0.3.5 item 6 (the sale: coins, count-up, truck bob), written from game/specs/0.3.5-juice-pass.md, contract line T6.1.
# Spec names used: Economy.money, MoneyLabel, Truck (position, away), config money_countup_seconds, sale_coin_count, sale_coin_fly_seconds,
# truck_bob_amplitude, truck_bob_seconds, truck_depart_bounce_seconds, truck_slide_distance, truck_slide_fraction, truck_trip_seconds.
# A sale is a one-tap action: only the "twice" step applies. The sale is made through real input (_jc_harvest_to_sale).


# goal T6.1
## Right after a sale Economy.money already holds the new value and MoneyLabel still shows the old one; the label reaches the new value after
## money_countup_seconds (+- 0.1 s); sale_coin_count coins fly, and none is shown after sale_coin_fly_seconds. Two sales on one farm.
func t_sale_money_is_new_at_once_label_counts_up_and_coins_fly_then_are_gone_twice() -> void:
	var m: Node = await _jc_main(true)
	if m == null:
		_fin()
		return
	_jc_watch_steps()
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco_reset()
		var r: Dictionary = await _sl_pass(m)
		ck(bool(r["ok"]) and int(r["sold"]) == 1, "%s step sale: the pass ended with one sale (sold %d)" % [L, int(r["sold"])])
		ck(int(r["money_at_sold"]) > int(r["pre"]) and int(r["pre"]) >= 0, "%s step sale: at the sale Economy.money (%d) is already above what MoneyLabel shows (%d)" % [L, int(r["money_at_sold"]), int(r["pre"])])
		var one: float = _jc_one_frame()
		var count_up: float = float(cv("money_countup_seconds"))
		var reached: float = -1.0
		var early: bool = false
		for s in r["label"]:
			if int(s[1]) == int(r["money_at_sold"]):
				reached = float(s[0])
				break
			if float(s[0]) < count_up - 0.1 and int(s[1]) == int(r["money_at_sold"]):
				early = true
		ck(reached >= 0.0, "%s step count-up: MoneyLabel reached the new value %d" % [L, int(r["money_at_sold"])])
		var land: float = float(cv("sale_coin_fly_seconds"))   # designer 12/5: the count-up starts when the coins land
		near(reached, land + count_up, 0.1 + one, "%s step count-up: the label reaches the new value sale_coin_fly_seconds + money_countup_seconds after the sale (diag: %d label samples, last at %.2f s)" % [L, (r["label"] as Array).size(), float((r["label"] as Array)[-1][0]) if (r["label"] as Array).size() > 0 else -1.0])
		# part way through, the label shows a value between the old and the new one: it counts, it does not jump
		var mid: int = -1
		for s in r["label"]:
			if float(s[0]) >= land + count_up * 0.5:
				mid = int(s[1])
				break
		ck(mid > int(r["pre"]) and mid < int(r["money_at_sold"]), "%s step count-up: half way the label (%d) is between the old (%d) and the new (%d) value" % [L, mid, int(r["pre"]), int(r["money_at_sold"])])
		var coin_n: int = int(cv("sale_coin_count"))
		eq((r["coin_ids"] as Dictionary).size(), coin_n, "%s step coins: sale_coin_count coins flew" % L)
		var fly: float = float(cv("sale_coin_fly_seconds"))
		var last_start: float = float(cv("sale_coin_stagger_seconds")) * float(coin_n - 1)   # spec: "staggered", the gap is the config's
		var seen_late: bool = false
		var seen_any: bool = false
		for s in r["coins"]:
			if int(s[1]) > 0:
				seen_any = true
			if float(s[0]) > fly + last_start + one and int(s[1]) > 0:
				seen_late = true
		ck(seen_any, "%s step coins: coins were shown after the sale" % L)
		ck(not seen_late, "%s step coins: none is shown after sale_coin_fly_seconds (%.2f s, the last coin started %.2f s late)" % [L, fly, last_start])
		await _wait(0.2)
	_jc_unwatch_steps()
	_fin()


# goal T6.1
## While the truck drives off and back, every mesh of it that stays still with juice off moves in y within +- truck_bob_amplitude of its rest
## and does go both above and below it; the truck node's position at the same time since leaving matches a juice-off run, and so does the
## trip's length. One juice-off run, then two juice-on sales on one farm.
func t_sale_truck_mesh_bobs_within_amplitude_while_trip_position_matches_juice_off_twice() -> void:
	_jc_watch_steps()
	var off: Dictionary = {}
	var m0: Node = await _jc_main(false)
	if m0 == null:
		_fin()
		return
	_eco_reset()
	off = await _sl_pass(m0)
	await _jc_free_main(m0)
	var off_truck: Array = off["truck"]
	ck(bool(off["ok"]) and off_truck.size() > 2, "step baseline: the juice-off sale ran and the truck was away (%d samples)" % off_truck.size())
	if off_truck.size() <= 2:
		_jc_unwatch_steps()
		_fin()
		return
	# meshes that stay still with juice off: only those can show the bob
	var rest: Dictionary = (off_truck[0] as Array)[3]
	var still: Array[String] = []
	for path: String in rest.keys():
		var lo: float = INF
		var hi: float = -INF
		for s in off_truck:
			var ys: Dictionary = (s as Array)[3]
			if ys.has(path):
				lo = minf(lo, float(ys[path]))
				hi = maxf(hi, float(ys[path]))
		if hi - lo < 0.001:
			still.append(path)
	ck(still.size() > 0, "step baseline: the truck has meshes that stay still with juice off (%d)" % still.size())
	var m: Node = await _jc_main(true)
	if m == null:
		_jc_unwatch_steps()
		_fin()
		return
	var amp: float = float(cv("truck_bob_amplitude"))
	var slice: float = clampf(float(cv("truck_slide_fraction")), 0.01, 0.5)
	var speed: float = float(cv("truck_slide_distance")) / maxf(float(cv("truck_trip_seconds")) * slice, 0.001)
	var first_trip: float = -1.0
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco_reset()
		var on: Dictionary = await _sl_pass(m)
		var one: float = _jc_one_frame()
		var tr: Array = on["truck"]
		ck(bool(on["ok"]) and tr.size() > 2, "%s step drive: the juice-on sale ran and the truck was away (%d samples)" % [L, tr.size()])
		var up: float = 0.0
		var down: float = 0.0
		var worst: float = 0.0
		var bounce: float = float(cv("truck_engine_start_seconds")) + float(cv("truck_depart_bounce_seconds")) + one   # the bounce starts when the engine wait ends
		var driving: int = 0
		for s in tr:
			var sa: Array = s
			# spec: "bobs ... while it drives off and back": the two slides of the trip, after the one bounce on leaving
			var share: float = float(sa[2])
			if float(sa[0]) <= bounce or not (share < slice or share > 1.0 - slice):
				continue
			driving += 1
			var ys: Dictionary = sa[3]
			for path in still:
				if ys.has(path):
					var dev: float = float(ys[path]) - float(rest[path])
					worst = maxf(worst, absf(dev))
					up = maxf(up, dev)
					down = minf(down, dev)
		ck(driving > 0, "%s step drive: %d samples while driving off and back" % [L, driving])
		ck(worst <= amp + 0.005, "%s step bob: no mesh is more than truck_bob_amplitude (%.3f) from its rest in y (worst %.4f)" % [L, amp, worst])
		ck(up >= amp * 0.5 and down <= -amp * 0.5, "%s step bob: the mesh goes both above (%.4f) and below (%.4f) its rest by at least half the amplitude" % [L, up, down])
		# the trip's path and time are unchanged against the juice-off run
		var tol: float = speed * (_jc_one_frame() * 2.0) + 0.01
		var off_worst: float = 0.0
		var y_worst: float = 0.0
		var compared: int = 0
		for s in tr:
			var q: Vector3 = _sl_pos_at(off_truck, float((s as Array)[0]))
			if q == Vector3.INF:
				continue
			compared += 1
			off_worst = maxf(off_worst, ((s as Array)[1] as Vector3).distance_to(q))
			y_worst = maxf(y_worst, absf(((s as Array)[1] as Vector3).y - q.y))   # the slide is flat: any y gap is a lift of the node itself
		ck(compared > 0, "%s step trip: %d samples compared with the juice-off run" % [L, compared])
		ck(off_worst <= tol, "%s step trip: the truck node's position matches the juice-off run at the same time since leaving (worst gap %.4f, allowed %.4f)" % [L, off_worst, tol])
		ck(y_worst <= 0.002, "%s step trip: the truck node is never lifted in y against the juice-off run (worst y gap %.4f, bob amplitude %.3f)" % [L, y_worst, amp])
		near(float(on["trip_s"]), float(off["trip_s"]), 2.0 * one + 0.05, "%s step trip: the time away equals the juice-off run's" % L)
		if run == 1:
			first_trip = float(on["trip_s"])
		else:
			near(float(on["trip_s"]), first_trip, 2.0 * one + 0.05, "run 2 step twice: the second sale's time away equals the first's")
		await _wait(0.2)
	_jc_unwatch_steps()
	_fin()
