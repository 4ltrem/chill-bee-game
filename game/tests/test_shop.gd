extends "res://tests/test_lid_clip.gd"

# Quinn: 0.2 item 1 (upgrade shop rows), written from game/specs/0.2-first-automation.md (item 1) and game/specs/0.2-node-handoff.md.
# Every expected number is read from the config: floori(base * growth^level), the max level, the Auto-Sell gate level.

const _SHOP_ORDER: Array[String] = ["Worker Swarm Count", "Flight Endurance", "Heated Uncapping Fork", "Long Fork", "Centrifuge Gearing", "Deep Frame", "Overflow Storage", "Motor", "Auto-Scraper", "Spigot Flow", "Faster Delivery", "Auto-Sell", "Artisanal Branding"]   # spec 0.4 item 9: "an `overflow_storage` row ... sits in the Hive tab" (name assumed "Overflow Storage"); spec 0.4 item 7: "an `artisanal` row sits in the Sales tab (item 13) after Auto-Sell"; spec 0.4 item 13: rows walk tab by tab (Bees, Hive, Machines, Sales): Spigot Flow leaves Hive for Machines, Faster Delivery and Auto-Sell go to Sales
# spec 0.2 item 12: "Spigot Flow ... A new shop row after Centrifuge Gearing: base $30, 1.20x growth, max level 5" (seven rows now)
# id -> [base key, growth key, max key]; Auto-Sell is a one-time buy (max 1, price auto_sell_cost, no growth)
const _SHOP_KEYS: Dictionary = {
	"swarm": ["swarm_base_cost", "swarm_cost_growth", "swarm_max_level"],
	"flight": ["flight_base_cost", "flight_cost_growth", "flight_max_level"],
	"heated_fork": ["heated_fork_base_cost", "heated_fork_cost_growth", "heated_fork_max_level"],
	"gearing": ["gearing_base_cost", "gearing_cost_growth", "gearing_max_level"],
	"spigot_flow": ["spigot_flow_base_cost", "spigot_flow_cost_growth", "spigot_flow_max_level"],
	"faster_delivery": ["faster_delivery_base_cost", "faster_delivery_cost_growth", "faster_delivery_max_level"],
	"deep_frame": ["deep_frame_base_cost", "deep_frame_cost_growth", "deep_frame_max_level"],   # spec 0.4 item 5: $150, 1.45x, max 3
	"overflow_storage": ["overflow_storage_base_cost", "overflow_storage_cost_growth", "overflow_storage_max_level"],   # spec 0.4 item 9: $120, 1.40x, max 3
	"artisanal": ["artisanal_base_cost", "artisanal_cost_growth", "artisanal_max_level"],   # spec 0.4 item 7: $60, 1.25x, max 10
}
const _SHOP_IDS: Array[String] = ["swarm", "flight", "heated_fork", "long_fork", "gearing", "deep_frame", "overflow_storage", "motor", "auto_scraper", "spigot_flow", "faster_delivery", "auto_sell", "artisanal"]   # spec 0.4 item 3: "a one-time `auto_scraper` row ... sits in the Shop's Machines tab (item 13)", after motor (item 13: "the motor, the auto-scraper and Spigot Flow"); spec 0.4 item 2: motor leads the Machines tab (item 13); spec 0.4 item 9: overflow_storage in the Hive tab after deep_frame; spec 0.4 item 7: artisanal after Auto-Sell in Sales; spec 0.4 item 13: the order _shop_rows_all walks the tabs
const _SHOP_AUTO_IDX: int = 11  # spec 0.4 item 3: the auto_scraper row joins Machines between motor and Spigot Flow, so auto_sell moves from 10 to 11; spec 0.4 item 2: the motor row joins Machines before Spigot Flow, so auto_sell moves from 9 to 10; spec 0.4 item 1: the long_fork row sits after Heated Fork, so auto_sell moves from 8 to 9; index of auto_sell in _SHOP_IDS / the rows (it ends the Sales tab, before the Habitat row)


func _shop_expect_cost(id: String, lvl: int) -> int:
	if id == "auto_sell":
		return floori(float(cv("auto_sell_cost")))
	if id == "long_fork":   # spec 0.4 item 1: "a one-time `long_fork` row (cost `long_fork_cost` $200"
		return floori(float(cv("long_fork_cost")))
	if id == "motor":   # spec 0.4 item 2: "a one-time `motor` row (cost `motor_cost` $150"
		return floori(float(cv("motor_cost")))
	if id == "auto_scraper":   # spec 0.4 item 3: "cost `auto_scraper_cost` $400"
		return floori(float(cv("auto_scraper_cost")))
	var k: Array = _SHOP_KEYS[id]
	return floori(float(cv(k[0])) * pow(float(cv(k[1])), float(lvl)))


func _shop_max(id: String) -> int:
	return 1 if _shop_one_time(id) else int(cv(_SHOP_KEYS[id][2]))


## One-time buys (spec 0.4 item 1: the Long Fork is "one-time"; Auto-Sell too): one price, "Owned" once bought.
func _shop_one_time(id: String) -> bool:
	return id == "auto_sell" or id == "long_fork" or id == "motor" or id == "auto_scraper"   # spec 0.4 item 3: "a one-time `auto_scraper` row"


## spec 0.4 item 1: the Long Fork is "locked until Heated Fork reaches `long_fork_unlock_heated_level`"; opens it.
func _shop_open_long_fork() -> void:
	_eco().call("set_level", "heated_fork", int(cv("long_fork_unlock_heated_level")))


## spec 0.4 item 2: the motor is "locked until Gearing reaches `motor_unlock_gearing_level` 2"; opens it.
func _shop_open_motor() -> void:
	_eco().call("set_level", "gearing", int(cv("motor_unlock_gearing_level")))


## spec 0.4 item 3: the auto-scraper is "locked until the Long Fork is owned" (gate line "Needs Long Fork"); opens it.
func _shop_open_auto_scraper() -> void:
	_eco().call("set_level", "long_fork", 1)


func _shop_unlock_level() -> int:
	return int(cv("auto_sell_unlock_delivery_level"))


## Every upgrade to 0 and money to 0 (Economy.reset), through the economy's own API.
func _shop_zero() -> Node:
	var e: Node = _eco()
	e.call("reset")
	return e


## Item 14: makes the shop reachable under either shop_layout. Sheet: a real tap on the Shop button (real=true) or set_sheet_open(true); compact: nothing to do.
func _shop_open(m: Node, real: bool = false) -> void:
	var panel: Node = m.find_child("ShopPanel", true, false)
	if panel == null or not panel.has_method("set_sheet_open") or panel.visible:
		return
	var sb: Control = m.find_child("ShopButton", true, false) as Control
	if real and sb != null and sb.is_visible_in_tree():
		await fi.tap_at(sb.get_global_rect().get_center())
	else:
		panel.call("set_sheet_open", true)
	await _frames(3)


## 0.3 item 4: the Journal button shows only from `thriving` on; reaches thriving through the economy's own API (add_habitat up to habitat_thriving).
func _reach_thriving(m: Node) -> void:
	var e: Node = _eco()
	e.call("add_habitat", int(cv("habitat_thriving")))
	await _frames(3)


# spec 0.3.1 item 3: "Bees (Tree A): Swarm, Flight Endurance. Hive: Heated Fork, Centrifuge Gearing, Spigot Flow, Faster Delivery, Auto-Sell. Habitat: Plant wildflower patch."
const _SHOP_TAB_IDS: Dictionary = {
	"Bees": ["swarm", "flight"],
	# spec 0.4 item 5: "a `deep_frame` row ... sits in the Hive tab" (after Faster Delivery, before Auto-Sell)
	# spec 0.4 item 13: "the tabs are, in order, Bees, Hive, Machines, Sales, Habitat, Research, Refinery. Hive holds Heated Fork, Long Fork, Deep Frame,
	# Overflow Storage and Centrifuge Gearing; Machines holds the motor, the auto-scraper and Spigot Flow; Sales holds Faster Delivery, Auto-Sell and Artisanal Branding."
	# Only rows that exist in Economy.UPGRADE_IDS are listed (long_fork, motor, auto_scraper, artisanal_branding arrive with their purchase goals: add them here then).
	"Hive": ["heated_fork", "long_fork", "gearing", "deep_frame", "overflow_storage"],   # spec 0.4 item 1: the `long_fork` row "sits in the Shop's Hive tab after Heated Fork"   # spec 0.4 item 9: the `overflow_storage` row sits in the Hive tab
	"Machines": ["motor", "auto_scraper", "spigot_flow"],   # spec 0.4 item 2: the `motor` row "sits in the Shop's Machines tab (item 13)"; spec 0.4 item 3: the `auto_scraper` row sits there too
	"Sales": ["faster_delivery", "auto_sell", "artisanal"],   # spec 0.4 item 7: artisanal after Auto-Sell
	"Habitat": ["plant_patch"],
}


## Spec 0.3.1 item 3: with shop_layout 1 the sheet has five tabs (TabBees ... TabRefinery); the compact panel (shop_layout 0) has none.
func _shop_has_tabs(m: Node) -> bool:
	return m.find_child("TabBees", true, false) != null


## Selects a Shop tab by its node suffix ("Bees", "Hive", "Habitat", "Research", "Refinery"); false when there are no tabs.
func _shop_tab(m: Node, key: String) -> bool:
	var b: Button = m.find_child("Tab" + key, true, false) as Button
	if b == null:
		return false
	if b.toggle_mode:
		b.button_pressed = true
	b.pressed.emit()
	await _frames(2)
	return true


## The visible rows of the shop list, in order (RowTemplate is hidden; handoff: ShopRows holds the rows).
## With tabs (spec 0.3.1 item 3: "then the selected tab's rows") only the selected tab's rows show; _shop_rows_all walks the tabs.
func _shop_rows(m: Node) -> Array:
	var out: Array = []
	var holder: Node = m.find_child("ShopRows", true, false)
	ck(holder != null, "ShopRows exists (handoff item 1)")
	if holder == null:
		return out
	var tabs: bool = _shop_has_tabs(m)
	for c in holder.get_children():
		if c is Control and c.name != &"RowTemplate" and ((c as Control).is_visible_in_tree() if tabs else (c as Control).visible):
			out.append(c)
	return out


## Every row in the spec's order (Bees, Hive, Habitat tabs, or the one list without tabs). Opens the sheet, ends on the Bees tab.
func _shop_rows_all(m: Node) -> Array:
	await _shop_open(m)
	if not _shop_has_tabs(m):
		return _shop_rows(m)
	var out: Array = []
	for key in _SHOP_TAB_IDS.keys():
		await _shop_tab(m, key)
		out.append_array(_shop_rows(m))
	await _shop_tab(m, "Bees")
	return out


func _row_name(row: Node) -> String:
	var l: Label = row.find_child("NameLabel", true, false) as Label
	return l.text if l != null else ""


func _row_buy(row: Node) -> Button:
	var bs: Array = row.find_children("*", "Button", true, false)
	return bs[0] as Button if bs.size() > 0 else null


func _row_text(row: Node, label: String) -> Label:
	return row.find_child(label, true, false) as Label


## Costs: base x growth^level, floored, for levels 0..max (a one-time buy: its one price).
# goal T1.1
func t_shop_costs_floor_base_growth() -> void:
	var e: Node = _eco()
	for id in _SHOP_IDS:
		for lvl in _shop_max(id) + 1:
			if _shop_one_time(id) and lvl > 0:
				break
			e.call("set_level", id, lvl)
			eq(int(e.call("cost", id)), _shop_expect_cost(id, lvl), "%s: cost at level %d is floor(base x growth^level)" % [id, lvl])
	_fin()


## A buy subtracts the cost and raises the level by one; every row, from level 0 up to its max.
# goal T1.1
func t_shop_buy_deducts_and_levels() -> void:
	var e: Node = _eco()
	e.call("set_level", "faster_delivery", _shop_unlock_level())   # opens the Auto-Sell gate
	for id in _SHOP_IDS:
		e.call("set_level", id, 0 if id != "faster_delivery" else _shop_unlock_level())
		if id == "long_fork":
			_shop_open_long_fork()   # the gate: buy refuses below Heated Fork 3
		if id == "motor":
			_shop_open_motor()
		if id == "auto_scraper":
			_shop_open_auto_scraper()   # spec 0.4 item 3: locked until the Long Fork is owned
		var start: int = int(e.call("level", id))
		for step in _shop_max(id) - start:
			var cost: int = _shop_expect_cost(id, start + step)
			e.set("money", cost + 7)
			ck(bool(e.call("buy", id)), "%s: buy %d succeeds with cost + 7" % [id, step])
			eq(int(e.get("money")), 7, "%s: money after buy %d is what was left over" % [id, step])
			eq(int(e.call("level", id)), start + step + 1, "%s: level after buy %d" % [id, step])
	_fin()


## Buttons are disabled when unaffordable, maxed or locked, and enabled otherwise; the button shows "$cost" (rounded down).
# goal T1.1
func t_shop_buttons_disabled_unaffordable_maxed_locked() -> void:
	_portrait()
	var m: Node = await _mk_main()
	if m == null:
		_fin()
		return
	var e: Node = _shop_zero()
	e.call("set_level", "faster_delivery", _shop_unlock_level())
	await _frames(2)
	var rows: Array = await _shop_rows_all(m)   # spec 0.3.1 item 3: "then the selected tab's rows": walk the tabs for all eight
	# spec 0.3 item 3: plant_patch is an eighth row after Auto-Sell; this test covers the seven upgrade rows
	eq(rows.size(), _SHOP_IDS.size() + 1, "one row per upgrade")
	if rows.size() != _SHOP_IDS.size() + 1:
		_fin()
		return
	for i in _SHOP_IDS.size():
		var id: String = _SHOP_IDS[i]
		if id == "long_fork":
			_shop_open_long_fork()   # spec 0.4 item 1: locked until Heated Fork 3, so open the gate for the enabled/disabled checks
		if id == "motor":
			_shop_open_motor()   # spec 0.4 item 2: locked until Gearing 2
		if id == "auto_scraper":
			_shop_open_auto_scraper()   # spec 0.4 item 3: locked until the Long Fork is owned
		var row: Node = rows[i]
		for r in rows:   # 12/12: rows come tab by tab (0.4 item 13), so pick the row by its name, not its index
			if String((r as Node).name) == "Row_" + id:
				row = r
		var btn: Button = _row_buy(row)
		ck(btn != null, "%s: the row has a buy button" % id)
		if btn == null:
			continue
		var lvl: int = int(e.call("level", id))
		var cost: int = _shop_expect_cost(id, lvl)
		e.set("money", cost - 1)
		e.call("earn", 0)
		e.emit_signal("money_changed", cost - 1)
		await _frames(2)
		ck(btn.disabled, "%s: disabled with cost - 1 (unaffordable)" % id)
		ck(btn.text.contains("$%d" % cost), "%s: the button shows the next cost $%d (text '%s')" % [id, cost, btn.text])
		e.set("money", cost)
		e.emit_signal("money_changed", cost)
		await _frames(2)
		ck(not btn.disabled, "%s: enabled with exactly the cost (not locked, not maxed)" % id)
		# maxed
		e.call("set_level", id, _shop_max(id))
		e.set("money", 100000000)
		e.emit_signal("money_changed", 100000000)
		await _frames(2)
		ck(btn.disabled, "%s: disabled when maxed, even with a fortune" % id)
		e.call("set_level", id, 0 if id != "faster_delivery" else _shop_unlock_level())
		e.set("money", 0)
	# locked: Auto-Sell with Faster Delivery 0 and a fortune
	e.call("set_level", "faster_delivery", 0)
	e.call("set_level", "auto_sell", 0)
	e.set("money", 100000000)
	e.emit_signal("money_changed", 100000000)
	await _frames(2)
	ck(_row_buy(rows[_SHOP_AUTO_IDX]).disabled, "Auto-Sell: disabled while locked, even with a fortune")
	_fin()


## Rows in the spec's order; level text "Lv n / max" (or "Owned" once a one-time buy is bought).
# goal T1.1
func t_shop_rows_order_and_level_text() -> void:
	var m: Node = await _mk_main()
	if m == null:
		_fin()
		return
	var e: Node = _shop_zero()
	e.call("set_level", "faster_delivery", _shop_unlock_level())
	await _frames(2)
	var rows: Array = await _shop_rows_all(m)   # spec 0.3.1 item 3: rows are per tab (Bees, Hive, Habitat), in the GDD order
	# spec 0.3 item 3: plant_patch is an eighth row after Auto-Sell; the order list covers the seven before it
	eq(rows.size(), _SHOP_ORDER.size() + 1, "rows: seven upgrades plus plant_patch")
	for i in mini(rows.size(), _SHOP_ORDER.size()):
		eq(_row_name(rows[i]), _SHOP_ORDER[i], "row %d name" % i)
		var lab: Label = _row_text(rows[i], "LevelLabel")
		ck(lab != null, "row %d has a LevelLabel" % i)
		if lab == null:
			continue
		var id: String = _SHOP_IDS[i]
		if not _shop_one_time(id):   # spec 0.4 item 1: the Long Fork is one-time, so it reads "Owned" like Auto-Sell
			e.call("set_level", id, 1)
			await _frames(2)
			var want_max: int = _shop_max(id)
			eq(lab.text, "Lv %d / %d" % [int(e.call("level", id)), want_max], "%s: level text" % id)
		else:
			e.call("set_level", id, 1)
			await _frames(2)
			eq(lab.text, "Owned", "%s: level text once bought" % id)
	_fin()


## Auto-Sell is locked until Faster Delivery 1: the gate text shows, nothing can buy it; at Faster Delivery 1 the gate goes.
# goal T1.1
func t_shop_auto_sell_locked_until_delivery_1() -> void:
	var m: Node = await _mk_main()
	if m == null:
		_fin()
		return
	var e: Node = _shop_zero()
	e.set("money", 100000000)
	e.emit_signal("money_changed", 100000000)
	await _frames(2)
	var rows: Array = await _shop_rows_all(m)   # spec 0.3.1 item 3: rows are per tab; the Auto-Sell gate shows on the Hive tab
	await _shop_tab(m, "Sales")   # spec 0.4 item 13: "Sales holds Faster Delivery, Auto-Sell and Artisanal Branding"
	# spec 0.3 item 3: plant_patch is an eighth row after Auto-Sell (index 6 stays Auto-Sell)
	if rows.size() != _SHOP_IDS.size() + 1:
		ck(false, "eight rows expected, got %d" % rows.size())
		_fin()
		return
	var row: Node = rows[_SHOP_AUTO_IDX]
	var gate: Label = _row_text(row, "GateLabel")
	ck(gate != null and gate.is_visible_in_tree(), "step locked: the Auto-Sell gate label shows")
	if gate != null:
		eq(gate.text, "Needs Faster Delivery %d" % _shop_unlock_level(), "step locked: gate text")
	ck(_row_buy(row).disabled, "step locked: the Auto-Sell button is disabled with a fortune")
	ck(not bool(e.call("buy", "auto_sell")), "step locked: buy('auto_sell') refused")
	eq(int(e.get("money")), 100000000, "step locked: money untouched by the refused buy")
	eq(int(e.call("level", "auto_sell")), 0, "step locked: Auto-Sell still not owned")
	for i in _SHOP_AUTO_IDX:
		if _SHOP_IDS[i] == "long_fork" or _SHOP_IDS[i] == "motor" or _SHOP_IDS[i] == "auto_scraper":
			continue   # spec 0.4 item 1: its gate line "Needs Heated Fork 3" shows while Heated Fork is below 3; spec 0.4 item 2: the motor's "Needs Centrifuge Gearing 2"
		var g: Label = _row_text(rows[i], "GateLabel")
		ck(g == null or not g.is_visible_in_tree(), "%s has no gate" % _SHOP_IDS[i])
	# one level short of the gate (when the gate is above 1), then the gate level
	var unlock: int = _shop_unlock_level()
	if unlock > 1:
		e.call("set_level", "faster_delivery", unlock - 1)
		await _frames(2)
		ck(_row_buy(row).disabled, "step one short: still disabled")
	e.call("set_level", "faster_delivery", unlock)
	await _frames(2)
	ck(gate == null or not gate.is_visible_in_tree(), "step unlocked: the gate label is gone")
	ck(not _row_buy(row).disabled, "step unlocked: the Auto-Sell button is enabled")
	ck(bool(e.call("buy", "auto_sell")), "step unlocked: buy succeeds")
	eq(int(e.get("money")), 100000000 - floori(float(cv("auto_sell_cost"))), "step unlocked: the price was taken")
	_fin()


## The real mouse press on the first row's buy button buys; twice in a row, the second buy costs the next level's price.
# goal T1.1
func t_shop_buy_button_real_click_twice() -> void:
	_portrait()
	var m: Node = await _mk_main()
	if m == null:
		_fin()
		return
	var e: Node = _shop_zero()
	var c0: int = _shop_expect_cost("swarm", 0)
	var c1: int = _shop_expect_cost("swarm", 1)
	e.set("money", c0 + c1 + 5)
	e.emit_signal("money_changed", c0 + c1 + 5)
	await _frames(3)
	await _shop_open(m, true)   # item 14: a real tap on the Shop button (sheet layout)
	var rows: Array = _shop_rows(m)
	if rows.is_empty():
		ck(false, "no rows")
		_fin()
		return
	var btn: Button = _row_buy(rows[0])
	ck(btn != null and btn.is_visible_in_tree(), "the first row's buy button is on screen")
	if btn == null:
		_fin()
		return
	await fi.tap_at(btn.get_global_rect().get_center())
	await _frames(2)
	eq(int(e.call("level", "swarm")), 1, "run 1: one real press buys one level")
	eq(int(e.get("money")), c1 + 5, "run 1: money after the press")
	await fi.tap_at(btn.get_global_rect().get_center())
	await _frames(2)
	eq(int(e.call("level", "swarm")), 2, "run 2: the second press buys the next level")
	eq(int(e.get("money")), 5, "run 2: the second price is the next level's, not the first's")
	await fi.tap_at(btn.get_global_rect().get_center())
	await _frames(2)
	eq(int(e.call("level", "swarm")), 2, "run 3: unaffordable, the press buys nothing")
	_fin()


## No shop row overlaps another control at 720 x 1280, and the list scrolls to its last row when the rows do not fit.
# goal T1.1
func t_shop_no_row_overlaps_other_controls() -> void:
	_portrait()
	var m: Node = await _mk_main()
	if m == null:
		_fin()
		return
	await _frames(2)
	await _shop_open(m)
	# spec 0.2 item 14: "The shop panel is tall enough to show all seven rows at once at 720 × 1280, with no scroll container" (replaces item 1's "the panel scrolls")
	ck(m.find_child("ShopScroll", true, false) == null, "no ShopScroll container (item 14)")
	var scroll: Control = m.find_child("ShopRows", true, false) as Control
	ck(scroll != null, "ShopRows exists")
	if scroll == null:
		_fin()
		return
	var e: Node = _shop_zero()
	e.call("set_level", "faster_delivery", _shop_unlock_level())
	await _frames(3)
	var sr: Rect2 = scroll.get_global_rect()
	var view: Rect2 = _vp()
	ck(view.encloses(sr), "the shop list sits inside the 720 x 1280 screen %s" % str(sr))
	var panel: Control = m.find_child("ShopPanel", true, false) as Control
	var others: Array = []
	# spec 0.3 goal C3 item 3: "The open Shop ... may cover the Harvest, Sell and Spin icons" and "Shop covers the whole screen, top info included":
	# TopInfo and the three icons are no longer cleared by the rows; BackButton, the count and hint labels stay checked
	for nm in ["BackButton", "HiveCountLabel", "HintLabel"]:
		var c: Control = _node(m, nm) as Control
		if c != null and c.is_visible_in_tree() and c.get_global_rect().size.x > 0.0:
			if panel != null and (panel.is_ancestor_of(c) or panel.top_level):   # item 14: an open sheet floats over the farm icons by design
				continue
			others.append([nm, c.get_global_rect()])
	# spec 0.3.1 item 1: "The JournalButton leaves the Shop (ShopPanel/ShopBox) and becomes a farm-view icon": it is no longer a control
	# the rows must clear (the open sheet floats over farm icons, item 14); reach thriving anyway so the rows are tested in that state
	await _reach_thriving(m)
	# spec 0.3.1 item 3: "every row of the selected tab, the header and the tabs stay on screen at 720 × 1280 (the Hive tab's five rows the most)":
	# with tabs the Hive tab is the one checked; "With shop_layout = 0 ... one list of the eight rows, no tabs"
	if _shop_has_tabs(m):
		await _shop_tab(m, "Hive")
	var rows: Array = _shop_rows(m)
	var want_rows: int = (_SHOP_TAB_IDS["Hive"] as Array).size() if _shop_has_tabs(m) else _SHOP_IDS.size() + 1
	eq(rows.size(), want_rows, "the selected tab's rows (all eight without tabs)")
	# at the top, then scrolled to the bottom: every row's on-screen part (clipped to the list) is clear of the other controls and of its neighbours
	for pos in [0]:   # item 14: no scrolling, every row is on screen at once
		await _frames(3)
		var shown: Array = []
		for i in rows.size():
			var rr: Rect2 = (rows[i] as Control).get_global_rect().intersection(sr)
			if rr.size.y > 0.0:
				shown.append([_row_name(rows[i]), rr])
		for a in shown:
			for o in others:
				ck(not (a[1] as Rect2).intersects(o[1] as Rect2), "scroll %d: row '%s' %s overlaps %s %s" % [pos, a[0], str(a[1]), o[0], str(o[1])])
		for i in shown.size():
			for j in range(i + 1, shown.size()):
				ck(not (shown[i][1] as Rect2).intersects(shown[j][1] as Rect2), "scroll %d: rows '%s' and '%s' overlap" % [pos, shown[i][0], shown[j][0]])
		for rw in rows:
			ck(view.encloses((rw as Control).get_global_rect()), "row '%s' is whole on screen without scrolling (item 14)" % _row_name(rw))
	_fin()


## Item 14: no scroll container in the shop panel, all rows inside the panel and on screen at the project's window size, none over another control.
# goal T14.1
func t_shop_seven_rows_on_screen_no_scroll() -> void:
	if _root_size_saved == Vector2i.ZERO:
		_root_size_saved = root.size
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")), int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	var m: Node = await _mk_main()
	if m == null:
		_fin()
		return
	await _frames(2)
	await _shop_open(m)
	var panel: Control = m.find_child("ShopPanel", true, false) as Control
	ck(panel != null, "step open: ShopPanel exists")
	if panel == null:
		_fin()
		return
	var e: Node = _shop_zero()
	e.call("set_level", "faster_delivery", _shop_unlock_level())   # Auto-Sell unlocked: its row and gate text are at their tallest
	await _frames(3)
	# spec 0.4 item 13: "The tab row keeps its ScrollContainer (12/6), so seven tab names may scroll sideways"; "No tab holds more than 5 rows, so every row ... is whole on screen
	# at 720×1280 without scrolling": the only scroll container allowed is the tab row's; the rows' one (if any) must have nothing to scroll (checked below).
	var bad_scrolls: Array = []
	for sc in panel.find_children("*", "ScrollContainer", true, false):
		if sc.name != &"ShopTabsScroll":
			bad_scrolls.append(String(sc.name))
	ck(bad_scrolls.is_empty() or bad_scrolls == ["ShopRowsScroll"], "no ScrollContainer under ShopPanel besides the tab row's (item 13), found %s" % str(bad_scrolls))
	# spec 0.3.1 item 3: the Hive tab's five rows are the most on one tab; with shop_layout = 0 "one list of the eight rows, no tabs"
	if _shop_has_tabs(m):
		await _shop_tab(m, "Hive")
	var rows: Array = _shop_rows(m)
	# spec 0.3 goal C4 item 3: "with `shop_layout = 0` all eight rows show at 720 × 1280 with no scroll container" (plant_patch is the eighth row)
	var want_rows: int = (_SHOP_TAB_IDS["Hive"] as Array).size() if _shop_has_tabs(m) else _SHOP_IDS.size() + 1
	eq(rows.size(), want_rows, "all %d rows of the selected list are shown at once" % want_rows)
	var view: Rect2 = _vp()
	var pr: Rect2 = panel.get_global_rect()
	ck(view.encloses(pr), "the shop panel is on screen %s in %s" % [str(pr), str(view)])
	var others: Array = []
	# spec 0.3 goal C3 item 3: "The open Shop may cover the Harvest, Sell and Spin icons ... this replaces 0.2 item 14's 'still clears the HUD'":
	# the three icons and the HUD-clearance check are gone; rows still must not overlap each other and must stay on screen
	for nm in ["BackButton", "HiveCountLabel", "HintLabel"]:
		var c: Control = _node(m, nm) as Control
		if c != null and c.is_visible_in_tree() and c.get_global_rect().size.x > 0.0 and not panel.is_ancestor_of(c):
			others.append([nm, c.get_global_rect()])
	for i in rows.size():
		var r: Rect2 = (rows[i] as Control).get_global_rect()
		ck(pr.encloses(r), "row '%s' %s is inside the panel %s" % [_row_name(rows[i]), str(r), str(pr)])
		ck(view.encloses(r), "row '%s' is whole on screen" % _row_name(rows[i]))
		for o in others:
			ck(not r.intersects(o[1] as Rect2), "row '%s' overlaps %s" % [_row_name(rows[i]), o[0]])
		for j in range(i + 1, rows.size()):
			ck(not r.intersects((rows[j] as Control).get_global_rect()), "rows '%s' and '%s' overlap" % [_row_name(rows[i]), _row_name(rows[j])])
	_fin()
