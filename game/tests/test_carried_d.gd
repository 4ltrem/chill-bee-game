extends "res://tests/test_carried_c.gd"

# Quinn: 0.3.2 item 3 (the 0.3.1 test lines that never got a test), part D: T7.1 the Settings gear, the language switch, every label through tr(),
# the shared panel check and the victory waiting for panels. Written from game/specs/0.3.2-tests-and-quick-buy.md item 3 and the 0.3.1 spec's item 7 line,
# before the code, from node names only: SettingsButton, SettingsPanel, SettingsCloseButton, LangEnglishButton, LangFrenchButton, HabitatPill, SkipIcon,
# MoneyLabel, BeeCountLabel, PausedLabel, ShopPanel, ShopTitle, Tab<Name>, Row_<id>, JournalButton, JournalPanel, JournalCloseButton, PhaseToast, ToastLabel.
# Taps are real mouse events; texts come from content/ui-labels.md and the translation table; numbers from the config, the scene and ProjectSettings.
# Already covered by item 2 (not written twice): the gear opens the sheet, Close and the dim close it (T2.1); hidden under every sheet (T2.8); clear of the
# pill and the skip icon and hidden in both zooms (T2.9).


## The gear lies in the viewport's top-right, is at least 120 x 120, and clears the skip icon, the Habitat pill and the money.
# goal T3.6
func t_gear_top_right_at_least_120_clear_of_skip_pill_and_money() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var gear: Control = _nn(m, "SettingsButton") as Control
	var pill: Control = _nn(m, "HabitatPill") as Control
	var skip: Control = _nn(m, "SkipIcon") as Control
	var money: Control = _nn(m, "MoneyLabel") as Control
	if gear == null or pill == null or skip == null or money == null:
		_fin()
		return
	ck(_shown(gear) and _shown(pill) and _shown(skip) and _shown(money), "farm view: the gear, the pill, the skip icon and the money all show")
	var g: Rect2 = gear.get_global_rect()
	var vp: Rect2 = _cb_viewport()
	ck(g.size.x >= CI_MIN_TOUCH and g.size.y >= CI_MIN_TOUCH, "the gear's touch rect %s is at least %d x %d" % [str(g.size), int(CI_MIN_TOUCH), int(CI_MIN_TOUCH)])
	ck(vp.encloses(g), "the gear %s is whole on screen" % str(g))
	ck(g.get_center().x > vp.get_center().x, "the gear is in the right half (centre %s)" % str(g.get_center()))
	ck(vp.end.x - g.end.x < g.size.x, "the gear lies within one button width of the right edge")
	ck(g.position.y < g.size.y, "the gear's top lies within one button height of the top edge")
	for pair in [["HabitatPill", pill], ["SkipIcon", skip], ["MoneyLabel", money]]:
		ck(not g.intersects((pair[1] as Control).get_global_rect()), "the gear %s clears %s %s" % [str(g), pair[0], str((pair[1] as Control).get_global_rect())])
	_fin()


## French: a tap on Français switches the farm view's labels; with the Shop open the rows, title and tabs of each tab read French at once; a showing
## toast reads French at once; English switches all back. Twice. (The Shop sheet covers the gear, so inside the Shop the language is set as the
## toggle sets it, with the locale call; the real taps on the toggle are the farm-view step.)
# Set aside 2026-11-29 (designer): t_probe_, out of run_tests.gd, goal marker dropped; see game/specs/0.3.3-playtest-fixes.md item 20.
func t_probe_french_switch_updates_farm_labels_open_shop_rows_and_showing_toast_at_once_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var gear: Control = _nn(m, "SettingsButton") as Control
	var fr_btn: Control = _nn(m, "LangFrenchButton") as Control
	var en_btn: Control = _nn(m, "LangEnglishButton") as Control
	var close: Control = _nn(m, "SettingsCloseButton") as Control
	var bees: Label = _nn(m, "BeeCountLabel") as Label
	var paused: Label = _nn(m, "PausedLabel") as Label
	if gear == null or fr_btn == null or en_btn == null or close == null or bees == null or paused == null:
		_fin()
		return
	ck(_cb_tr("toast_patch_planted", "en") != _cb_tr("toast_patch_planted", "fr"), "self-check: the patch toast reads differently in the two languages")
	var e: Node = _eco()
	for run in [1, 2]:
		var L: String = "run %d" % run
		# farm view: real taps on the toggle
		await _pt_tap(gear)
		await _pt_tap(fr_btn)
		ck(_cb_reads(bees.text, "farm_bees", "fr") and not _cb_reads(bees.text, "farm_bees", "en"), "%s step Français: BeeCountLabel reads French (got '%s')" % [L, bees.text])
		eq(paused.text, _cb_tr("farm_hive_full", "fr"), "%s step Français: PausedLabel reads French" % L)
		await _pt_tap(en_btn)
		ck(_cb_reads(bees.text, "farm_bees", "en"), "%s step English: BeeCountLabel reads English (got '%s')" % [L, bees.text])
		eq(paused.text, _cb_tr("farm_hive_full", "en"), "%s step English: PausedLabel reads English" % L)
		await _pt_tap(close)
		# the open Shop: every tab's rows, the title and the tabs
		ck(await _pt_open_shop(m), "%s step Shop: a real tap on ShopButton opens the sheet" % L)
		for lang in ["fr", "en"]:
			_pt_lang(lang)
			await _frames(2)
			var title: Label = _nn(m, "ShopTitle") as Label
			if title != null:
				eq(title.text, _cb_tr("shop_title", lang), "%s step Shop %s: the title reads %s" % [L, lang, lang])
			for tab in CB_TAB_ROWS:
				await _pt_tab(m, String(tab))
				var tb: Button = _nn(m, "Tab" + String(tab)) as Button
				if tb != null:
					eq(tb.text, _cb_tr("shop_tab_" + String(tab).to_lower(), lang), "%s step Shop %s: tab %s reads %s" % [L, lang, tab, lang])
				for row_name in CB_TAB_ROWS[tab]:
					ck(_cb_row_reads(m, String(row_name), String(CB_ROW_KEYS[row_name]), lang), "%s step Shop %s: %s reads its %s name" % [L, lang, row_name, lang])
		await _pt_close_shop(m)
		# a showing toast
		_cb_rich()
		e.call("buy", "plant_patch")
		var en_toast: String = _cb_tr("toast_patch_planted", "en")
		ck(await _until(func() -> bool: return _cb_toast_text(m) == en_toast, 3.0), "%s step toast: the patch toast shows in English (got '%s')" % [L, _cb_toast_text(m)])
		_pt_lang("fr")
		await _frames(2)
		eq(_cb_toast_text(m), _cb_tr("toast_patch_planted", "fr"), "%s step toast Français: the showing toast reads French at once" % L)
		_pt_lang("en")
		await _frames(2)
		eq(_cb_toast_text(m), en_toast, "%s step toast English: the showing toast reads English again" % L)
		ck(await _until(func() -> bool: return _cb_toast_text(m) == "", float(cv("toast_seconds")) + 3.0), "%s step toast: the toast ends" % L)
	e.call("reset")
	_fin()


## No label listed in content/ui-labels.md reads its English text in French (each goes through tr()): scanned on the farm view, the Journal panel, the
## Settings sheet and every Shop tab; the table equals the approved rows; the language names read "English" and "Français" in both languages. Twice.
# Set aside 2026-11-29 (designer): t_probe_, out of run_tests.gd, goal marker dropped; see game/specs/0.3.3-playtest-fixes.md item 20.
func t_probe_no_listed_label_reads_english_in_french_language_names_untranslated_twice() -> void:
	_set_dev_mode(true)
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var rows: Dictionary = _cb_ui_rows()
	ck(rows.size() > 0, "content/ui-labels.md yields its translation rows (%d)" % rows.size())
	for key in rows:
		eq(_cb_tr(String(key), "en"), String(rows[key]["en"]), "the table's English for %s is the approved text" % key)
		eq(_cb_tr(String(key), "fr"), String(rows[key]["fr"]), "the table's French for %s is the approved text" % key)
	for lang in ["en", "fr"]:
		eq(_cb_tr("settings_lang_en", lang), "English", "settings_lang_en is never translated (%s)" % lang)
		eq(_cb_tr("settings_lang_fr", lang), "Français", "settings_lang_fr is never translated (%s)" % lang)
	var gear: Control = _nn(m, "SettingsButton") as Control
	var jbtn: Control = _nn(m, "JournalButton") as Control
	var jclose: Control = _nn(m, "JournalCloseButton") as Control
	var sclose: Control = _nn(m, "SettingsCloseButton") as Control
	var en_btn: Button = _nn(m, "LangEnglishButton") as Button
	var fr_btn: Button = _nn(m, "LangFrenchButton") as Button
	var unlock: Button = _cb_dev_button(m, "Unlock Journal")
	if gear == null or jbtn == null or jclose == null or sclose == null or en_btn == null or fr_btn == null or unlock == null:
		_fin()
		return
	for run in [1, 2]:
		var L: String = "run %d" % run
		_pt_lang("fr")
		await _frames(3)
		await _cc_press(unlock)
		eq(_cb_english_in_french(m, rows), [], "%s step farm view: no listed label reads English in French" % L)
		ck(_shown(jbtn), "%s step Journal: the icon shows" % L)
		await _pt_tap(jbtn)
		eq(_cb_english_in_french(m, rows), [], "%s step Journal panel: no listed label reads English in French" % L)
		await _pt_tap(jclose)
		await _pt_tap(gear)
		eq(_cb_english_in_french(m, rows), [], "%s step Settings sheet: no listed label reads English in French" % L)
		eq(en_btn.text, "English", "%s step Settings: the English toggle keeps its name in French" % L)
		eq(fr_btn.text, "Français", "%s step Settings: the French toggle keeps its name in French" % L)
		await _pt_tap(sclose)
		ck(await _pt_open_shop(m), "%s step Shop: a real tap on ShopButton opens the sheet" % L)
		for tab in CB_TAB_ROWS:
			await _pt_tab(m, String(tab))
			eq(_cb_english_in_french(m, rows), [], "%s step Shop tab %s: no listed label reads English in French" % [L, tab])
		for tab in CB_EMPTY_TABS:
			await _pt_tab(m, String(tab))
			eq(_cb_english_in_french(m, rows), [], "%s step Shop tab %s: no listed label reads English in French" % [L, tab])
		await _pt_close_shop(m)
		_pt_lang("en")
		await _frames(3)
		eq(en_btn.text, "English", "%s step English: the English toggle keeps its name" % L)
		eq(fr_btn.text, "Français", "%s step English: the French toggle keeps its name" % L)
		_eco().call("reset")
		await _frames(3)
	_fin()


## The shared `_check_panel` on the Settings and Journal panels: open from the button, toasts wait and the hint hides while it is open, Close closes it,
## open again (the helper runs two rounds). The Journal icon is unlocked with the Dev button; the economy is reset between the panels.
# Set aside 2026-11-29 (designer): t_probe_, out of run_tests.gd, goal marker dropped; see game/specs/0.3.3-playtest-fixes.md item 20.
func t_probe_check_panel_settings_and_journal_toast_waits_hint_hides_close_reopen() -> void:
	_set_dev_mode(true)
	var m: Node = await _hi_launch()
	if m == null:
		_fin()
		return
	var unlock: Button = _cb_dev_button(m, "Unlock Journal")
	if unlock == null:
		ck(false, "the Dev panel has an 'Unlock Journal' button")
		_fin()
		return
	_full_hive_frozen(_nn(m, "Hive"))
	await _check_panel(m, "SettingsButton", "SettingsPanel")
	_eco().call("reset")
	await _frames(3)
	await _cc_press(unlock)
	await _check_panel(m, "JournalButton", "JournalPanel")
	_eco().call("reset")
	_fin()


## With the Journal or the Settings panel open at thriving the victory waits; it shows after the panel closes. Twice per panel.
# goal T3.6
func t_victory_waits_for_journal_and_settings_panel_then_shows_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	for run in [1, 2]:
		await _cb_victory_waits(m, "SettingsButton", "SettingsPanel")
		await _cb_victory_waits(m, "JournalButton", "JournalPanel")
	_fin()
