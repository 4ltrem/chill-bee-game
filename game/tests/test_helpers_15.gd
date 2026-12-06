extends "res://tests/test_stream.gd"

# Quinn: shared steps of the 0.3.5 item 6 sale tests (game/specs/0.3.5-juice-pass.md), written from the spec: MoneyLabel, Truck (`away`,
# `position`, `trip_elapsed`, `trip_seconds()`), meshes under the Truck, coin nodes named like *Coin*. Every number is read from the config.


## Every MeshInstance3D under the truck: path from the truck -> its y relative to the truck node (the node's own position cancels out).
func _sl_ys(tk: Node3D) -> Dictionary:
	var d: Dictionary = {}
	for n in tk.find_children("*", "MeshInstance3D", true, false):
		d[str(tk.get_path_to(n))] = (n as Node3D).global_position.y - tk.global_position.y
	return d


## One harvest-to-sale pass (through real input, _jc_harvest_to_sale) that records, from the Truck's `sold` signal on:
## pre = label digits and money = Economy.money at that moment; label samples [seconds since the sale, digits]; the distinct coin nodes ever
## shown and coin samples [seconds since the sale, coins shown]; and, once the truck is away, truck samples
## [seconds since it left, position, trip share, mesh ys]. {"ok","sold","pre","money_at_sold","money","label","coin_ids","coins","truck","trip_s"}.
func _sl_pass(m: Node) -> Dictionary:
	var rec: Dictionary = {"ok": false, "sold": 0, "pre": -1, "money_at_sold": -1, "money": -1, "label": [], "coin_ids": {}, "coins": [], "truck": [], "trip_s": -1.0}
	var p: Dictionary = _parts(m)
	if p.is_empty():
		return rec
	var label: Label = _nn(m, "MoneyLabel") as Label
	var tk: Node3D = p["Truck"] as Node3D
	var t0: Array = [-1, -1]   # [sale, left]
	tk.connect("paid", func(_amount: int) -> void:   # 0.3.5 row 3: the money and the coin juice start when the truck returns
		if t0[0] < 0:
			t0[0] = _gus()
			rec["pre"] = _jc_digits(label.text)
			rec["money_at_sold"] = int(_eco().get("money")))
	var cb: Callable = func() -> void:
		var now: int = _gus()
		if t0[0] >= 0:
			var t: float = float(now - int(t0[0])) / 1.0e6
			(rec["label"] as Array).append([t, _jc_digits(label.text)])
			var shown: int = 0
			for c in m.find_children("*Coin*", "CanvasItem", true, false):
				if (c as CanvasItem).is_visible_in_tree():
					shown += 1
					(rec["coin_ids"] as Dictionary)[c.get_instance_id()] = true
			(rec["coins"] as Array).append([t, shown])
		if bool(tk.get("away")):
			if t0[1] < 0:
				t0[1] = now
			var trip: float = float(tk.call("trip_seconds"))
			rec["trip_s"] = float(now - int(t0[1])) / 1.0e6
			(rec["truck"] as Array).append([rec["trip_s"], tk.position, float(tk.get("trip_elapsed")) / maxf(trip, 0.001), _sl_ys(tk)])
	process_frame.connect(cb)
	var r: Dictionary = await _jc_harvest_to_sale(m)
	process_frame.disconnect(cb)
	rec["ok"] = bool(r["ok"])
	rec["sold"] = int(r["sold"])
	rec["money"] = int(_eco().get("money"))
	return rec


## The truck position of a pass at `t` seconds since it left, linearly interpolated between the two frames around it (Vector3.INF if none).
func _sl_pos_at(truck: Array, t: float) -> Vector3:
	for i in range(1, truck.size()):
		var a: Array = truck[i - 1]
		var b: Array = truck[i]
		if float(a[0]) <= t and t <= float(b[0]):
			var span: float = maxf(float(b[0]) - float(a[0]), 0.000001)
			return (a[1] as Vector3).lerp(b[1] as Vector3, (t - float(a[0])) / span)
	return Vector3.INF
