extends "res://tests/test_adversarial.gd"

# Quinn: 0.3.2 item 8 (no hint said twice), written from game/specs/0.3.2-tests-and-quick-buy.md item 8 before the code.
# Spec: in the first zoom HintLabel is hidden while cells are left to uncap and shows only tr("zoom_all_uncapped") once none is left (with Back
# as today); CentrifugeLabel shows only the jar count; the bubble keeps hint_uncap and hint_crank. Numbers come from the config and the scene.


## A zoom opened in English at the phone's size with show_hint `hint`: {m, p, tr} or {}.
func _zh_launch(hint: bool) -> Dictionary:
	_set_cfg("show_hint", hint)
	TranslationServer.set_locale("en")
	_portrait()
	_hi_cache.clear()
	return await _zoom_open_main()


## 0.3.3 item 21 diagnostic: one DIAG line with the bubble's state, step, _covered(), welcome_active(), the fork's is_wanted()/disabled and main.zoom/resume_pending.
func _zh_diag(m: Node, tag: String) -> String:
	var hb: Node = _hi_n("HintBubble")
	var fk: Node = _hi_n("ForkIcon")
	var s: String = "DIAG %s: HintBubble state=%s step=%s covered=%s welcome_active=%s | ForkIcon wanted=%s disabled=%s visible=%s | main.zoom=%s resume_pending=%s" % [
		tag,
		str(hb.get("state")) if hb != null else "n/a", str(hb.get("step")) if hb != null else "n/a",
		str(hb.call("_covered")) if hb != null and hb.has_method("_covered") else "n/a",
		str(m.call("welcome_active")) if m != null and m.has_method("welcome_active") else "n/a",
		str(fk.call("is_wanted")) if fk != null and fk.has_method("is_wanted") else "n/a",
		str(fk.get("disabled")) if fk != null else "n/a", str((fk as CanvasItem).is_visible_in_tree()) if fk is CanvasItem else "n/a",
		str(m.get("zoom")) if m != null else "n/a", str(m.get("resume_pending")) if m != null else "n/a"]
	print(s)
	return s


## Names of the drawn Controls that draw over `c`'s centre (a dim, a sheet, an overlay): "seen" only when none.
func _zh_covers(c: Control) -> Array:
	var out: Array = []
	var all: Array = root.find_children("*", "CanvasItem", true, false)
	var idx: Dictionary = {}
	for i in all.size():
		idx[all[i]] = i
	var kb: Array = _hi_order(c, idx)
	var at: Vector2 = c.get_global_rect().get_center()
	for n in all:
		var o: Control = n as Control
		if o == null or o == c or o.is_ancestor_of(c) or c.is_ancestor_of(o) or not o.is_visible_in_tree() or o.modulate.a < 0.05:
			continue
		if o is ColorRect and (o as ColorRect).color.a < 0.05:
			continue
		if not (o is Panel or o is PanelContainer or o is ColorRect or o is TextureRect or o is BaseButton):
			continue
		if o.get_global_rect().has_point(at) and _hi_over(_hi_order(o, idx), kb):
			out.append(String(o.name))
	return out


## One zoom: HintLabel hidden at the start and while any cell is Capped, shown with zoom_all_uncapped (seen, for close_delay_seconds) once none is,
## hidden again when the zoom ended. `label` names the step in every assert.
func _zh_zoom_run(m: Node, p: Dictionary, tr: Dictionary, label: String) -> void:
	var hive: Node = p["Hive"]
	var hl: Label = p["HintLabel"]
	ck(not _shown(hl), "%s step start: HintLabel is hidden while cells are left to uncap" % label)
	var st: Dictionary = {"bad": [], "first": -1, "last": -1, "covers": [], "text": ""}
	var want: String = TranslationServer.translate("zoom_all_uncapped")
	var cb: Callable = func() -> void:
		var cap: int = fi.capped_total(hive, _frames_n())
		if not hl.is_visible_in_tree():
			return
		if cap > 0:
			(st["bad"] as Array).append("shown with %d Capped cells left (text '%s')" % [cap, hl.text])
		elif hl.text != want:
			(st["bad"] as Array).append("shown after the last cell with '%s', not zoom_all_uncapped" % hl.text)
		else:
			if int(st["first"]) < 0:
				st["first"] = _gms()
				st["covers"] = _zh_covers(hl)
			st["last"] = _gms()
	process_frame.connect(cb)
	var done: bool = await _uncap_all(m, p, tr)
	ck(done, "%s step uncap every cell: real drags left no Capped cell" % label)
	await _until(func() -> bool: return int(m.get("zoom")) == 0, float(cv("close_delay_seconds")) + _zoom_settle() + 6.0)
	await _frames(3)
	process_frame.disconnect(cb)
	eq(st["bad"], [], "%s: HintLabel never shows while a cell is left to uncap, and shows only zoom_all_uncapped after" % label)
	ck(int(st["first"]) >= 0, "%s step last cell: HintLabel shows zoom_all_uncapped once none is left" % label)
	eq(st["covers"], [], "%s: HintLabel is seen, nothing drawn over it when it shows" % label)
	var shown_s: float = float(int(st["last"]) - int(st["first"])) / 1000.0
	ck(int(st["first"]) >= 0 and shown_s >= float(cv("close_delay_seconds")) - 0.25, "%s: zoom_all_uncapped stays for its full close_delay_seconds (%.2f of %.2f s)" % [label, shown_s, float(cv("close_delay_seconds"))])
	ck(not _shown(hl), "%s step zoom ended: HintLabel is hidden again" % label)


## T8.1: the first zoom's HintLabel. Start (hidden), leave by Back mid-way and come back (hidden again), uncap all (zoom_all_uncapped), twice.
# goal T8.1
func t_zoom_hintlabel_hidden_while_capped_shows_all_uncapped_twice() -> void:
	for hint in [false, true]:
		var z: Dictionary = await _zh_launch(hint)
		if z.is_empty():
			_fin()
			return
		var m: Node = z["m"]
		var p: Dictionary = z["p"]
		var tr: Dictionary = z["tr"]
		var L: String = "show_hint %s" % str(hint)
		ck(_shown(p["BackButton"]), "%s step start: Back shows as today" % L)
		ck(not _shown(p["HintLabel"]), "%s step start: HintLabel is hidden at the zoom's start" % L)
		# leave mid-way by Back, then come back
		await fi.tap_at((p["BackButton"] as Control).get_global_rect().get_center())
		await _until(func() -> bool: return _zoom_closed(m), float(cv("zoom_seconds")) + _zoom_settle() + 8.0)
		# the camera and the fork's anchor settle after the zoom ends (as _open_zoom waits after Back from the second stop)
		await _wait(_zoom_settle() + float(cv("zoom_seconds")) + float(cv("camera_pan_seconds")))
		ck(not _shown(p["HintLabel"]), "%s step Back: HintLabel is hidden on the farm view" % L)
		var raised: bool = await _open_zoom(m, p, tr)
		ck(raised, "%s step come back: the fork opens the zoom again | %s" % [L, _zh_diag(m, "%s after Back" % L)])
		ck(not _shown(p["HintLabel"]), "%s step come back: HintLabel is hidden again at the second start" % L)
		await _zh_zoom_run(m, p, tr, L)
		_cleanup_main(m)
		_hi_cache.clear()
	_fin()


## T8.1: CentrifugeLabel reads only the jar count while cranking, before and after the first turn; the bubble keeps hint_uncap and hint_crank
## with show_hint on (and shows no step with it off). Twice: show_hint off, then on.
# goal T8.1
func t_crank_label_reads_only_jar_count_bubble_keeps_hint_uncap_and_hint_crank_twice() -> void:
	for hint in [false, true]:
		var L: String = "show_hint %s" % str(hint)
		var z: Dictionary = await _zh_launch(hint)
		if z.is_empty():
			_fin()
			return
		if hint:
			var got: bool = await _hi_wait_key("hint_uncap", 12.0)
			ck(got, "%s step first zoom: the bubble shows hint_uncap (key '%s') | %s" % [L, _hi_key(), _zh_diag(z["m"], "%s first zoom" % L)])
		else:
			eq(_hi_key(), "", "%s step first zoom: no bubble with show_hint off" % L)
		# the first zoom's main is freed before the seeded one, else its bubble (hint_uncap) is the one _hi_key reads (as t_hint_leaving_shows_step_that_fits_twice does)
		_cleanup_main(z["m"])
		_hi_cache.clear()
		var m: Node = await _mk_main()
		if m == null:
			_fin()
			return
		_hi_cache.clear()
		var s: Dictionary = await _seed_second_stop(m, true)
		if s.is_empty():
			_fin()
			return
		var p: Dictionary = _parts(m)
		var cen: Node = p["Centrifuge"]
		await _frames(3)
		eq(cen.get("state"), _st(cen, "CRANKING"), "%s step second stop: the crank is waiting for its first turn" % L)
		var lab: Label = _nn(m, "CentrifugeLabel") as Label
		var jars: String = TranslationServer.translate("farm_honey") % [floori(float(cen.get("jars_extracted")) + 1.0e-6), floori(float(cen.get("jars_total")) + 1.0e-6)]
		ck(lab != null and lab.is_visible_in_tree(), "%s step before the first turn: CentrifugeLabel shows" % L)
		eq(lab.text, jars, "%s step before the first turn: CentrifugeLabel reads only the jar count" % L)
		ck(not lab.text.contains("\n") and lab.get_line_count() == 1, "%s step before the first turn: no second line (%d lines)" % [L, lab.get_line_count()])
		eq(_hi_key(), "hint_crank" if hint else "", "%s step before the first turn: the bubble %s" % [L, "shows hint_crank" if hint else "shows nothing"])
		await fi.tap_at(fi.free_spot(m))
		await _wait(_tap_gap())
		await _frames(3)
		ck(int(cen.get("turns_counted")) >= 1, "%s step first turn: a real tap counted a turn" % L)
		var jars2: String = TranslationServer.translate("farm_honey") % [floori(float(cen.get("jars_extracted")) + 1.0e-6), floori(float(cen.get("jars_total")) + 1.0e-6)]
		eq(lab.text, jars2, "%s step after the first turn: CentrifugeLabel reads only the jar count" % L)
		ck(not lab.text.contains("\n") and lab.get_line_count() == 1, "%s step after the first turn: no second line (%d lines)" % [L, lab.get_line_count()])
		_cleanup_main(m)
		_hi_cache.clear()
	_fin()
