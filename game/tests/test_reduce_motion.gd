extends "res://tests/test_flower_sway.gd"

# Quinn: 0.3.5 item 2 (Reduce motion switch), written from game/specs/0.3.5-juice-pass.md, contract line T2.1.
# Spec names used: key settings_reduce_motion (EN "Reduce motion", FR "Réduire les animations"), Juice.reduce_motion, Juice.played / live_particles(),
# config cell_pop_seconds / uncap_particle_lifetime / money_countup_seconds / sale_coin_count. The scratch settings file is JC_SETTINGS_PATH (test_helpers_13.gd).
# Node names (not in the spec, see the report's open questions): MotionSwitch, SettingsPanel, MoneyLabel. Every tap is a real mouse event.

const RM_KEY: String = "settings_reduce_motion"
const RM_FRENCH: String = "Réduire les animations"


# goal T2.1
## An uncap with Reduce motion off plays a burst, spawns live particles and pops the cell; with Reduce motion on the cell still pops
## but no burst id is played and no particle is ever alive. Two full runs on one farm.
func t_reduce_motion_uncap_keeps_cell_pop_but_no_flake_or_droplet_burst_twice() -> void:
	var m: Node = await _jc_main(true)
	if m == null:
		_fin()
		return
	var ui: Node = _jc_ui()
	var ids: Array[String] = _jc_burst_ids()
	ck(ui != null and not ids.is_empty(), "step open: the settings node and the burst presets exist")
	if ui == null or ids.is_empty():
		_fin()
		return
	for run in [1, 2]:
		for reduce in [false, true]:
			var L: String = "run %d reduce %s" % [run, "on" if reduce else "off"]
			await _jc_set_reduce(ui, reduce)
			var j: Node = _nn(m, "Juice")
			eq(bool(j.get("reduce_motion")), reduce, "%s step switch: Juice.reduce_motion follows the setting" % L)
			var r: Dictionary = await _jc_uncap_pass(m)
			ck(bool(r["ok"]), "%s step scrape: one frame scraped through real input" % L)
			ck(float(r["pop"]) > 1.0 + 0.01, "%s step scrape: a cell popped (largest scale ratio %.3f)" % [L, float(r["pop"])])
			var burst_played: bool = false
			for id in r["played"]:
				burst_played = burst_played or ids.has(str(id))
			if reduce:
				ck(not burst_played, "%s step scrape: no burst id played (%s)" % [L, str(r["played"])])
				eq(int(r["peak_live"]), 0, "%s step scrape: no flake or droplet was ever alive" % L)
			else:
				ck(burst_played, "%s step scrape: a burst id played, so the test can tell (%s)" % [L, str(r["played"])])
				ck(int(r["peak_live"]) > 0, "%s step scrape: particles were alive" % L)
	await _jc_set_reduce(ui, false)
	_fin()


# goal T2.1
## A sale with Reduce motion on flies no coins and MoneyLabel still reaches the new value after money_countup_seconds; with it off the coins fly
## (the control) and the label reaches the same value. Economy.money is already the new value at the sale. Two runs on one farm.
func t_reduce_motion_sale_adds_no_coins_but_label_reaches_new_value_twice() -> void:
	var m: Node = await _jc_main(true)
	if m == null:
		_fin()
		return
	var ui: Node = _jc_ui()
	ck(ui != null, "step open: the settings node exists")
	if ui == null:
		_fin()
		return
	for run in [1, 2]:
		for reduce in [false, true]:
			var L: String = "run %d reduce %s" % [run, "on" if reduce else "off"]
			_eco_reset()
			await _jc_set_reduce(ui, reduce)
			var r: Dictionary = await _jc_sale_pass(m)
			ck(bool(r["ok"]) and int(r["sold"]) == 1, "%s step sale: the pass ended with one sale (sold %d)" % [L, int(r["sold"])])
			ck(int(r["money"]) > int(r["pre"]), "%s step sale: money %d is above the label at the sale %d" % [L, int(r["money"]), int(r["pre"])])
			if reduce:
				eq(int(r["coins"]), 0, "%s step sale: no coin was ever shown" % L)
			else:
				ck(int(r["coins"]) > 0 and int(r["coins"]) <= int(cv("sale_coin_count")), "%s step sale: coins flew, at most sale_coin_count (%d)" % [L, int(r["coins"])])
			var reached: int = -2
			# Spec item 6 (info cue): the count-up follows the coin flight (sale_coin_fly_seconds); reduced, both run at juice_reduced_seconds_scale.
			var span: float = (float(cv("sale_coin_fly_seconds")) + float(cv("money_countup_seconds"))) * (float(cv("juice_reduced_seconds_scale")) if reduce else 1.0)
			for s in r["samples"]:
				if float(int(s[0]) - int(r["t0"])) / 1.0e6 >= span + 0.2:
					reached = int(s[1])
					break
			eq(reached, int(r["money"]), "%s step sale: MoneyLabel reads the new value after money_countup_seconds" % L)
	await _jc_set_reduce(ui, false)
	_fin()


# goal T2.1
## The switch is off by default, a real tap on it sets Juice.reduce_motion, the choice is written to the scratch settings file and survives a reload
## of it; a second tap turns it off and that survives too. Twice.
func t_reduce_motion_switch_default_off_and_survives_reload_of_settings_json_twice() -> void:
	var m: Node = await _jc_main(true)
	if m == null:
		_fin()
		return
	var ui: Node = _jc_ui()
	ck(ui != null and ui.has_method("reload_audio_settings") and ui.get("settings_path") != null, "step open: the settings node can be pointed at a scratch file and reloaded")
	if ui == null or not ui.has_method("reload_audio_settings"):
		_fin()
		return
	var j: Node = _nn(m, "Juice")
	ck(not bool(j.get("reduce_motion")), "step start: Reduce motion is off by default")
	for run in [1, 2]:
		var L: String = "run %d" % run
		ck(await _au_open(m), "%s step gear: Settings opens" % L)
		var sw: BaseButton = _nn(m, "MotionSwitch") as BaseButton
		if sw == null:
			_fin()
			return
		ck(sw.is_visible_in_tree() and (_nn(m, "SettingsPanel") as Control).get_global_rect().encloses(sw.get_global_rect()), "%s step gear: the switch shows inside the sheet" % L)
		ck(not sw.button_pressed, "%s step gear: the switch reads off" % L)
		await _pt_tap(sw)
		ck(bool(j.get("reduce_motion")) and sw.button_pressed, "%s step on: Juice.reduce_motion is on and the switch reads on" % L)
		ck(FileAccess.file_exists(JC_SETTINGS_PATH), "%s step on: the choice is written to the settings file" % L)
		j.set("reduce_motion", false)   # as a fresh start: the live value is gone, only the file remembers
		ui.call("reload_audio_settings")
		await _frames(2)
		ck(bool(j.get("reduce_motion")), "%s step reload: Reduce motion is on again from the file" % L)
		ck((_nn(m, "MotionSwitch") as BaseButton).button_pressed, "%s step reload: the switch reads on" % L)
		await _pt_tap(sw)
		ck(not bool(j.get("reduce_motion")), "%s step off: Juice.reduce_motion is off" % L)
		ui.call("reload_audio_settings")
		await _frames(2)
		ck(not bool(j.get("reduce_motion")) and not (_nn(m, "MotionSwitch") as BaseButton).button_pressed, "%s step reload off: it stays off" % L)
		await _au_close(m)
	_fin()


# goal T2.1
## The Reduce motion row reads "Reduce motion" in English and "Réduire les animations" in French after a switch with the sheet open. Twice.
func t_reduce_motion_row_reads_reduire_les_animations_in_french_twice() -> void:
	var m: Node = await _pt_farm()
	if m == null:
		_fin()
		return
	var fr_btn: Control = _nn(m, "LangFrenchButton") as Control
	var en_btn: Control = _nn(m, "LangEnglishButton") as Control
	if fr_btn == null or en_btn == null:
		_fin()
		return
	for run in [1, 2]:
		var L: String = "run %d" % run
		ck(await _au_open(m), "%s step gear: Settings opens" % L)
		eq(TranslationServer.translate(RM_KEY), "Reduce motion", "%s step English: the key reads Reduce motion" % L)
		var lab: Control = _au_row_label(m, RM_KEY)
		ck(lab != null and lab.is_visible_in_tree(), "%s step English: a row label shows Reduce motion" % L)
		await _pt_tap(fr_btn)
		eq(TranslationServer.translate(RM_KEY), RM_FRENCH, "%s step Français: the key reads %s" % [L, RM_FRENCH])
		lab = _au_row_label(m, RM_KEY)
		ck(lab != null and lab.is_visible_in_tree(), "%s step Français: the open sheet's row shows %s at once" % [L, RM_FRENCH])
		await _pt_tap(en_btn)
		lab = _au_row_label(m, RM_KEY)
		ck(lab != null and lab.is_visible_in_tree(), "%s step English again: the row label is back in English" % L)
		await _au_close(m)
	_fin()
