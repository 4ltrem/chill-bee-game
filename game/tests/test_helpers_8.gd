extends "res://tests/test_carried_d.gd"

# Quinn: shared steps of the 0.3.2 item 6 tests (quick-buy bar), written from game/specs/0.3.2-tests-and-quick-buy.md item 6 before the code.
# Node names from the spec: QuickBuy (the bar under FarmUI), QuickBuyButton; no QuickBuyPrice. The name label is not named by the spec: the first Label under QuickBuy.
# Expected rows, prices and unlocks come from the config and the Shop's rows (the eight, in Shop order); taps are real mouse events.

const QB_IDS: Array[String] = ["swarm", "flight", "heated_fork", "long_fork", "gearing", "motor", "auto_scraper", "spigot_flow", "faster_delivery", "deep_frame", "overflow_storage", "auto_sell", "artisanal", "plant_patch"]   # spec 0.4 item 9: "an `overflow_storage` row ... sits in the Hive tab (Shop only)", placed after deep_frame (UPGRADE_IDS order assumed); spec 0.4 item 7: artisanal after Auto-Sell; Shop order (0.3.1 item 3 Tree map); spec 0.4 item 5: deep_frame sits in the Hive tab after faster_delivery


## The farm view at 720 x 1280 in `lang` with shop_layout 1 and bottom_slot 1 (the config is set before the scene is made; _cleanup restores it).
func _qb_farm(lang: String = "en", over: Dictionary = {}) -> Node:
	_portrait()
	_pt_lang(lang)
	_set_cfg("shop_layout", 1)
	_set_cfg("bottom_slot", 1)
	for k in over:
		_set_cfg(k, over[k])   # e.g. {"bottom_slot": 0}, {"show_welcome": true}
	return await _mk_main()


func _qb_max(id: String) -> int:
	return int(cv("patch_slots")) if id == "plant_patch" else _shop_max(id)


## The Shop's next price of a row from the config: base x growth^level, floored.
func _qb_cost(id: String) -> int:
	var lvl: int = int(_eco().call("level", id))
	if id == "plant_patch":
		return floori(float(cv("patch_base_cost")) * pow(float(cv("patch_cost_growth")), float(lvl)))
	return _shop_expect_cost(id, lvl)


## Unlocked and not at its max (Auto-Sell opens at auto_sell_unlock_delivery_level of Faster Delivery).
func _qb_open(id: String) -> bool:
	var e: Node = _eco()
	if int(e.call("level", id)) >= _qb_max(id):
		return false
	if id == "long_fork" and int(e.call("level", "heated_fork")) < int(cv("long_fork_unlock_heated_level")):
		return false   # spec 0.4 item 1: "locked until Heated Fork reaches `long_fork_unlock_heated_level` 3"
	if id == "auto_scraper" and int(e.call("level", "long_fork")) < 1:
		return false   # spec 0.4 item 3: "locked until the Long Fork is owned"
	return not (id == "auto_sell" and int(e.call("level", "faster_delivery")) < int(cv("auto_sell_unlock_delivery_level")))


## The spec's next upgrade: lowest price among the open rows, a tie to the earlier row in Shop order; "" when none is left.
func _qb_next() -> String:
	var best: String = ""
	for id in QB_IDS:
		if _qb_open(id) and (best == "" or _qb_cost(id) < _qb_cost(best)):
			best = id
	return best


func _qb_money(v: int) -> void:
	var e: Node = _eco()
	e.set("money", v)
	e.emit_signal("money_changed", v)


func _qb_bar(m: Node) -> Control:
	return m.find_child("QuickBuy", true, false) as Control


func _qb_btn(m: Node) -> Button:
	return m.find_child("QuickBuyButton", true, false) as Button


func _qb_shown(m: Node) -> bool:
	var b: Control = _qb_bar(m)
	var k: Control = _qb_btn(m)
	return b != null and k != null and b.is_visible_in_tree() and k.is_visible_in_tree()


## 0.3.5 play-test: the short one-line effect the bar shows for `id` (ShopUI.quick_note_text, called through the script: it compiles before the Economy autoload).
func _qb_quick_note(id: String) -> String:
	return str((load("res://scripts/shop_ui.gd") as GDScript).call("quick_note_text", id))


## The bar's name label: the first visible Label under QuickBuy (the spec names no node for it).
func _qb_name(m: Node) -> Label:
	var b: Control = _qb_bar(m)
	if b == null:
		return null
	for l in b.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			return l as Label
	return null


## What is wrong with the bar now, [] when it matches the spec: next row, its effect note and level (as the row's RowNote and LevelLabel), its price on the button (as the Shop row's Buy), no price node.
func _qb_problems(m: Node, lang: String) -> Array:
	var out: Array = []
	var bar: Control = _qb_bar(m)
	var btn: Button = _qb_btn(m)
	if bar == null or btn == null:
		return ["QuickBuy or QuickBuyButton is missing in the scene"]
	var n: String = _qb_next()
	if n == "":
		return ["the bar shows although no row is left"] if _qb_shown(m) else []
	if not _qb_shown(m):
		return ["the bar is hidden although '%s' is the next upgrade" % n]
	# 0.3.3 item 18 (replaces the old "name label carries the row's name" check): "QuickBuyName ... shows that upgrade's effect: the same text as its Shop row's RowNote"
	# and "it also shows the upgrade's level as its Shop row's LevelLabel does (same text)"; so each bar Label is compared with the row's own label text.
	var nrow: Node = m.find_child("Row_" + n, true, false)
	var texts: Array = []
	for l in bar.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			texts.append((l as Label).text)
	var note: Label = nrow.find_child("RowNote", true, false) as Label if nrow != null else null
	var lvl: Label = nrow.find_child("LevelLabel", true, false) as Label if nrow != null else null
	if note == null or lvl == null:
		out.append("the Shop row Row_%s has no RowNote or LevelLabel to compare the bar with" % n)
	else:
		var quick: String = _qb_quick_note(n)   # 0.3.5 play-test: the bar shows the short quick_note, not the row's RowNote
		if not texts.has(quick):
			out.append("no bar label shows the quick note '%s' (%s) for next=%s; labels: %s" % [quick, lang, n, str(texts)])
		if not texts.has(lvl.text):
			out.append("no bar label shows the Shop row's LevelLabel '%s' for next=%s; labels: %s" % [lvl.text, n, str(texts)])
	if _cb_digits(btn.text) != _qb_cost(n):
		out.append("button text '%s' is not the price %d of %s" % [btn.text, _qb_cost(n), n])
	var row: Node = m.find_child("Row_" + n, true, false)
	var rb: Button = _row_buy(row) if row != null else null
	if rb != null and rb.text != btn.text:
		out.append("button text '%s' differs from the Shop row's Buy text '%s'" % [btn.text, rb.text])
	if m.find_child("QuickBuyPrice", true, false) != null:
		out.append("a QuickBuyPrice node exists (T6.2: the Buy button's text is the price)")
	return out


## What is wrong with the rect `r` against the named controls: one that does not show (its clearance is unmeasured) or that `r` touches.
func _qb_clear_problems(r: Rect2, names: Array, m: Node) -> Array:
	var out: Array = []
	for nm in names:
		var c: Control = m.find_child(nm, true, false) as Control
		if c == null or not c.is_visible_in_tree():
			out.append("%s does not show, so its clearance is unmeasured" % nm)
		elif r.intersects(c.get_global_rect()):
			out.append("the bar %s touches %s %s" % [str(r), nm, str(c.get_global_rect())])
	return out


## Every anchor showing on the farm view (Harvest, Spin, Sell): a full frozen hive, a full bucket, a full truck.
func _qb_all_anchors(m: Node) -> void:
	var p: Dictionary = _parts(m)
	if p.is_empty():
		return
	_full_hive_frozen(p["Hive"])
	_pt_full_bucket(p)
	for i in int(cv("truck_capacity_jars")):
		(p["Truck"] as Node).call("receive_jar")
	await _frames(8)
