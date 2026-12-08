extends "res://tests/test_helpers_19.gd"

# Quinn: 0.3.6 item 11 (the Plant patch tile shows the patch number), written from game/specs/0.3.6-after-final-polish.md before the code.
# A tile and its number are not interactive and nothing in them keeps running: no leave/come-back sequence; each test runs twice. Buys are real taps.


## Shop row (Habitat tab): the number is owned + 1 at 0, 1, one below the max and the max at the max; a real tap on Buy moves it. Twice.
# goal T11.1
func t_patch_number_shop_row_is_owned_plus_one_and_max_at_max_after_a_buy_twice() -> void:
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	for run in [1, 2]:
		e.call("reset")
		await _frames(3)
		ck(await _pt_open_shop(m), "run %d step open: the Shop sheet opens" % run)
		await _pt_tab(m, "Habitat")
		var row: Node = m.find_child("Row_plant_patch", true, false)
		ck(row != null, "run %d step open: the Plant patch row exists" % run)
		if row == null:
			break
		for n in _pn_levels():
			await _pn_set_patches(n)
			eq(_pn_problems(_pv_tile(row), n, "run %d owned %d" % [run, n]), [], "run %d step set owned %d: the Shop tile shows %d" % [run, n, _pn_want(n)])
		# a real buy moves the number
		await _pn_set_patches(0)
		_qb_money(1000000000)
		var buy: Button = _row_buy(row)
		ck(buy != null and not buy.disabled, "run %d step buy: the Buy button is enabled" % run)
		if buy != null:
			await _pt_tap(buy)
			eq(int(e.call("level", "plant_patch")), 1, "run %d step buy: a patch was bought" % run)
			eq(_pn_problems(_pv_tile(row), 1, "run %d after a buy" % run), [], "run %d step buy: the tile now shows %d" % [run, _pn_want(1)])
		await _pt_tab(m, "Bees")
		await _pt_close_shop(m)
	e.call("reset")
	_fin()


## QuickBuy bar with Plant patch as the next buy: owned + 1 at 0, 1 and below the max; each real tap on Buy moves the number. Twice.
# goal T11.1
func t_patch_number_quickbuy_bar_is_owned_plus_one_and_follows_each_buy_twice() -> void:
	var m: Node = await _qb_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	var mx: int = int(cv("patch_slots"))
	for run in [1, 2]:
		e.call("reset")
		await _frames(3)
		await _pn_others_max()
		_qb_money(1000000000)
		for n in _pn_levels():
			if n >= mx:
				continue   # at the max Plant patch is no longer a next buy; the Shop row test covers the max
			await _pn_set_patches(n)
			_qb_money(1000000000)
			await _frames(3)
			eq(_qb_next(), "plant_patch", "run %d step set owned %d: Plant patch is the bar's next buy" % [run, n])
			ck(_qb_shown(m), "run %d step set owned %d: the bar shows" % [run, n])
			eq(_pn_problems(_pv_tile(_qb_bar(m)), n, "run %d bar owned %d" % [run, n], false), [], "run %d step set owned %d: the bar's tile shows %d" % [run, n, _pn_want(n)])
		await _pn_set_patches(0)
		for i in mx - 1:
			_qb_money(1000000000)
			await _frames(3)
			var owned: int = int(e.call("level", "plant_patch"))
			eq(_pn_problems(_pv_tile(_qb_bar(m)), owned, "run %d bar before buy %d" % [run, i + 1], false), [], "run %d step before buy %d: the bar's tile shows %d" % [run, i + 1, _pn_want(owned)])
			await _pt_tap(_qb_btn(m))
			eq(int(e.call("level", "plant_patch")), owned + 1, "run %d step buy %d: a real tap on Buy planted one patch" % [run, i + 1])
	e.call("reset")
	_fin()
