# Implements GDD 9 (UI & Screens: farm view HUD) for Prototype 0: money, fill bar, bee counter, paused label,
# the centrifuge progress label and the sale summary modal (0.1.2: shown after Sell, three lines; no Continue).
# Finds its child controls by name (see "Node paths for Bob" in game/specs/prototype-0.md); holds no layout.
# The three floating icons are driven by main.gd, which owns the state table.
class_name FarmUI
extends Control

signal summary_closed


var _hive: Hive
var _centrifuge: Centrifuge
var _truck: Truck
var _money_label: Label
var _fill_bar: ProgressBar   # 0.1.4: removed from the scene (the Harvest button is the meter); kept null-safe for fit_top_info
var _fork: FloatingIcon
var _harvest_fill: Control
var _count_label: Label
var _fill_shape: Control
var _fill_inset: Vector4 = Vector4.ZERO
## PLACEHOLDER (0.1.4 item 1): px between the hive-count label and the top of the Harvest button's visible shape. No value in the spec.
@export var count_gap_px: float = 4.0
var _paused_label: Label
var _bee_label: Label
var _centrifuge_label: Label
var _jars_last: Vector2i = Vector2i.ZERO   # jar counts last shown on CentrifugeLabel
var _label_anchor: Node3D
var _named_cache: Dictionary = {}   # C17: find_child results, looked up once instead of every frame
var _fill_key: Array = []           # C17: the last inputs of the Harvest fill / count label; _process skips the work while unchanged
var _summary: Control
var _summary_jars: Label
var _summary_value: Label
var _summary_total: Label
var _summary_ok: Button
var _summary_artisanal_label: Label   # 0.4 item 8: Bob's SummaryArtisanalLabel (hidden at artisanal level 0)
var _summary_per_jar: float = 0.0
var _summary_artisanal: int = 0
var keep_spin_text: bool = false:   # 0.1.4 item 7: set by main.gd while spin mode waits for the pile to reload after a pour
	set(value):
		keep_spin_text = value
		_refresh_centrifuge()
var on_spin_screen: bool = false:   # 0.1.4 later-fix 1: set by main.gd; the centrifuge text shows only at the second stop
	set(value):
		on_spin_screen = value
		_refresh_centrifuge()
var _top_saved: bool = false
var _top_flags: int = 0
var _bar_flags: int = 0
var _bar_min_x: float = 0.0
const PHASE_KEY: String = "toast_phase2"
const BUMBLE_KEY: String = "toast_bumble_visitor"
var _toast_queue: Array[String] = []   # 0.3.1 item 2: keys waiting to show (display time: config toast_seconds)
var _toast_showing: String = ""
var _toast_left: float = 0.0
var _toast_hidden_by_block: bool = false
var _bumble_frame: int = -1
var _toast_main: Node
var _auto_tag: Label
var _summary_last: Vector3i = Vector3i.ZERO   # jars, per jar, total of the sale last shown (re-translated on a locale change)
var _phase_toast: Control
var _phase_toast_label: Label
var _phase_toast_shown: bool = false
var _shown_money: int = 0            # 0.3.5 item 6: the value MoneyLabel shows now (Economy.money may be ahead during a count-up)
var _countup_tween: Tween
var _countup_running: bool = false
var _coins: Array[SaleCoin] = []
var _coins_in_flight: int = 0
const CoinIconScript: GDScript = preload("res://scripts/coin_icon.gd")   # by path: a new class_name is unknown until the editor rescans the class cache
var _coin_icon: Control   # 0.3.5 row 4


func _ready() -> void:
	_money_label = find_child("MoneyLabel", true, false) as Label
	_add_coin_icon()
	_fork = find_child("ForkIcon", true, false) as FloatingIcon
	_harvest_fill = find_child("HarvestFill", true, false) as Control
	_count_label = find_child("HiveCountLabel", true, false) as Label
	_paused_label = find_child("PausedLabel", true, false) as Label
	_bee_label = find_child("BeeCountLabel", true, false) as Label
	_centrifuge_label = find_child("CentrifugeLabel", true, false) as Label
	_summary = find_child("SummaryModal", true, false) as Control
	if _summary == null:
		_summary = get_tree().root.find_child("SummaryModal", true, false) as Control   # item 23: under PopupLayer
	var summary_root: Node = _summary if _summary != null else self
	_summary_jars = summary_root.find_child("SummaryJarsLabel", true, false) as Label
	_summary_value = summary_root.find_child("SummaryValueLabel", true, false) as Label
	_summary_total = summary_root.find_child("SummaryTotalLabel", true, false) as Label
	_summary_artisanal_label = summary_root.find_child("SummaryArtisanalLabel", true, false) as Label
	_summary_ok = summary_root.find_child("SummaryOkButton", true, false) as Button
	if _summary_ok != null:
		_summary_ok.pressed.connect(_on_summary_ok)
	if _summary != null:
		_summary.visible = false
	if _centrifuge_label != null:
		_centrifuge_label.visible = false
	Economy.swarm_level_changed.connect(_on_swarm_level_changed)   # bound methods: Godot disconnects them when this node frees
	Economy.money_changed.connect(_on_money_changed)
	_phase_toast = find_child("PhaseToast", true, false) as Control
	_phase_toast_label = find_child("ToastLabel", true, false) as Label
	if _phase_toast != null:
		_phase_toast.visible = false
	Economy.phase_changed.connect(_on_phase_changed)
	Economy.thriving.connect(_on_thriving)
	Economy.habitat_changed.connect(_on_habitat_changed)
	add_to_group("farm_ui")
	var slots: Node = get_tree().root.find_child("PatchSlots", true, false)
	if slots != null and slots.has_signal("toast_requested"):
		slots.connect("toast_requested", _on_patch_toast)
	_auto_tag = find_child("AutoTag", true, false) as Label
	if get_tree().get_nodes_in_group("settings_ui").is_empty():   # 0.3.1 item 7: the Settings icon and sheet controller (one per FarmUI)
		var settings := SettingsUI.new()
		settings.name = "SettingsUI"
		add_child.call_deferred(settings)   # deferred: the scene's parents are still setting up children in _ready
	_refresh_bees()
	_refresh_money()
	_refresh_hive()
	_refresh_static_texts()


## 0.3.1 item 7: labels that no other event rewrites, set through tr() and again when the language changes.
func _refresh_static_texts() -> void:
	if _paused_label != null:
		_paused_label.text = tr("farm_hive_full")
	if _auto_tag != null:
		_auto_tag.text = tr("farm_auto")
	if _summary_ok != null:
		_summary_ok.text = tr("summary_ok")
	_refresh_bees()
	_refresh_centrifuge()
	_write_summary_texts()   # C20: also while hidden, so no scene English is left
	if _phase_toast_label != null:
		_phase_toast_label.text = tr(_toast_showing if _toast_showing != "" else PHASE_KEY)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_static_texts()


## 0.2 item 7: one-line toast the first time the phase becomes 2 (0.3.1 item 2: through the toast queue).
func _on_phase_changed(new_phase: int) -> void:
	if new_phase < 2 or _phase_toast_shown or _phase_toast == null or Economy.loading:   # 0.4 item 10: a loaded farm is no news
		return
	_phase_toast_shown = true
	enqueue_toast(PHASE_KEY)


## 0.3 item 4: a reset (health back under thriving) drops a bumble toast that is queued or showing so the next farm starts clean.
func _on_habitat_changed(h: int) -> void:
	if h < Economy.config.habitat_thriving:
		_toast_queue.erase(BUMBLE_KEY)
		if _toast_showing == BUMBLE_KEY:
			_end_toast()


## 0.3 item 4: toast on thriving; key text lives in content/course-ending-text.md. Queues only this one for the planting that
## reaches thriving (0.3.1 item 2): the patch toast asked for in the same frame is dropped.
func _on_thriving() -> void:
	_bumble_frame = Engine.get_process_frames()
	enqueue_toast(BUMBLE_KEY)


## 0.3.1 item 2: PatchSlots.toast_requested (toast_patch_planted) joins the queue, unless this planting reached thriving.
func _on_patch_toast(key: String) -> void:
	if _bumble_frame == Engine.get_process_frames():
		return
	enqueue_toast(key)


## Public so main.gd, tests and the Dev panel use one path. Keys are translated when shown.
func enqueue_toast(key: String) -> void:
	if _phase_toast == null:
		return
	_toast_queue.append(key)


## Dev "Reset habitat" (0.3.1 item 2): empties the queue and hides a showing toast.
func clear_toasts() -> void:
	_toast_queue.clear()
	_end_toast()


## True while the bumble toast is queued or on screen (victory_overlay.gd waits for it to finish).
func bumble_toast_pending() -> bool:
	return _toast_showing == BUMBLE_KEY or _toast_queue.has(BUMBLE_KEY)


func toast_showing_key() -> String:
	return _toast_showing


func _end_toast() -> void:
	_toast_showing = ""
	if _phase_toast != null and is_instance_valid(_phase_toast):
		_phase_toast.visible = false


## A toast waits while a zoom or the second stop is up or the welcome is up (main.gd farm_view_idle()), or any panel is open
## (main.gd any_panel_open(): the Shop, Tools, Journal and Settings sheets; 0.3.1 item 7).
func _toasts_blocked() -> bool:
	if _toast_main == null or not is_instance_valid(_toast_main):
		_toast_main = self
		while _toast_main != null and not _toast_main.has_method("farm_view_idle"):
			_toast_main = _toast_main.get_parent()
	if _toast_main == null:
		return false
	return not bool(_toast_main.call("farm_view_idle")) or bool(_toast_main.call("any_panel_open"))


## One toast at a time, in the order queued; the clock stops while blocked.
func _tick_toasts(delta: float) -> void:
	if _phase_toast == null or (_toast_showing == "" and _toast_queue.is_empty()):
		return
	if _toasts_blocked():
		if _toast_showing != "":
			_phase_toast.visible = false
			_toast_hidden_by_block = true
		return
	if _toast_showing != "" and not _toast_hidden_by_block and not _phase_toast.visible:
		_end_toast()   # something else hid the showing toast: it is over
		return
	_toast_hidden_by_block = false
	if _toast_showing == "":
		_toast_showing = _toast_queue.pop_front()
		_toast_left = Economy.config.toast_seconds
		if _phase_toast_label != null:
			_phase_toast_label.text = tr(_toast_showing)
	_phase_toast.visible = true
	_toast_left -= delta
	if _toast_left <= 0.0:
		_end_toast()


## Called by main.gd once the farm nodes are known.
func setup(hive: Hive, centrifuge: Centrifuge, truck: Truck) -> void:
	_hive = hive
	_hive.storage_changed.connect(func(_s: float, _o: float) -> void: _refresh_hive())
	_hive.became_full.connect(_refresh_hive)
	_refresh_hive()
	_centrifuge = centrifuge
	if _centrifuge != null:
		_centrifuge.state_changed.connect(func(_s: int) -> void: _refresh_centrifuge())
		_centrifuge.extraction_progress.connect(func(_d: float, _t: float) -> void: _refresh_centrifuge())
		_centrifuge.turn_counted.connect(func(_t: int) -> void: _refresh_centrifuge())
		_refresh_centrifuge()
	# The truck's load is shown on the truck itself; the farm UI keeps no jar counter.
	_truck = truck
	if _truck != null and not _truck.paid.is_connected(_on_truck_paid):
		_truck.paid.connect(_on_truck_paid)   # 0.3.5 row 3: the money is credited when the truck returns, so the coin juice runs then


## 0.3.5 row 4: the coin glyph sits just left of MoneyLabel in its row.
func _add_coin_icon() -> void:
	if _money_label == null or _money_label.get_parent() == null or find_child("MoneyGlyph", true, false) != null:   # contract: optional (this function creates it)
		return
	_coin_icon = CoinIconScript.new() as Control
	_coin_icon.name = "MoneyGlyph"   # not "*Coin*": the sale tests count the flying SaleCoin nodes by that pattern
	_coin_icon.call("set_side", Economy.config.money_coin_icon_px)
	var row: Node = _money_label.get_parent()
	row.add_child(_coin_icon)
	row.move_child(_coin_icon, _money_label.get_index())


## The coin glyph bounces once, as the Habitat blossom does (none with reduce motion or juice off).
func _bounce_coin_icon() -> void:
	var juice: Juice = Juice.instance
	if _coin_icon == null or juice == null or juice.reduce_motion or not Economy.config.juice_enabled or not _coin_icon.is_inside_tree():
		return
	_coin_icon.pivot_offset = _coin_icon.size * 0.5
	_coin_icon.scale = Vector2.ONE
	juice.tween("pulse", _coin_icon)


## 0.1.3c, second camera stop: the top info column shrinks to its content and the Hive bar stops `gap` px left of every obstacle rect (the hive,
## the centrifuge) that sits level with the column.
func fit_top_info(obstacles: Array[Rect2], gap: float) -> void:
	var info: Control = find_child("TopInfo", true, false) as Control
	if info == null:
		return
	if not _top_saved:
		_top_saved = true
		_top_flags = info.size_flags_horizontal
		if _fill_bar != null:
			_bar_flags = _fill_bar.size_flags_horizontal
			_bar_min_x = _fill_bar.custom_minimum_size.x
	info.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if _fill_bar != null:
		_fill_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var max_right: float = INF
		var column: Rect2 = info.get_global_rect()
		for r in obstacles:
			if r.position.y < column.end.y and r.end.y > column.position.y:
				max_right = minf(max_right, r.position.x - gap)
		_fill_bar.custom_minimum_size.x = maxf(max_right - info.global_position.x, 1.0) if max_right < INF else _bar_min_x


## Back to the full-width Hive bar.
func restore_top_info() -> void:
	if not _top_saved:
		return
	_top_saved = false
	var info: Control = find_child("TopInfo", true, false) as Control
	if info != null:
		info.size_flags_horizontal = _top_flags
	if _fill_bar != null:
		_fill_bar.size_flags_horizontal = _bar_flags
		_fill_bar.custom_minimum_size.x = _bar_min_x


## 0.4 item 8: per_jar is the full jar value (cents shown when it has them); artisanal is the artisanal part of the sale (0 = level 0, line hidden).
func show_summary(jars: int, per_jar: float, total: int, artisanal: int = 0) -> void:
	_summary_last = Vector3i(jars, 0, total)
	_summary_per_jar = per_jar
	_summary_artisanal = artisanal
	_write_summary_texts()
	if _summary != null:
		if not _summary.visible:
			SfxPlayer.fire("panel_open")   # 0.3.4 item 3: the sale summary is a panel
		_summary.visible = true


## C20: the summary's three lines in the current language (also while hidden, so no scene English is left in French).
func _write_summary_texts() -> void:
	var jars: int = _summary_last.x
	var total: int = _summary_last.z
	if _summary_jars != null:
		_summary_jars.text = tr("summary_jars_sold") % jars
	if _summary_value != null:
		if is_equal_approx(_summary_per_jar, roundf(_summary_per_jar)):
			_summary_value.text = tr("summary_price") % roundi(_summary_per_jar)
		else:
			_summary_value.text = tr("summary_price_cents") % _summary_per_jar
	if _summary_artisanal_label != null:
		_summary_artisanal_label.visible = _summary_artisanal > 0
		if _summary_artisanal > 0:
			_summary_artisanal_label.text = tr("summary_artisanal_total") % _summary_artisanal
	if _summary_total != null:
		_summary_total.text = tr("summary_total") % total


func _on_summary_ok() -> void:
	if _summary != null:
		if _summary.visible:
			SfxPlayer.fire("panel_close")
		_summary.visible = false
	summary_closed.emit()


func _refresh_centrifuge() -> void:
	if _centrifuge_label == null or _centrifuge == null:
		return
	var cranking: bool = _centrifuge.state == Centrifuge.State.CRANKING
	_centrifuge_label.visible = on_spin_screen and (cranking or (keep_spin_text and _centrifuge_label.text != ""))   # item 7: stays while the pile reloads
	if cranking:
		var text: String = tr("farm_honey") % [floori(_centrifuge.jars_extracted + 1.0e-6), floori(_centrifuge.jars_total + 1.0e-6)]
		_centrifuge_label.text = text
		_jars_last = Vector2i(floori(_centrifuge.jars_extracted + 1.0e-6), floori(_centrifuge.jars_total + 1.0e-6))
	elif _centrifuge_label.text != "":
		_centrifuge_label.text = tr("farm_honey") % [_jars_last.x, _jars_last.y]   # kept text re-translated on a locale change


## 0.3.3 item 25: PausedLabel ("Hive full, production paused") used to sit in the bottom Column, behind QuickBuy and ShopButton, and
## ran past the screen edge. While shown it is free of the Column (top_level), as wide as the viewport minus the button margin on each side
## (wrapping), centred, with its bottom edge above the top of the QuickBuy bar / ShopButton / DevButton when those show.
func _named(nm: String) -> Control:
	var c: Control = _named_cache.get(nm) as Control
	if c == null or not is_instance_valid(c):
		c = get_tree().root.find_child(nm, true, false) as Control
		if c != null:
			_named_cache[nm] = c
	return c


func _place_paused_label() -> void:
	if _paused_label == null or not _paused_label.visible:
		return
	var view: Vector2 = get_viewport_rect().size
	var m: float = GameConfig.live().button_screen_margin
	if not _paused_label.top_level:
		_paused_label.top_level = true
		_paused_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_paused_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var w: float = maxf(view.x - 2.0 * m, 1.0)
	_paused_label.custom_minimum_size.x = w
	_paused_label.size.x = w
	_paused_label.size.y = _paused_label.get_combined_minimum_size().y
	var floor_y: float = view.y - m
	for nm in ["QuickBuy", "ShopButton"]:
		var c: Control = _named(nm)
		if c != null and c.is_visible_in_tree():
			floor_y = minf(floor_y, c.get_global_rect().position.y)
	var y: float = clampf(floor_y - 8.0 - _paused_label.size.y, 0.0, maxf(view.y - _paused_label.size.y, 0.0))
	_paused_label.global_position = Vector2(m, y)


## 0.1.4 item 13: CentrifugeLabel sits above the centrifuge's lid anchor (shown only at the second stop: on_spin_screen), clamped inside the screen
## by the same margin as the buttons, and moved up (or down if it hits the top) off the visible Spin button and Back.
func _place_centrifuge_label() -> void:
	if _centrifuge_label == null or not _centrifuge_label.visible or _centrifuge == null:
		return
	if _label_anchor == null or not is_instance_valid(_label_anchor):
		_label_anchor = _centrifuge.find_child("CentrifugeAnchor", true, false) as Node3D
		if _label_anchor == null:
			_label_anchor = _centrifuge
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(_label_anchor.global_position):
		return
	var cfg: GameConfig = GameConfig.live()
	var sz: Vector2 = _centrifuge_label.get_combined_minimum_size()
	_centrifuge_label.size = sz
	var pt: Vector2 = camera.unproject_position(_label_anchor.global_position)
	var m: float = cfg.button_screen_margin
	var view: Vector2 = get_viewport_rect().size
	var lo := Vector2(m, m)
	var hi := Vector2(maxf(view.x - m - sz.x, m), maxf(view.y - m - sz.y, m))
	var pos: Vector2 = Vector2(pt.x - sz.x * 0.5, pt.y - sz.y).clamp(lo, hi)
	for nm in ["CentrifugeIcon", "BackButton"]:
		var c: Control = _named(nm)
		if c == null or not c.is_visible_in_tree():
			continue
		var r: Rect2 = c.get_global_rect()
		if not Rect2(pos, sz).intersects(r):
			continue
		var up: float = r.position.y - sz.y
		var down: float = r.end.y
		pos.y = up if up >= lo.y and (absf(up - pos.y) <= absf(down - pos.y) or down > hi.y) else down
		pos = pos.clamp(lo, hi)
	_centrifuge_label.global_position = pos


## House price format: "$%d", "%d $" in French.
func _money_text(value: int) -> String:
	return "%d $" % value if TranslationServer.get_locale().begins_with("fr") else "$%d" % value


## Economy.money is already the new value; only the label animates (0.3.5 item 6). An increase waits one frame for `truck.sold`
## (emitted right after the credit) to start the sale's count-up; any other change shows at once.
func _refresh_money() -> void:
	if _money_label == null:
		return
	if Economy.money > _shown_money and _money_label.is_inside_tree() and _money_label.text != "":
		_settle_money.call_deferred()
		return
	_show_money_now()


func _show_money_now() -> void:
	_stop_countup()
	_shown_money = Economy.money
	_money_label.text = _money_text(_shown_money)


func _settle_money() -> void:
	if _money_label != null and not _countup_running and _shown_money != Economy.money:
		_show_money_now()


func _stop_countup() -> void:
	if _countup_tween != null and _countup_tween.is_valid():
		_countup_tween.kill()
	_countup_running = false


func _set_shown_money(value: float) -> void:
	_shown_money = int(round(value))
	_money_label.text = _money_text(_shown_money)


## 0.3.5 item 6: the sale. Coins fly from the Sell icon to MoneyLabel; a sale inside a flight adds no coins (merged), its
## count-up restarts from the value shown. Reduce motion shortens both (info cue); juice off shows the value at once.
func _on_truck_paid(_amount: int) -> void:
	if _money_label == null:
		return
	var cfg: GameConfig = Economy.config
	var juice: Juice = Juice.instance
	if not cfg.juice_enabled or not _money_label.is_inside_tree():
		_show_money_now()
		SfxPlayer.fire("sale_coins")   # row 8: the coins land now
		return
	var time_scale: float = cfg.juice_reduced_seconds_scale if juice != null and juice.reduce_motion else 1.0
	var fly: float = cfg.sale_coin_fly_seconds * time_scale
	var delay: float = fly
	if _coins_in_flight > 0:
		delay = 0.0   # merged into the flight already running
	elif juice == null or not juice.reduce_motion:   # spec item 2: Reduce motion flies no coins (the delay stays)
		_fly_coins(fly, cfg)
	_stop_countup()
	_countup_running = true
	_countup_tween = create_tween()
	if delay > 0.0:
		_countup_tween.tween_interval(delay)
	_countup_tween.tween_callback(func() -> void:
		SfxPlayer.fire("sale_coins")   # row 8: plays as the coins land on the counter
		_bounce_coin_icon())
	_countup_tween.tween_method(_set_shown_money, float(_shown_money), float(Economy.money), cfg.money_countup_seconds * time_scale)
	_countup_tween.tween_callback(func() -> void:
		_countup_running = false
		_show_money_now())


func _on_swarm_level_changed(_l: int) -> void:
	_refresh_bees()


func _on_money_changed(_m: int) -> void:
	_refresh_money()


func _fly_coins(fly: float, cfg: GameConfig) -> void:
	var from: Vector2 = _money_label.get_global_rect().get_center()
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if _truck != null and camera != null and _truck.is_inside_tree() and not camera.is_position_behind(_truck.global_position):
		from = camera.unproject_position(_truck.global_position + Vector3.UP * 0.5)   # row 3: from the truck
	else:
		var sell: Control = get_tree().root.find_child("SellIcon", true, false) as Control
		if sell != null:
			from = sell.get_global_rect().get_center()
	var to: Vector2 = _money_label.get_global_rect().get_center()
	if _coin_icon != null and is_instance_valid(_coin_icon) and _coin_icon.is_visible_in_tree():
		to = _coin_icon.get_global_rect().get_center()   # 12/6 play-test: the coins land in the coin icon left of the money
	while _coins.size() < cfg.sale_coin_count:
		var coin := SaleCoin.new()
		coin.name = "SaleCoin%d" % _coins.size()
		add_child(coin)
		_coins.append(coin)
	for i in cfg.sale_coin_count:
		var coin: SaleCoin = _coins[i]
		coin.set_diameter(maxf(cfg.sale_coin_size_px, 28.0))   # STYLE_GUIDE minimum
		_coins_in_flight += 1
		coin.fly(from, to, fly, cfg.sale_coin_stagger_seconds * float(i), func() -> void: _coins_in_flight = maxi(_coins_in_flight - 1, 0))


func _refresh_bees() -> void:
	if _bee_label != null:
		_bee_label.text = tr("farm_bees") % Economy.bee_count()


func _refresh_hive() -> void:
	if _hive == null:
		return
	if _fill_bar != null:
		_fill_bar.max_value = _hive.capacity
		_fill_bar.value = _hive.storage
	if _count_label != null:
		var text: String = "%d/%d" % [floori(_hive.storage), _hive.capacity]   # no "Hive" word (designer 2026-11-06)
		if _count_label.text != text:
			_count_label.text = text
			_count_label.size = _count_label.get_combined_minimum_size()
	if _paused_label != null:
		_paused_label.visible = _hive.is_paused()


## 0.1.4 item 1 rework: the fill is clipped to the button's rounded shape, inside its border. HarvestFill (the Bob node) becomes a
## transparent clip window; a child draws the button's normal style as a borderless rounded rect in the fill colour, inset by the border.
func _setup_fill_shape() -> void:
	if _fill_shape != null:
		return
	var cr := _harvest_fill as ColorRect
	var fill_col: Color = cr.color if cr != null else Color(0.9, 0.7, 0.2)
	if cr != null:
		cr.color = Color(0.0, 0.0, 0.0, 0.0)
	_harvest_fill.clip_contents = true
	var box := StyleBoxFlat.new()
	box.bg_color = fill_col
	box.anti_aliasing = true
	box.corner_detail = 24   # smooth honey edge (designer play-test 11/23)
	var src := _fork.shape_style("normal") as StyleBoxFlat
	if src != null:
		box.corner_radius_top_left = maxi(src.corner_radius_top_left - src.border_width_left, 0)
		box.corner_radius_top_right = maxi(src.corner_radius_top_right - src.border_width_right, 0)
		box.corner_radius_bottom_left = maxi(src.corner_radius_bottom_left - src.border_width_left, 0)
		box.corner_radius_bottom_right = maxi(src.corner_radius_bottom_right - src.border_width_right, 0)
		box.content_margin_left = 0.0
		_fill_inset = Vector4(src.border_width_left, src.border_width_top, src.border_width_right, src.border_width_bottom)
	_fill_shape = Control.new()
	_fill_shape.name = "FillShape"
	_fill_shape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill_shape.draw.connect(func() -> void:
		_fill_shape.draw_style_box(box, Rect2(Vector2(_fill_inset.x, _fill_inset.y), _fill_shape.size - Vector2(_fill_inset.x + _fill_inset.z, _fill_inset.y + _fill_inset.w))))
	_harvest_fill.add_child(_fill_shape)


## 0.1.4 item 1: the Harvest button's background fills from the bottom with the hive's fill fraction (HarvestFill, a child of ForkIcon),
## and HiveCountLabel sits just above the button's visible shape. At full the fill hides and the button's own enabled look shows.
func _process(delta: float) -> void:
	_tick_toasts(delta)
	_place_centrifuge_label()
	_place_paused_label()
	if _hive == null or _fork == null:
		return
	var frac: float = 1.0 if _hive.is_full() else clampf(_hive.storage / maxf(float(_hive.capacity), 1.0), 0.0, 1.0)
	var vs: Vector2 = _fork.visible_size()
	var key: Array = [frac, vs, _fork.size, _fork.global_position, _fork.visible, get_viewport_rect().size, count_gap_px, _count_label.size if _count_label != null else Vector2.ZERO, _fill_shape != null]
	if key == _fill_key:
		return   # C17: nothing the fill or the count label depends on moved since the last frame
	_fill_key = key
	var top_left: Vector2 = (_fork.size - vs) * 0.5
	if _harvest_fill != null:
		var show_fill: bool = frac > 0.0   # designer play-test 11/23: at full the honey fill stays (the white circle read as empty)
		_harvest_fill.visible = show_fill
		if show_fill:
			_setup_fill_shape()
			# the fill node is the clip window (bottom `frac` of the shape); its child draws the whole rounded shape
			_harvest_fill.position = top_left + Vector2(0.0, vs.y * (1.0 - frac))
			_harvest_fill.size = Vector2(vs.x, vs.y * frac)
			_fill_shape.position = top_left - _harvest_fill.position
			_fill_shape.size = vs
	if _count_label != null:
		_count_label.visible = _fork.visible
		if _fork.visible:
			var anchor_pt: Vector2 = _fork.global_position + top_left
			# never inside the button's 120 px touch rect (the overlap check compares rects): at most its top edge
			var label_y: float = minf(anchor_pt.y - count_gap_px, _fork.global_position.y) - _count_label.size.y
			_count_label.global_position = Vector2(clampf(anchor_pt.x + (vs.x - _count_label.size.x) * 0.5, 0.0, maxf(get_viewport_rect().size.x - _count_label.size.x, 0.0)), label_y)   # item 25: wholly inside the viewport
