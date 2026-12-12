extends "res://tests/test_carried_a.gd"

# Quinn: 0.3.2 item 3 (the 0.3.1 test lines that never got a test), part B: T3.1 the Shop sheet with tabs.
# Written from game/specs/0.3.2-tests-and-quick-buy.md item 3 and 0.3.1 item 3 ("Tree map" rows by tab), before the code, from node names only:
# ShopButton, ShopPanel, ShopHeader, ShopTitle, ShopMoney, ShopCloseButton, ShopTabs, Tab<Name>, ShopRows, Row_<id>, ComingSoonLabel.
# Taps are real mouse events; numbers come from the config, the scene and ProjectSettings. Shared steps: test_helpers_7.gd (CB_TAB_ROWS, _cb_row_names).

const CB_HEADER_NODES: Array[String] = ["ShopHeader", "ShopTitle", "ShopMoney", "ShopCloseButton", "ShopTabs"]


## The selected tab shows exactly `rows` (node names, in order), or for Research / Refinery only the Coming soon line.
func _cb_tab_problems(m: Node, key: String) -> Array:
	var out: Array = []
	var soon: Label = m.find_child("ComingSoonLabel", true, false) as Label
	if CB_TAB_ROWS.has(key):
		var got: Array = _cb_row_names(m)
		if got != CB_TAB_ROWS[key]:
			out.append("tab %s rows %s, want %s" % [key, str(got), str(CB_TAB_ROWS[key])])
		if soon != null and soon.is_visible_in_tree():
			out.append("tab %s shows the Coming soon line" % key)
	else:
		if not _cb_row_names(m).is_empty():
			out.append("tab %s shows rows %s" % [key, str(_cb_row_names(m))])
		if soon == null or not soon.is_visible_in_tree():
			out.append("tab %s shows no Coming soon line (diag: label %s, visible %s, in tree %s, rows %s)" % [key, str(soon != null), str(soon != null and soon.visible), str(soon != null and soon.is_visible_in_tree()), str(_cb_row_names(m))])
		elif soon.text != TranslationServer.translate("shop_coming_soon"):
			out.append("tab %s Coming soon line reads '%s'" % [key, soon.text])
	return out


## Each tab holds exactly its rows in order; Research and Refinery only "Coming soon"; the Shop opens on Bees the first time and reopens on the last tab. Twice.
# goal T3.3
func t_shop_tabs_hold_their_rows_coming_soon_reopens_on_last_tab_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	for run in [1, 2]:
		var L: String = "run %d" % run
		e.call("reset")
		await _frames(3)
		_cb_rich()
		ck(await _pt_open_shop(m), "%s step open: the Shop opens" % L)
		if run == 1:
			eq(_cb_tab_problems(m, "Bees"), [], "%s step first open: the Shop opens on Bees" % L)
		for key in PT_TAB_KEYS:
			await _pt_tab(m, key)
			eq(_cb_tab_problems(m, key), [], "%s step tab %s: it holds exactly its rows" % [L, key])
		for key in PT_TAB_KEYS:
			await _pt_tab(m, key)
			await _pt_close_shop(m)
			ck(not _tl_sheet_open(), "%s step close on %s: the sheet closes" % [L, key])
			ck(await _pt_open_shop(m), "%s step reopen after %s: the Shop opens" % [L, key])
			eq(_cb_tab_problems(m, key), [], "%s step reopen: the Shop is back on the last tab (%s)" % [L, key])
		await _pt_close_shop(m)
	e.call("reset")
	_fin()


## The header money follows a purchase (a real tap on Buy), twice in a row.
# goal T3.3
func t_shop_header_money_follows_purchase_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	e.call("reset")
	await _frames(3)
	var price: int = _shop_expect_cost("swarm", 0)
	var cash: int = price * 20
	e.set("money", cash)
	e.emit_signal("money_changed", cash)
	ck(await _pt_open_shop(m), "step open: the Shop opens")
	await _pt_tab(m, "Bees")
	var lab: Label = m.find_child("ShopMoney", true, false) as Label
	var row: Control = m.find_child("Row_swarm", true, false) as Control
	if lab == null or row == null or _row_buy(row) == null:
		ck(false, "step find: ShopMoney, Row_swarm and its Buy exist")
		_fin()
		return
	eq(_cb_digits(lab.text), cash, "step open: the header shows the money")
	for run in [1, 2]:
		var L: String = "buy %d" % run
		var before: int = int(e.get("money"))
		var level0: int = int(e.call("level", "swarm"))
		await _pt_tap(_row_buy(row))
		ck(int(e.call("level", "swarm")) == level0 + 1, "%s step buy: a real tap on Buy bought a level" % L)
		ck(int(e.get("money")) < before, "%s step buy: money went down" % L)
		eq(_cb_digits(lab.text), int(e.get("money")), "%s step header: the header money follows the purchase" % L)
	await _pt_close_shop(m)
	e.call("reset")
	_fin()


## At the project's portrait size no row overlaps another and every row of the selected tab, the header and the tabs are on screen (every tab).
# goal T3.3
func t_shop_sheet_rows_header_tabs_on_screen_no_overlap_every_tab() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	e.call("reset")
	await _frames(3)
	e.call("set_level", "faster_delivery", _shop_unlock_level())   # Auto-Sell unlocked: the Hive tab at its tallest
	_cb_rich()
	ck(await _pt_open_shop(m), "step open: the Shop opens")
	var view: Rect2 = _cb_viewport()
	var fixed: Array = []
	for nm in CB_HEADER_NODES:
		var c: Control = m.find_child(nm, true, false) as Control
		ck(c != null and c.is_visible_in_tree(), "step open: %s shows" % nm)
		if c != null:
			fixed.append([nm, c.get_global_rect()])
			# spec 0.4 item 13: "The tab row keeps its ScrollContainer (12/6), so seven tab names may scroll sideways": ShopTabs may be wider than the screen if its scrolling row is whole
			var holder: ScrollContainer = c.get_parent() as ScrollContainer if nm == "ShopTabs" else null
			if holder == null and nm == "ShopTabs":
				holder = c.get_parent().get_parent() as ScrollContainer
			ck(view.encloses(c.get_global_rect()) or (holder != null and view.encloses(holder.get_global_rect())), "step open: %s %s is whole on screen %s, or its scrolling row is" % [nm, str(c.get_global_rect()), str(view)])
	for key in PT_TAB_KEYS:
		var t: Control = m.find_child("Tab" + key, true, false) as Control
		var tabs_scroll: ScrollContainer = t.get_parent().get_parent() as ScrollContainer if t != null else null   # final UI polish 12/6: a tab row too wide scrolls sideways
		ck(t != null and t.is_visible_in_tree() and (view.encloses(t.get_global_rect()) or (tabs_scroll != null and view.encloses(tabs_scroll.get_global_rect()))), "step open: Tab%s is whole on screen, or its scrolling row is" % key)
	for key in PT_TAB_KEYS:
		await _pt_tab(m, key)
		var items: Array = []
		if CB_TAB_ROWS.has(key):
			for rn in CB_TAB_ROWS[key]:
				var r: Control = m.find_child(rn, true, false) as Control
				ck(r != null and r.is_visible_in_tree(), "tab %s: %s shows" % [key, rn])
				if r != null:
					items.append([rn, r.get_global_rect()])
		else:
			var soon: Control = m.find_child("ComingSoonLabel", true, false) as Control
			ck(soon != null and soon.is_visible_in_tree(), "tab %s: ComingSoonLabel shows" % key)
			if soon != null:
				items.append(["ComingSoonLabel", soon.get_global_rect()])
		for i in items.size():
			var rows_scroll: ScrollContainer = m.find_child("ShopRowsScroll", true, false) as ScrollContainer   # contract: optional (final UI polish 12/6: rows that do not fit scroll down)
			var scrolls: bool = rows_scroll != null and view.encloses(rows_scroll.get_global_rect())
			ck(view.encloses(items[i][1]) or scrolls, "tab %s: %s %s is whole on screen, or reachable by scrolling" % [key, items[i][0], str(items[i][1])])
			for f in fixed:
				if f[0] != "ShopTabs" and f[0] != "ShopHeader":
					continue
				ck(not (items[i][1] as Rect2).intersects(f[1] as Rect2), "tab %s: %s overlaps %s" % [key, items[i][0], f[0]])
			for j in range(i + 1, items.size()):
				ck(not (items[i][1] as Rect2).intersects(items[j][1] as Rect2), "tab %s: %s and %s overlap" % [key, items[i][0], items[j][0]])
	await _pt_close_shop(m)
	e.call("reset")
	_fin()


## A real tap on the dim strip above the sheet closes the Shop (it opens again after); twice.
# goal T3.3
func t_shop_tap_on_dim_strip_above_sheet_closes_it_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	e.call("reset")
	await _frames(3)
	for run in [1, 2]:
		var L: String = "run %d" % run
		ck(await _pt_open_shop(m), "%s step open: the Shop opens" % L)
		var head: Control = m.find_child("ShopHeader", true, false) as Control
		if head == null:
			ck(false, "%s step open: ShopHeader exists" % L)
			_fin()
			return
		var top: float = head.get_global_rect().position.y
		ck(top > 0.0, "%s step strip: the sheet starts below the top of the screen (%.0f)" % [L, top])
		var at: Vector2 = Vector2(_cb_viewport().size.x * 0.5, top * 0.5)
		await fi.tap_at(at)
		await _frames(3)
		ck(not _tl_sheet_open(), "%s step strip: a real tap at %s on the dim strip closes the Shop" % [L, str(at)])
		var sb: Control = _nn(m, "ShopButton") as Control
		ck(sb != null and sb.is_visible_in_tree(), "%s step back: the farm view shows the ShopButton again" % L)
	e.call("reset")
	_fin()


## shop_layout = 0: the compact panel still lists all eight rows (Tree map order) and has no tabs.
# goal T3.3
func t_shop_compact_layout_lists_all_eight_rows_no_tabs() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var e: Node = _eco()
	e.call("reset")
	await _frames(3)
	e.call("set_level", "faster_delivery", _shop_unlock_level())
	_set_cfg("shop_layout", 0)
	await _frames(4)
	await _shop_open(m)
	# The compact list is one list in the Economy's upgrade order (spec 0.3.1 item 3 Tree map; 0.4 item 5 puts deep_frame after faster_delivery), not the tab order,
	# which spec 0.4 item 13 regrouped into Hive / Machines / Sales. Read the order from the economy's own constant.
	var order: Array = _eco().get_script().get_script_constant_map()["UPGRADE_IDS"]
	var want: Array = []
	for id in order:
		for key in CB_TAB_ROWS.keys():
			if ("Row_" + String(id)) in (CB_TAB_ROWS[key] as Array):
				want.append("Row_" + String(id))
	eq(_cb_row_names(m), want, "shop_layout 0: the compact panel lists all its rows in the Economy's upgrade order (diag: got %s)" % str(_cb_row_names(m)))
	for key in PT_TAB_KEYS:
		var t: Control = m.find_child("Tab" + key, true, false) as Control
		ck(t == null or not t.is_visible_in_tree(), "shop_layout 0: no Tab%s shows" % key)
	e.call("reset")
	_fin()
