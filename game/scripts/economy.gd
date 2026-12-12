# Implements GDD 3 (Progression Trees, Tree A: Worker Swarm Count) and 1 (Primary Game Loop: sell).
# Autoload "Economy": money, Worker Swarm Count level, cost formula. Logic only, no scene needed.
# Jars live in the centrifuge, crate and truck (truck.gd); the truck credits money through earn().
extends Node

signal money_changed(money: int)
signal swarm_level_changed(level: int)
signal flight_level_changed(level: int)

var config: GameConfig = GameConfig.live()
var money: int = 0
var swarm_level: int = 0
var flight_level: int = 0
signal phase_changed(phase: int)
var phase: int = 1   # GDD 1; 0.2 item 7: Auto-Sell sets 2 (no gameplay effect in 0.2)


## Bees in the swarm: base + per-level * level (Worker Swarm Count adds bees, GDD Tree A).
func bee_count() -> int:
	return config.base_bee_count + config.bees_per_swarm_level * swarm_level


## Flight Endurance (0.2 item 2): 1 + flight_speed_bonus_per_level * level. Bee speed and, on top of Swarm, the hive fill.
func flight_multiplier() -> float:
	return 1.0 + config.flight_speed_bonus_per_level * float(flight_level)


func is_flight_maxed() -> bool:
	return flight_level >= config.flight_max_level


## Sets the Flight Endurance level (clamped to 0..flight_max_level); the shop's purchase (item 1) calls it after taking the cost.
func set_flight_level(lv: int) -> void:
	set_level("flight", lv)


## Multiplier on the hive fill rate: bee_count / base_bee_count (= 1 + 15% per level with the placeholders), times Flight Endurance.
func fill_multiplier() -> float:
	return float(bee_count()) / float(config.base_bee_count) * flight_multiplier()


## Cost of the next level: base * growth^level, rounded to whole dollars.
## At max level it still returns the formula value; check is_swarm_maxed().
func swarm_cost() -> int:
	return cost("swarm")


func is_swarm_maxed() -> bool:
	return is_maxed("swarm")


func can_buy_swarm() -> bool:
	return can_buy("swarm")


func buy_swarm() -> bool:
	return buy("swarm")


# --- 0.2 item 1: one table of upgrades (id, name, config keys, gate); shop_ui.gd builds one row per entry, in this order ---
const UPGRADE_IDS: Array[String] = ["swarm", "flight", "heated_fork", "long_fork", "gearing", "motor", "auto_scraper", "spigot_flow", "faster_delivery", "deep_frame", "overflow_storage", "auto_sell", "artisanal", "plant_patch"]   # 0.4 item 13: motor first on the Machines tab (before spigot_flow);   # 0.4 item 7: artisanal after auto_sell; 0.4 item 5: deep_frame sits after faster_delivery; 0.3 item 3: plant_patch is Tree C, last row

signal upgrade_changed(id: String, level: int)

var buying: bool = false   # true only inside buy()'s set_level (0.3.4 item 3)
var _levels: Dictionary = {}   # id -> level, for the ids without their own variable (swarm_level and flight_level keep theirs)


## Row title.
func upgrade_name(id: String) -> String:
	match id:
		"swarm": return "Worker Swarm Count"
		"flight": return "Flight Endurance"
		"heated_fork": return "Heated Uncapping Fork"
		"long_fork": return "Long Fork"
		"gearing": return "Centrifuge Gearing"
		"spigot_flow": return "Spigot Flow"
		"faster_delivery": return "Faster Delivery"
		"deep_frame": return "Deep Frame"
		"overflow_storage": return "Overflow Storage"
		"auto_sell": return "Auto-Sell"
		"motor": return "Motor"
		"auto_scraper": return "Auto-Scraper"
		"artisanal": return "Artisanal Branding"
		"plant_patch": return "Plant wildflower patch"
	return id


func level(id: String) -> int:
	match id:
		"swarm": return swarm_level
		"flight": return flight_level
	return int(_levels.get(id, 0))


## 0.4 item 4: the electric motor is owned when bought (level "motor" >= 1, set by the purchase goal) or the Dev toggle is on.
func owns_motor() -> bool:
	return config.dev_own_motor or level("motor") >= 1


## 0.4 item 4: the auto-scraper is owned when bought (level "auto_scraper" >= 1) or the Dev toggle is on.
func owns_auto_scraper() -> bool:
	return config.dev_own_auto_scraper or level("auto_scraper") >= 1


func max_level(id: String) -> int:
	match id:
		"swarm": return config.swarm_max_level
		"flight": return config.flight_max_level
		"heated_fork": return config.heated_fork_max_level
		"gearing": return config.gearing_max_level
		"spigot_flow": return config.spigot_flow_max_level
		"faster_delivery": return config.faster_delivery_max_level
		"deep_frame": return config.deep_frame_max_level
		"overflow_storage": return config.overflow_storage_max_level
		"auto_sell": return 1
		"long_fork": return 1
		"artisanal": return config.artisanal_max_level
		"motor": return 1
		"auto_scraper": return 1
		"plant_patch": return config.patch_slots
	return 0


## True for one-time buys (the row shows "Owned" instead of "Lv x / y").
func is_one_time(id: String) -> bool:
	return max_level(id) == 1


func is_maxed(id: String) -> bool:
	return level(id) >= max_level(id)


## Next cost: base * growth^level. Swarm keeps its rounding (no change in behaviour); the others round down.
func cost(id: String) -> int:
	var lv: float = float(level(id))
	match id:
		"swarm": return floori(config.swarm_base_cost * pow(config.swarm_cost_growth, lv))
		"flight": return floori(config.flight_base_cost * pow(config.flight_cost_growth, lv))
		"heated_fork": return floori(config.heated_fork_base_cost * pow(config.heated_fork_cost_growth, lv))
		"gearing": return floori(config.gearing_base_cost * pow(config.gearing_cost_growth, lv))
		"spigot_flow": return floori(config.spigot_flow_base_cost * pow(config.spigot_flow_cost_growth, lv))
		"faster_delivery": return floori(config.faster_delivery_base_cost * pow(config.faster_delivery_cost_growth, lv))
		"deep_frame": return floori(config.deep_frame_base_cost * pow(config.deep_frame_cost_growth, lv))
		"overflow_storage": return floori(config.overflow_storage_base_cost * pow(config.overflow_storage_cost_growth, lv))
		"auto_sell": return floori(config.auto_sell_cost)
		"long_fork": return floori(config.long_fork_cost)
		"artisanal": return floori(config.artisanal_base_cost * pow(config.artisanal_cost_growth, lv))
		"motor": return floori(config.motor_cost)
		"auto_scraper": return floori(config.auto_scraper_cost)
		"plant_patch": return floori(config.patch_base_cost * pow(config.patch_cost_growth, lv))
	return 0


## Gate text while locked ("Needs Faster Delivery 1"), else "".
func gate_text(id: String) -> String:
	if id == "auto_sell" and level("faster_delivery") < config.auto_sell_unlock_delivery_level:
		return "Needs Faster Delivery %d" % config.auto_sell_unlock_delivery_level
	if id == "motor" and level("gearing") < config.motor_unlock_gearing_level:
		return "Needs Centrifuge Gearing %d" % config.motor_unlock_gearing_level
	if id == "long_fork" and level("heated_fork") < config.long_fork_unlock_heated_level:
		return "Needs Heated Fork %d" % config.long_fork_unlock_heated_level
	if id == "auto_scraper" and level("long_fork") < 1:
		return "Needs Long Fork"
	return ""


func is_locked(id: String) -> bool:
	return gate_text(id) != ""


func can_buy(id: String) -> bool:
	return not is_maxed(id) and not is_locked(id) and money >= cost(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	money -= cost(id)
	buying = true   # 0.3.4: sfx_player.gd plays buy_upgrade on upgrade_changed only while a Buy sets the level
	set_level(id, level(id) + 1)
	buying = false
	money_changed.emit(money)
	return true


## Sets a level directly (clamped to 0..max) and emits the signals; buy() and Dev mode use it.
func set_level(id: String, lv: int) -> void:
	lv = clampi(lv, 0, max_level(id))
	match id:
		"swarm":
			swarm_level = lv
			swarm_level_changed.emit(lv)
		"flight":
			flight_level = lv
			flight_level_changed.emit(lv)
		_:
			_levels[id] = lv
	upgrade_changed.emit(id, lv)
	if (id == "auto_sell" or id == "motor" or id == "auto_scraper") and lv >= 1 and phase < 2:   # 0.4 item 2: the motor is an automation upgrade too
		phase = 2
		phase_changed.emit(phase)


## 0.4 item 7: one jar's value = sale_value_per_jar + artisanal_value_per_level x Artisanal level (a float: $3, $5.50, ...).
func jar_value() -> float:
	return float(config.sale_value_per_jar) + config.artisanal_value_per_level * float(level("artisanal"))


## Credits money (the truck's sale, Dev mode's +$100).
func earn(amount: int) -> void:
	if amount <= 0:
		return
	money += amount
	money_changed.emit(money)


## 0.3 item 2: Habitat Health. Nothing lowers it; capped at habitat_health_max; `thriving` fires once per farm.
signal habitat_changed(health: int)
signal thriving
var habitat_health: int = config.habitat_health_start
var _thriving_fired: bool = false


func add_habitat(amount: int) -> void:
	if amount <= 0:
		return
	habitat_health = mini(habitat_health + amount, config.habitat_health_max)
	habitat_changed.emit(habitat_health)
	if habitat_health >= config.habitat_thriving and not _thriving_fired:
		_thriving_fired = true
		thriving.emit()


## 0.3.1 item 5 (Dev "Reset habitat"): Health back to start, patches hidden, thriving may fire again; money and upgrades stay.
func reset_habitat() -> void:
	set_level("plant_patch", 0)
	habitat_health = config.habitat_health_start
	_thriving_fired = false
	habitat_changed.emit(habitat_health)


## 0.4 item 10 (save_game.gd): true only while load_state runs, so listeners (the phase toast) can tell a loaded farm from a new event.
var loading: bool = false


## The Economy's part of the save file: money, every upgrade level, the phase, Habitat Health and whether `thriving` has fired.
func save_state() -> Dictionary:
	var levels: Dictionary = {}
	for id in UPGRADE_IDS:
		levels[id] = level(id)
	return {"money": money, "levels": levels, "phase": phase, "habitat": habitat_health, "thriving": _thriving_fired}


## Takes a saved state (already checked by save_game.gd). Sets the values directly (no Buy, so no sound, and `thriving` never fires),
## then emits the signals so every listener redraws.
func load_state(d: Dictionary) -> void:
	loading = true
	money = maxi(int(d.get("money", 0)), 0)
	var levels: Dictionary = d.get("levels", {}) if d.get("levels") is Dictionary else {}
	_levels.clear()
	for id in UPGRADE_IDS:
		var raw: Variant = levels.get(id, 0)
		var lv: int = clampi(int(raw) if raw is float or raw is int else 0, 0, max_level(id))
		match id:
			"swarm": swarm_level = lv
			"flight": flight_level = lv
			_: _levels[id] = lv
	phase = maxi(int(d.get("phase", 1)), 1)
	if level("auto_sell") >= 1:
		phase = maxi(phase, 2)
	habitat_health = clampi(int(d.get("habitat", config.habitat_health_start)), 0, config.habitat_health_max)
	_thriving_fired = bool(d.get("thriving", false))
	for id in UPGRADE_IDS:
		upgrade_changed.emit(id, level(id))
	swarm_level_changed.emit(swarm_level)
	flight_level_changed.emit(flight_level)
	habitat_changed.emit(habitat_health)
	phase_changed.emit(phase)
	money_changed.emit(money)
	loading = false


func reset() -> void:
	habitat_health = config.habitat_health_start
	_thriving_fired = false
	habitat_changed.emit(habitat_health)
	money = 0
	swarm_level = 0
	flight_level = 0
	_levels.clear()
	if phase != 1:
		phase = 1
		phase_changed.emit(phase)
	for id in UPGRADE_IDS:
		upgrade_changed.emit(id, 0)
	money_changed.emit(money)
	swarm_level_changed.emit(swarm_level)
	flight_level_changed.emit(flight_level)
