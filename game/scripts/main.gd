# Implements GDD 1 (Primary Game Loop) and 2 (the whole harvest plays on the farm; for uncapping the camera zooms in on the hive and the
# centrifuge) for 0.1 Harvest (game/specs/0.1-harvest.md). Owns the flow: fork icon -> zoom (hive lid off, frames rise one at a time,
# scraped cells fly to the bucket or the pile, Back or all frames done) -> centrifuge icon -> crank -> bottling starts by itself (jars
# fly crate -> spigot -> truck or crate; the pile loads into the empty bucket) -> Sell icon -> summary (0.1.2) -> upgrade -> round again. The farm stays live through the whole
# harvest; only the farm UI hides during the zoom.
# Logic is synchronous or runs on timers in advance(delta) (headless-testable); tweens only draw the camera and lids.
extends Node3D

enum Zoom { NONE, OPENING, RISING, WORKING, LOWERING, CLOSE_DELAY, BACK_LOWERING, CLOSING }

const JarFlight := preload("res://scripts/jar_flight.gd")
const UiPadScript := preload("res://scripts/ui_pad.gd")
const MAX_FLIGHTS: int = 40   # most cell flights launched at once when the pile loads (flight nodes, not cells drawn: every cell still lands)

## C17: emitted when the zoom stage or the second stop changes, so the Shop's buttons and quick-buy update on the event, not every frame.
signal view_changed

var zoom: int = Zoom.NONE:
	set(value):
		if zoom != value:
			zoom = value
			view_changed.emit()
## Set by Back, cleared when a zoom ends on its own: the fork icon shows while any frame still has a Capped cell.
var resume_pending: bool = false

var _hive: Hive
var _auto_scraper: AutoScraper
var _farm_world: Node3D
var _farm_ui: FarmUI
var _farm_camera: Camera3D
var _centrifuge: Centrifuge
var _truck: Truck
var _pile: Pile
var _zoom_framing: Node3D
var _fork_prop: UncapFork
var _fork_icon: FloatingIcon
var _centrifuge_icon: FloatingIcon
var _sell_icon: FloatingIcon
var _honeycomb: Honeycomb
var _bees: Bees
var _harvest_ui: HarvestUI
var _queue: Array[int] = []        # frames that had Capped cells when the zoom opened
var _timer: float = 0.0
var _trips: Array[Node3D] = []     # jars fetched to the spigot, in order, waiting for their bottled signal
var _going_back: bool = false
var _cam_home_pos: Vector3 = Vector3.ZERO
var _cam_home_size: float = 20.0
var _cam_tween: Tween
var _crate: Node3D
var _closing_to_second: bool = false   # the zoom now closing ends at the second stop (bucket full) instead of the farm view
var _at_second_stop: bool = false:
	set(value):
		if _at_second_stop != value:
			_at_second_stop = value
			view_changed.emit()
var _shop_cache: ShopUI   # C17: ShopPanel, found once for any_panel_open (called every frame by several nodes)
var motor_owned: bool = false         # 0.1.4 item 12 / 0.4 item 2: the electric centrifuge (GDD Automation) is owned; synced from Economy.owns_motor() on every upgrade_changed
var _spin_mode: bool = false         # 0.1.4 item 7: the crank was started and the pile has not run out
var _auto_spin: bool = false          # the pile is reloading after a pour in spin mode: crank again when the bucket is full
var _spin_pending: bool = false       # Spin was tapped in the first zoom: the crank starts when the camera reaches the second stop
var _panel_blocks_crank: bool = false   # 0.3.1 item 8: _process turned the crank off for an open panel or sheet
var _crank_paused: bool = false      # 0.1.4 item 15: Back at the second stop while cranking; Spin on the farm resumes
var _welcome: WelcomeOverlay
var _welcome_template: Node           # 0.3.1 item 5: an unused copy of the WelcomeOverlay (for Dev "Show welcome")
var _welcome_parent: Node
var _held: Dictionary = {}          # 0.3 item 1: node -> its process_mode before the welcome hold
var _spin_pan_timer: float = 0.0   # 0.1.4 item 11: Spin tapped on the farm view: seconds left of the pan to the second stop


func _ready() -> void:
	_hive = find_child("Hive", true, false) as Hive
	_farm_world = find_child("FarmWorld", true, false) as Node3D
	_farm_ui = find_child("FarmUI", true, false) as FarmUI
	_farm_camera = find_child("Camera3D", false, false) as Camera3D
	_centrifuge = find_child("Centrifuge", true, false) as Centrifuge
	_truck = find_child("Truck", true, false) as Truck
	_crate = find_child("JarCrate", true, false) as Node3D
	_pile = find_child("Pile", true, false) as Pile
	_bees = find_child("Bees", true, false) as Bees
	_zoom_framing = find_child("ZoomFraming", true, false) as Node3D
	_harvest_ui = find_child("HarvestUI", true, false) as HarvestUI
	if not get_viewport().size_changed.is_connected(_on_view_resized):
		get_viewport().size_changed.connect(_on_view_resized)   # 12/6 polish: the Tools circle and the second stop follow a resized window
	_place_tools_button.call_deferred()
	_fork_icon = find_child("ForkIcon", true, false) as FloatingIcon
	if _fork_icon != null and _farm_ui != null and _fork_icon.get_parent() == _farm_ui:
		var fork_anchor: Node = _fork_icon.get_node_or_null(_fork_icon.anchor_path)
		if fork_anchor != null:
			_fork_icon.anchor_path = fork_anchor.get_path()   # absolute, so it still resolves after the reparent below
		_fork_icon.reparent.call_deferred(_farm_ui.get_parent(), false)   # 0.3.3 item 13: like Spin, under FarmUIRoot so it stays when FarmUI hides in the zoom
	_centrifuge_icon = find_child("CentrifugeIcon", true, false) as FloatingIcon
	_sell_icon = find_child("SellIcon", true, false) as FloatingIcon
	if _sell_icon != null:
		UiPadScript.pad_button(_sell_icon, 12.0)   # final UI polish 12/6: "Vendre 12 $" at 38 px sat ~10 px from the pill's end
	var sfx: SfxPlayer = null   # 0.3.4 item 3: Bob's scene node if present (found by type), or one made here
	for child in get_children():
		if child is SfxPlayer:
			sfx = child as SfxPlayer
			break
	if sfx == null:
		sfx = SfxPlayer.new()
		sfx.name = "SfxPlayer"
		add_child(sfx)
	if not get_children().any(func(c: Node) -> bool: return c is MusicPlayer):   # 0.3.4 item 6: the backing-track slot, like SfxPlayer
		var music := MusicPlayer.new()
		music.name = "MusicPlayer"
		add_child(music)
	if not get_children().any(func(c: Node) -> bool: return c is Juice):   # 0.3.5 item 1: the one juice player, a child "Juice" of main (no autoload)
		var juice := Juice.new()
		juice.name = "Juice"
		add_child(juice)
	if GameConfig.dev_mode_enabled():
		var panel := DevPanel.new()
		panel.name = "DevPanel"
		panel.config = Economy.config
		add_child(panel)
		panel.setup(_hive, _truck)
	if _hive == null or _farm_ui == null or _centrifuge == null or _truck == null:
		push_error("main.gd: Hive, FarmUI, Centrifuge or Truck node missing (see Node paths for Bob).")
		return
	if _farm_camera != null:
		_cam_home_pos = _farm_camera.global_position
		_cam_home_size = _farm_camera.size
	_honeycomb = _hive.find_child("Honeycomb", true, false) as Honeycomb
	if _honeycomb != null:
		_honeycomb.cell_scraped.connect(_on_cell_scraped)
		_honeycomb.frame_done.connect(_on_frame_done)
		var fork_prop: UncapFork = find_child("UncapFork", true, false) as UncapFork   # 0.2 item 3 look: follows the drag, hides when it ends
		_fork_prop = fork_prop
		if fork_prop != null:
			_honeycomb.drag_point.connect(fork_prop.follow)
			_honeycomb.drag_ended.connect(fork_prop.release)
			fork_prop.icon_world = _fork_icon_world   # 0.3.3 item 13: grows out of the Harvest circle, returns into it
			fork_prop.out_changed.connect(_on_fork_out)
			fork_prop.arrived.connect(func() -> void: _honeycomb.uncap_footprint())   # a held, still press uncaps on arrival
	else:
		push_warning("main.gd: no Honeycomb node under Hive (see game/specs/0.1-harvest.md, Node paths for Bob).")
	if _pile == null:
		push_warning("main.gd: no Pile node (see game/specs/0.1-harvest.md, Node paths for Bob).")
	if _harvest_ui != null:
		_harvest_ui.back_pressed.connect(back)
	_farm_ui.setup(_hive, _centrifuge, _truck)
	_auto_scraper = find_child("AutoScraper", true, false) as AutoScraper   # 0.4 item 3: Bob's props/auto_scraper.tscn on the hive
	if _auto_scraper != null:
		_auto_scraper.setup(_hive, _centrifuge, _pile)
	_hive.storage_changed.connect(func(_s: float, _o: float) -> void: _refresh_icons())
	_hive.became_full.connect(_refresh_icons)
	_centrifuge.state_changed.connect(_on_centrifuge_state)
	Economy.upgrade_changed.connect(_on_upgrade_changed_motor)   # 0.4 item 2: bound method, no lambda (freed scenes leave no connection)
	motor_owned = Economy.owns_motor()
	_centrifuge.external_jars = true
	_centrifuge.jar_bottled.connect(_on_jar_bottled)
	_centrifuge.jar_requested.connect(_on_jar_requested)
	_centrifuge.bottling_done.connect(_on_bottling_done)
	_truck.load_changed.connect(func(_l: int, _c: int) -> void: _refresh_icons())
	_truck.departed.connect(_refresh_icons)
	_truck.returned.connect(_refresh_icons)
	if _fork_icon != null:
		_fork_icon.pressed.connect(open_zoom)
	if _centrifuge_icon != null:
		_centrifuge_icon.pressed.connect(spin_tapped)
	if _sell_icon != null:
		_sell_icon.pressed.connect(sell)
	_start_save()
	_sync_cell_size()
	_refresh_icons()
	sfx.wire()   # idempotent: connects whatever the player's own _ready could not find yet
	_hold_for_welcome()
	_start_warmup()


## 0.4 item 10: the save node (a child "SaveGame", like Juice) loads the saved farm now, before the welcome screen holds the world.
## `save_game` is public so tests can point `save_path` at a scratch file.
var save_game: SaveGame

func _start_save() -> void:
	save_game = SaveGame.new()
	save_game.name = "SaveGame"
	add_child(save_game)
	save_game.setup(_hive, _centrifuge, _truck, _pile, get_tree().root.find_child("HintBubble", true, false))
	save_game.load_game()


## C17: draws each material once behind the cover (the web loader, or the WelcomeOverlay) so the first swipe and crank don't compile shaders.
const ShaderWarmup := preload("res://scripts/shader_warmup.gd")


func _start_warmup() -> void:
	if not Economy.config.shader_warmup or _farm_camera == null:
		ShaderWarmup.notify_web()   # nothing to wait for: the loader may go
		return
	var warmup: Node3D = ShaderWarmup.new() as Node3D
	warmup.start.call_deferred(_farm_camera)


## 0.3 item 1: with config show_welcome on and a WelcomeOverlay in the scene, the world is idle until it emits play_pressed:
## the farm nodes stop processing (no hive fill, bees hold, no input reaches the farm) and the farm UI hides.
func _hold_for_welcome() -> void:
	var found: Node = find_child("WelcomeOverlay", true, false)
	if found != null and _welcome_template == null:   # 0.3.1 item 5: kept so the Dev button "Show welcome" can bring it back
		_welcome_template = found.duplicate()
		_welcome_parent = found.get_parent()
	if not Economy.config.show_welcome:
		if found != null:
			found.queue_free()
		_show_welcome_back.call_deferred()   # no welcome screen: the launch itself is "Play"
		return
	_welcome = found as WelcomeOverlay
	if _welcome == null:
		push_warning("main.gd: show_welcome is on but main.tscn has no WelcomeOverlay node.")
		return
	_hold_world()


## 0.3.1 item 5 (Dev "Show welcome"): the welcome overlay again, the world idle until Play, as at launch.
func show_welcome() -> void:
	if welcome_active() or _welcome_template == null or not is_instance_valid(_welcome_parent):
		return
	_welcome = _welcome_template.duplicate() as WelcomeOverlay
	_welcome_parent.add_child(_welcome)
	_hold_world()


func _exit_tree() -> void:
	if _welcome_template != null and is_instance_valid(_welcome_template):
		_welcome_template.free()


func _hold_world() -> void:
	_held.clear()
	for node: Node in [_farm_world, _hive, _bees, _truck, _centrifuge, _pile]:
		if node != null and not _held.has(node):
			_held[node] = node.process_mode
			node.process_mode = Node.PROCESS_MODE_DISABLED
	_farm_ui.visible = false
	_welcome.play_pressed.connect(_on_play_pressed)


## 0.3.1 item 4: the hint reads the camera stop (the zoom is the public `zoom`).
func at_second_stop() -> bool:
	return _at_second_stop


func welcome_active() -> bool:
	return _welcome != null and is_instance_valid(_welcome) and not _held.is_empty()


func _on_play_pressed() -> void:
	for node: Node in _held:
		if is_instance_valid(node):
			node.process_mode = _held[node]
	_held.clear()
	_welcome = null
	_farm_ui.visible = true
	_refresh_icons()
	_show_welcome_back()


## 0.4 item 12: after Play, a farm that counted at least welcome_back_min_seconds away shows the sheet (the money is already credited).
func _show_welcome_back() -> void:
	if save_game == null or not WelcomeBackSheet.should_show(save_game.offline_result):
		return
	var sheet: WelcomeBackSheet = find_child("WelcomeBackSheet", true, false) as WelcomeBackSheet
	if sheet != null:
		sheet.show_away(save_game.offline_result)


## 0.1.4 item 5: pile and bucket cells are drawn at the frame cell size (re-read at each zoom, so a Dev panel edit shows).
func _sync_cell_size() -> void:
	var size: float = _hive.frame_cell_world_size() if _hive != null else 0.0
	if size <= 0.0:
		return
	if _pile != null:
		_pile.set_cell_world_size(size)
	if _centrifuge != null:
		_centrifuge.set_cell_world_size(size)


func _process(delta: float) -> void:
	if welcome_active():
		return
	advance(delta)
	# 0.3.1 item 8: no crank turn counts while a panel or sheet (Tools included) covers the view; the dim alone let a tap
	# through at the second stop (T8.1). Only undoes its own block, so the zoom's own crank_enabled = false stands.
	if _centrifuge != null:
		var blocked: bool = zoom == Zoom.NONE and any_panel_open()
		if _farm_ui != null:   # play-test 11/23: the Shop sheet's Close sat on the gear; the gear hides while a panel or sheet is open
			var gear: Control = _farm_ui.find_child("SettingsButton", true, false) as Control
			if gear != null:
				gear.visible = zoom == Zoom.NONE and not _at_second_stop and not blocked
		if blocked and not _panel_blocks_crank:
			_panel_blocks_crank = true
			_centrifuge.crank_enabled = false
		elif not blocked and _panel_blocks_crank:
			_panel_blocks_crank = false
			if zoom == Zoom.NONE:
				_centrifuge.crank_enabled = not _crank_paused
	if _fork_icon != null:
		_fork_icon.disabled = not fork_available()   # the hive fills between state changes
		_fork_icon.view_offset_y = Economy.config.harvest_zoom_offset if zoom != Zoom.NONE else 0.0   # goal 2a: fork circle height in the zoom only
		_fork_icon.view_anchor_world_offset = _fork_zoom_lift()
	if _centrifuge_icon != null:   # 0.1.4 item 22: Spin's per-view size (farm view) and offset (first zoom), live in Dev mode
		var cfg: GameConfig = Economy.config
		_centrifuge_icon.view_visual_px = cfg.spin_farm_visual_px if zoom == Zoom.NONE and not _at_second_stop else -1
		_centrifuge_icon.view_offset_y = cfg.spin_zoom_offset if zoom != Zoom.NONE else (cfg.spin_farm_offset_y if not _at_second_stop else 0.0)
		_centrifuge_icon.view_offset_x = cfg.spin_farm_offset_x if zoom == Zoom.NONE and not _at_second_stop else 0.0
		# 0.3.1 item 6: the drop glyph (100 units square, main.tscn) scales with the drawn circle, so it stays inside it in every view
		var glyph: Node2D = _centrifuge_icon.find_child("SpinGlyph", true, false) as Node2D
		if glyph != null:
			var s: float = _centrifuge_icon.visible_size().x / 100.0
			glyph.scale = Vector2(s, s)
			glyph.position = (_centrifuge_icon.size - Vector2(100.0, 100.0) * s) * 0.5


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _sell_icon != null and _truck != null and _centrifuge != null:
		_refresh_icons()   # 0.3.1 item 7: the Sell price text follows the language at once


# --- the state table: which floating icons show right now ---

## The fork rule (spec step 2): the hive is full, whatever the centrifuge is doing; after a Back, also while any frame has a Capped cell.
func fork_available() -> bool:
	if _hive == null:
		return false
	return _hive.is_full() or (resume_pending and _hive.has_capped_cells())


## Cheap; called on every state change.
func _on_upgrade_changed_motor(_id: String, _lv: int) -> void:
	motor_owned = Economy.owns_motor()
	_refresh_icons()


func _refresh_icons() -> void:
	if _centrifuge == null or _truck == null:
		return
	var on_farm: bool = zoom == Zoom.NONE
	var skip: SkipIcon = _farm_ui.find_child("SkipIcon", true, false) as SkipIcon if _farm_ui != null else null
	if skip != null:
		skip.set_on_farm_view(on_farm and not _at_second_stop and not welcome_active())   # FarmUI stays visible at the second stop
	var pill: Control = _farm_ui.find_child("HabitatPill", true, false) as Control if _farm_ui != null else null
	if pill != null:
		pill.visible = on_farm and not _at_second_stop   # 0.3.1 item 1: the pill shows on the farm view only (designer 2026-11-22)
	var gear: Control = _farm_ui.find_child("SettingsButton", true, false) as Control if _farm_ui != null else null
	if gear != null:
		gear.visible = on_farm and not _at_second_stop   # 0.3.1 item 7: farm view only; Back holds that corner in both zooms
	for j: Node in get_tree().get_nodes_in_group("journal_ui"):
		if j is JournalUI:
			(j as JournalUI).set_farm_view(not _at_second_stop)
	if _fork_icon != null:
		# 0.1.4 item 1: always shown on the farm view (the button is the honey meter); pressable only when the fork rule holds
		# 0.3.3 item 13: also shown in the first zoom (the fork grows out of it); hidden at the second stop (designer 2026-11-06)
		_fork_icon.set_wanted((on_farm or zoom != Zoom.CLOSING) and not _at_second_stop)
		_fork_icon.disabled = not fork_available()
		# in the zoom the circle only shows the fork's home; it must not swallow a press on the combs under it (the rightmost cell)
		_fork_icon.mouse_filter = Control.MOUSE_FILTER_STOP if on_farm else Control.MOUSE_FILTER_IGNORE
	if _centrifuge_icon != null:
		# 0.1.3 play-test (c): also shown during the first zoom (not while it closes: the second stop shows it itself)
		var spin_ok: bool = _centrifuge.state == Centrifuge.State.FULL or ((_crank_paused or _centrifuge.motor_owned()) and _centrifuge.state == Centrifuge.State.CRANKING)   # 0.4 item 2: the icon stays while the motor spins
		_centrifuge_icon.set_wanted((on_farm or zoom != Zoom.CLOSING) and spin_ok and not (_crank_paused and _at_second_stop))
	if _sell_icon != null:
		var can_sell: bool = on_farm and _truck.can_sell()
		_sell_icon.set_wanted(can_sell)
		_sell_icon.text = tr("farm_sell") % _truck.load_value()   # C20: always in the current language, shown or not


func _on_centrifuge_state(state_now: int) -> void:
	if state_now == Centrifuge.State.CRANKING:
		_auto_spin = false
		_set_spin_text_kept(false)
	elif state_now == Centrifuge.State.FULL and _auto_spin and zoom == Zoom.NONE:
		_auto_spin = false
		if not (_at_second_stop or motor_owned):
			_refresh_icons()
			return
		_centrifuge.begin_crank.call_deferred()   # spin mode: the reloaded bucket spins on its own
	_refresh_icons()


## An empty jar flies from the crate to its outlet (0 = nearest the centre), fills and gets its lid there, with its own stream
## (visual; the centrifuge's own timer waits for it). A round calls this once per jar.
func _on_jar_requested(delay: float, outlet: int = 0) -> void:
	var config: GameConfig = Economy.config
	var jar: Node3D = JarFlight.fetch(self, _truck.empties_position(), _centrifuge.outlet_position(outlet), config.jar_fly_seconds,
			config.cell_fly_arc, delay, _centrifuge.spigot_jar_scale(), maxf(_centrifuge.bottling_seconds() - config.jar_fly_seconds, 0.001),
			_centrifuge.outlet_nozzle_position(outlet))
	if jar != null:
		_trips.append(jar)


## A jar is bottled: its jar flies on from its outlet to the truck or the crate (the truck counts it at once).
func _on_jar_bottled(_n: int) -> void:
	var carrier: Node3D = _trips.pop_front() if not _trips.is_empty() else null
	JarFlight.lid_pop(carrier)   # 0.3.5 item 5: the lid pops on as the jar is bottled (null-safe)
	var from: Vector3 = carrier.global_position if is_instance_valid(carrier) and carrier.is_inside_tree() else _centrifuge.spigot_position()
	_truck.receive_jar(from, 0.0, carrier)


## Sell (icon): credits the money, sends the truck off, and the summary shows jars sold, price per jar and the total. Returns the total.
func sell() -> int:
	var jars: int = _truck.loaded_jars
	var total: int = _truck.sell()
	if total > 0:
		var art_level: int = Economy.level("artisanal")
		var artisanal: int = floori(jars * Economy.config.artisanal_value_per_level * art_level) if art_level > 0 else 0
		_farm_ui.show_summary(jars, Economy.jar_value(), total, artisanal)   # 0.4 item 8
	return total


## Bottling finished: the bucket is empty and open (centrifuge.gd lifted its lid), and the pile loads in.
func _on_bottling_done(_jars: int) -> void:
	# 0.1.4 item 7: in spin mode the reloaded bucket spins by itself (no "press Spin" prompt, the spin text stays); with no pile, spin mode exits.
	if _spin_mode:
		if _pile != null and not _pile.is_empty() and _centrifuge.room_cells() > 0:
			_auto_spin = _at_second_stop or motor_owned   # 0.1.4 item 12: the farm view never spins without the motor
			_set_spin_text_kept(_auto_spin)
		else:
			_exit_spin_mode()
	load_pile()


func _set_spin_text_kept(kept: bool) -> void:
	if _farm_ui != null:
		_farm_ui.keep_spin_text = kept


func _exit_spin_mode() -> void:
	_spin_mode = false
	_auto_spin = false
	_set_spin_text_kept(false)
	if _at_second_stop:
		leave_second_stop()


## Spec step 7: pile cells move into the empty, open bucket by themselves, up to its capacity. If that fills the bucket, or no zoom is
## open, the lid goes on; with a zoom open the bucket stays open for the cells still coming.
func load_pile() -> void:
	if _pile == null or _pile.is_empty():
		return
	var n: int = mini(_pile.cells, _centrifuge.room_cells())
	if n <= 0:
		return
	var config: GameConfig = Economy.config
	var flights: int = maxi(1, mini(n, MAX_FLIGHTS))
	var stagger: float = config.pile_load_stagger_seconds
	var lead: float = _centrifuge.seconds_until_lid_open()   # designer 2026-11-23: the lid opens before the pile's combs fly in
	var closes_in: float = lead + config.cell_fly_seconds + stagger * float(flights - 1)
	var from: Vector3 = _pile.landing_position()
	var from_scale: float = _pile.cell_scale()
	var jars: float = _pile.take(n)
	_centrifuge.add_cells(n, jars, closes_in)   # counted at once; closes the lid if it fills
	for j in flights:
		var share: int = n / flights + (1 if j < n % flights else 0)
		CellFlight.launch(self, from, _centrifuge.bucket_mouth_position(), config.cell_fly_seconds, config.cell_fly_arc,
				lead + stagger * float(j), from_scale, _centrifuge.heap_cell_scale(), func() -> void: _centrifuge.land_cells(share))
	if zoom == Zoom.NONE:
		_centrifuge.close_lid(closes_in)
	_refresh_icons()


# --- stage 1: the zoom ---

## The fork was tapped: zoom in on the hive and the centrifuge. Returns false if the fork rule or the frame queue says no.
func open_zoom() -> bool:
	if zoom != Zoom.NONE or _hive == null or not fork_available():
		return false
	_queue.clear()
	for i in _hive.frame_count():
		if _hive.frame_capped_count(i) > 0:
			_queue.append(i)
	if _queue.is_empty():
		return false
	_sync_cell_size()
	_going_back = false
	_leave_second_stop_hud()
	_spin_pending = false
	_spin_pan_timer = 0.0
	zoom = Zoom.OPENING
	_timer = Economy.config.lid_move_seconds()
	_farm_ui.visible = false   # item 15: ShopPanel, its dim and ShopButton sit under FarmUIRoot (shop_ui.gd) and stay in the zoom with shop_layout = 1
	if _harvest_ui != null:
		_harvest_ui.show_zoom()
	_centrifuge.set_holding(false)
	_centrifuge.crank_enabled = false
	_hive.open_lid()
	_move_camera(true)
	if _bees != null and _farm_camera != null:
		_bees.set_avoid(_farm_camera, _rack_box())
	_refresh_icons()
	return true


## The Spin icon. On the farm or at the second stop it starts the crank. In the first zoom (0.1.3c) it ends the zoom like Back (frames not yet
## uncapped stay), pans to the second stop and starts the crank there (_finish_zoom).
func spin_tapped() -> void:
	if zoom == Zoom.NONE:
		if _spin_pan_timer > 0.0:
			return
		if _crank_paused:
			if _farm_camera == null or not is_inside_tree():
				_resume_crank()
				return
			_spin_pan_timer = Economy.config.camera_pan_seconds   # pan back, then the crank resumes (advance)
			_move_camera_to(second_stop_pose(), Economy.config.camera_pan_seconds)
			_enter_second_stop_hud()
			return
		if _centrifuge.state == Centrifuge.State.CRANKING and _centrifuge.motor_owned():
			# 0.4 item 2: the motor is spinning; a tap pans to the second stop to watch (no crank to start)
			if not _at_second_stop and _farm_camera != null and is_inside_tree():
				_move_camera_to(second_stop_pose(), Economy.config.camera_pan_seconds)
				_enter_second_stop_hud()
			return
		if _centrifuge.state != Centrifuge.State.FULL:
			return
		if _at_second_stop or _farm_camera == null or not is_inside_tree():
			_spin_mode = true
			_centrifuge.begin_crank()
			return
		# 0.1.4 item 11: from the farm view the camera pans to the second stop, then the crank starts there
		_spin_pan_timer = Economy.config.camera_pan_seconds
		_move_camera_to(second_stop_pose(), Economy.config.camera_pan_seconds)
		_enter_second_stop_hud()
	elif zoom != Zoom.CLOSING and zoom != Zoom.BACK_LOWERING and (_centrifuge.state == Centrifuge.State.FULL \
			or (_crank_paused and _centrifuge.state == Centrifuge.State.CRANKING)):
		# play-test 11/23: Spin shows in the zoom for a paused crank too (_refresh_icons spin_ok), so it must work there:
		# the zoom closes to the second stop and _finish_zoom resumes the crank (begin_crank ignores a batch already cranking)
		_spin_pending = true
		back()   # a zoom already closing on its own (CLOSE_DELAY) needs nothing more: it pans because the bucket is full


## Back: the risen frame sinks keeping its state, the hive lid goes back on and the camera zooms out.
## The fork stays available while any frame has Capped cells (resume_pending).
func back() -> void:
	_close_shop_sheet()   # 0.2 item 15: Back with the sheet open closes it at once, in the zoom and at the second stop
	match zoom:
		Zoom.NONE:
			leave_second_stop()
		Zoom.OPENING:
			_going_back = true
			zoom = Zoom.BACK_LOWERING
			_timer = 0.0
		Zoom.RISING, Zoom.WORKING:
			_going_back = true
			_hive.lower_frame()
			zoom = Zoom.BACK_LOWERING
			_timer = Economy.config.slide_seconds
		Zoom.LOWERING:
			_going_back = true   # the frame is already sinking; the zoom ends when it is down


const TOOLS_RIGHT: float = 24.0    # the Tools circle's inset from the right edge (scene: 720 - 696)
const TOOLS_BOTTOM: float = 232.0  # and from the bottom (scene: 1280 - 1048), kept at any window size


## 12/6 polish: the window changed shape. The Tools circle keeps its corner inset; at the second stop the camera re-frames at once.
func _on_view_resized() -> void:
	_place_tools_button()
	if _at_second_stop and zoom == Zoom.NONE and _spin_pan_timer <= 0.0 and _farm_camera != null:
		if _cam_tween != null and _cam_tween.is_valid():
			_cam_tween.kill()
		var pose: Dictionary = second_stop_pose()
		_farm_camera.global_position = pose["position"]
		_farm_camera.size = pose["size"]


func _place_tools_button() -> void:
	var tb: Control = find_child("ToolsButton", true, false) as Control   # contract: optional (Bob's node; absent in older scenes)
	if tb == null:
		return
	var view: Vector2 = _view_px()
	tb.position = Vector2(view.x - TOOLS_RIGHT - tb.size.x, view.y - TOOLS_BOTTOM - tb.size.y)


## Timers of the zoom sequence, separate from _process so a headless test can step them.
func advance(delta: float) -> void:
	if _auto_scraper != null:
		_auto_scraper.advance(delta, zoom != Zoom.NONE)   # 0.4 item 3: opening the zoom pauses it
	if _spin_pan_timer > 0.0:
		_spin_pan_timer -= delta
		if _spin_pan_timer <= 0.0:
			_spin_pan_timer = 0.0
			if _crank_paused:
				_resume_crank()
			else:
				_spin_mode = true
				_centrifuge.begin_crank()
	if zoom == Zoom.NONE or zoom == Zoom.WORKING:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	match zoom:
		Zoom.OPENING:
			if not _raise_next():
				_begin_close_delay()
		Zoom.RISING:
			zoom = Zoom.WORKING
		Zoom.LOWERING:
			if _going_back:
				_start_closing(false)
			elif not _raise_next():   # a bucket that fills mid-zoom does not end it: finish every frame (the extra cells go to the pile), then pan
				_begin_close_delay()
		Zoom.CLOSE_DELAY:
			_start_closing(true)
		Zoom.BACK_LOWERING:
			_start_closing(false)
		Zoom.CLOSING:
			_finish_zoom()


## The hive's world box with room above for the risen frame (frame_rise, in hive units): what bees keep off while the zoom is open.
func _rack_box() -> AABB:
	var box := AABB()
	var first: bool = true
	# 0.3.5 play-test row 5b: only the frames (FrameBars) and the comb cells (Honeycomb) count, never the body, stand or lid, which always
	# cover the hive's origin (the bees' home) and made every homeward bee pile up at the box's edge.
	var roots: Array[Node] = []
	for root_name in ["FrameBars", "Honeycomb"]:
		var r: Node = _hive.find_child(root_name, true, false)
		if r != null:
			roots.append(r)
	for r in roots:
		for node in r.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = node as MeshInstance3D
			if mi.mesh == null:
				continue
			var b: AABB = mi.global_transform * mi.mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
	if first:
		box = AABB(_hive.global_position - Vector3(1.0, 0.0, 1.0), Vector3(2.0, 1.0, 2.0))
	var rise: float = Economy.config.current_frame_rise() *_hive.global_transform.basis.get_scale().y
	box = box.merge(AABB(box.position + Vector3.UP * rise, box.size))
	return box


## Raises the next queued frame that still has Capped cells. False when the queue is exhausted.
func _raise_next() -> bool:
	while not _queue.is_empty():
		var index: int = _queue.pop_front()
		if _hive.frame_capped_count(index) > 0:
			_hive.raise_frame(index)
			zoom = Zoom.RISING
			_timer = Economy.config.slide_seconds
			return true
	return false


func _begin_close_delay() -> void:
	zoom = Zoom.CLOSE_DELAY
	_timer = Economy.config.close_delay_seconds
	if _harvest_ui != null:
		_harvest_ui.show_done()


## The last frame's cells have all left it: it sinks, then the next frame rises or the zoom closes.
func _on_frame_done() -> void:
	if zoom != Zoom.RISING and zoom != Zoom.WORKING:
		return
	_hive.lower_frame()   # 0.3.3 item 13 (designer 12/3): a frame ending mid-press leaves the fork out; only the release or the zoom's end returns it
	zoom = Zoom.LOWERING
	_timer = Economy.config.slide_seconds


## Hive lid back on, camera out, and the bucket's lid on if it is open with cells in it (spec step 3, either way the zoom ends).
func _start_closing(on_own: bool) -> void:
	zoom = Zoom.CLOSING
	_close_shop_sheet()   # 0.2 item 15: leaving the zoom (Back or on its own) closes an open Shop sheet
	_timer = maxf(Economy.config.zoom_seconds, Economy.config.lid_move_seconds())
	resume_pending = not on_own   # all frames done: nothing left to resume
	_hive.close_lid()
	_centrifuge.close_lid()
	_closing_to_second = _spin_pending   # 0.2 item 9: only a Spin tap sends the camera to the second stop; a full bucket does not
	if _closing_to_second:
		_timer = maxf(Economy.config.camera_pan_seconds, Economy.config.lid_move_seconds())
		_move_camera_to(second_stop_pose(), Economy.config.camera_pan_seconds)
	else:
		_move_camera(false)
	_refresh_icons()


## 0.3 item 5: the victory may show only on the farm view: no zoom (so no harvest or uncap drag), not at the second stop, no Shop sheet,
## no welcome hold, no panel open (0.3.1 item 7: any_panel_open(), so the Journal and Settings panels also hold the victory).
func farm_view_idle() -> bool:
	if zoom != Zoom.NONE or _at_second_stop or welcome_active():
		return false
	return not any_panel_open()


## 0.3.1 item 7: the one "a panel covers the farm view" check: a member of the group modal_panels is open, or the Shop or Tools sheet is.
## `ignore_shop` leaves the Shop sheet out (the hint shows hint_plant over it); the Tools sheet still counts.
func any_panel_open(ignore_shop: bool = false) -> bool:
	for node: Node in get_tree().get_nodes_in_group(ModalPanel.GROUP):
		if node.has_method("is_open"):
			if bool(node.call("is_open")):
				return true
		elif node is CanvasItem and (node as CanvasItem).visible:
			return true
	if _shop_cache == null or not is_instance_valid(_shop_cache):
		_shop_cache = find_child("ShopPanel", true, false) as ShopUI
	var shop: ShopUI = _shop_cache
	if shop == null:
		return false
	return shop.is_tools_open() if ignore_shop else shop.is_sheet_open()


func _close_shop_sheet() -> void:
	var shop: ShopUI = find_child("ShopPanel", true, false) as ShopUI
	if shop != null and shop.is_sheet_open():
		shop.set_sheet_open(false)


func _finish_zoom() -> void:
	_close_shop_sheet()
	zoom = Zoom.NONE
	_going_back = false
	_queue.clear()
	_farm_ui.visible = true
	if _bees != null:
		_bees.clear_avoid()
	_centrifuge.crank_enabled = not _crank_paused
	_return_fork_to_icon()
	if _closing_to_second:
		_closing_to_second = false
		_enter_second_stop_hud()
		_resume_crank()
	elif _harvest_ui != null:
		_harvest_ui.hide_zoom()
	_refresh_icons()
	if _spin_pending:
		_spin_pending = false
		_spin_mode = true
		_centrifuge.begin_crank()


## 0.2 item 10: a fork still on screen when the zoom ends flies into the Harvest icon's spot, shrinking, then hides.
func _return_fork_to_icon() -> void:
	if _fork_prop == null or not _fork_prop.visible:
		return
	var target: Vector3 = _fork_icon_world()
	if target != Vector3.INF:
		_fork_prop.return_to(target)


## 0.4 item 6: in the zoom the Harvest circle's anchor rides up by how much higher a deep frame rises than a standard one (0 otherwise),
## so the circle stays clear above the risen frame's top cells (the ForkAnchor is fixed at the standard frame's height).
func _fork_zoom_lift() -> Vector3:
	if zoom == Zoom.NONE or _hive == null:
		return Vector3.ZERO
	var cfg: GameConfig = Economy.config
	return Vector3.UP * maxf(cfg.current_frame_rise() - cfg.frame_rise, 0.0) * _hive.global_transform.basis.get_scale().y


## 0.3.3 item 13: the Harvest circle's centre in world space at the fork's current depth (INF when there is no circle or camera).
func _fork_icon_world() -> Vector3:
	if _fork_prop == null or _farm_camera == null or _fork_icon == null:
		return Vector3.INF
	_fork_icon.view_offset_y = Economy.config.harvest_zoom_offset if zoom != Zoom.NONE else 0.0   # goal 2a: at zoom end the return target is the farm spot, not the zoom's (line 260 runs later)
	_fork_icon.view_anchor_world_offset = _fork_zoom_lift()
	_fork_icon.place()   # the icon is not placed while unwanted (zoom closing): its rect would be last zoom's, not the farm view's
	var screen_pt: Vector2 = _fork_icon.get_global_rect().get_center()
	var depth: float = maxf((_fork_prop.global_position - _farm_camera.global_position).dot(-_farm_camera.global_transform.basis.z), 0.1)
	if not _fork_prop.visible:   # not out yet: the fork's rest depth is where the combs are, so use the hive's
		depth = maxf((_hive.global_position - _farm_camera.global_position).dot(-_farm_camera.global_transform.basis.z), 0.1)
	return _farm_camera.project_position(screen_pt, depth)


## The circle shows empty (no fork glyph) while the fork is out; the honey fill stays.
func _on_fork_out(is_out: bool) -> void:
	if _fork_icon == null:
		return
	var glyph: CanvasItem = _fork_icon.find_child("ForkGlyph", true, false) as CanvasItem
	if glyph != null:
		glyph.visible = not is_out


## A scraped cell: its jar value already left the hive. It goes to the bucket if the bucket is open with room, otherwise to the pile.
func _on_cell_scraped(cell: int, jar_value: float, _world_position: Vector3) -> void:
	if _honeycomb == null:
		return
	if _centrifuge.accepts_cells():
		_centrifuge.add_cells(1, jar_value)
		_honeycomb.assign_flight(cell, _centrifuge.bucket_mouth_position(), _centrifuge.heap_cell_scale(),
				func() -> void: _centrifuge.land_cells(1))
	elif _pile != null:
		_pile.add(1, jar_value)
		_honeycomb.assign_flight(cell, _pile.landing_position(), _pile.cell_scale(), func() -> void: _pile.land(1))


# --- the camera: the farm camera tweens its position and size to the framing and back; no panning ---

## Ortho size at the zoom: the config override if above 0, else the ZoomFraming marker's metadata "zoom_size" (Bob sets it).
func zoom_size() -> float:
	if Economy.config.zoom_size > 0.0:
		return Economy.config.current_zoom_size()   # 0.4 item 6: deep_frame_zoom_size from Deep Frame level 1
	if _zoom_framing != null and _zoom_framing.has_meta("zoom_size"):
		return float(_zoom_framing.get_meta("zoom_size"))
	CellFlight.warn_once("zoom_size", "main.gd: no zoom_size (config 0 and no metadata on ZoomFraming): zooming to half the farm size.")
	return _cam_home_size * 0.5


## The camera position at the zoom: the farm camera's own angle, moved so ZoomFraming is where it looks.
func zoom_position() -> Vector3:
	if _zoom_framing == null or _farm_camera == null:
		return _cam_home_pos
	var forward: Vector3 = -_farm_camera.global_transform.basis.z
	var distance: float = (_zoom_framing.global_position - _cam_home_pos).dot(forward)
	return _zoom_framing.global_position - forward * distance


func _move_camera(zoom_in: bool) -> void:
	if _farm_camera == null:
		return
	_move_camera_to({"position": zoom_position() if zoom_in else _cam_home_pos, "size": zoom_size() if zoom_in else _cam_home_size},
			Economy.config.zoom_seconds)


## Tweens the farm camera to a pose ({position, size}) over `seconds` (the tween runs on the engine clock, so Engine.time_scale speeds it).
func _move_camera_to(pose: Dictionary, seconds: float) -> void:
	if _farm_camera == null:
		return
	var target_pos: Vector3 = pose["position"]
	var target_size: float = pose["size"]
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	if not is_inside_tree():
		_farm_camera.global_position = target_pos
		_farm_camera.size = target_size
		return
	_cam_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_property(_farm_camera, "global_position", target_pos, seconds)
	_cam_tween.tween_property(_farm_camera, "size", target_size, seconds)


# --- the second camera stop (0.1.3 item 2): centrifuge, crate and truck framed at pan_zoom_size, the hive partly in the upper-right ---


## Back at the second stop: the camera returns to the farm view.
func leave_second_stop() -> void:
	if not _at_second_stop or zoom != Zoom.NONE:
		return
	_spin_pan_timer = 0.0
	if _centrifuge != null and _centrifuge.state == Centrifuge.State.CRANKING:
		_crank_paused = true   # 0.1.4 item 15: no turn counts off the second stop; progress is kept
		_centrifuge.crank_enabled = false
	elif _centrifuge != null:
		_centrifuge.cancel_queued_crank()   # row 20: a crank queued behind the landing lid must not start off the second stop
	_leave_second_stop_hud()
	if _harvest_ui != null:
		_harvest_ui.hide_zoom()
	_move_camera(false)
	_refresh_icons()


## 0.1.4 item 15: the camera is at the second stop again: a paused crank resumes where it stopped.
func _resume_crank() -> void:
	if not _crank_paused:
		return
	_crank_paused = false
	_centrifuge.crank_enabled = true
	_refresh_icons()


func _view_px() -> Vector2:
	return get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(720.0, 1280.0)


## World box of every visible mesh under `node`, moved by `shift`.
func _mesh_box(node: Node3D, shift: Vector3 = Vector3.ZERO) -> AABB:
	var box := AABB()
	var first: bool = true
	for found in node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = found as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var b: AABB = mi.global_transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return AABB(node.global_position, Vector3.ZERO)
	box.position += shift
	return box


## The box's footprint on the camera plane: x along the camera's right, y along its up (world units).
func _plane_rect(box: AABB, right: Vector3, up: Vector3) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in 8:
		var p: Vector3 = box.get_endpoint(i)
		var q := Vector2(p.dot(right), p.dot(up))
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	return Rect2(lo, hi - lo)


## The second stop's camera, from the objects' rects (no marker): {position, size, plane_x, plane_y, fits}. The framed rect (centrifuge, crate
## and the truck at home) grows by config.pan_margin of the view, sits at the view's lower-left above the shop panel, and the rest of
## the view (upper-right) shows the hive. `fits` is false when pan_zoom_size is too small for the rect (warns once).
func second_stop_pose() -> Dictionary:
	var config: GameConfig = Economy.config
	var size: float = config.pan_zoom_size
	if _farm_camera == null or _centrifuge == null or _truck == null:
		return {"position": _cam_home_pos, "size": size, "plane_x": 0.0, "plane_y": 0.0, "fits": false}
	var right: Vector3 = _farm_camera.global_basis.x
	var up: Vector3 = _farm_camera.global_basis.y
	var view: Vector2 = _view_px()
	var aspect: float = view.x / view.y
	var rect: Rect2 = _plane_rect(_mesh_box(_centrifuge), right, up)
	if _crate != null:
		rect = rect.merge(_plane_rect(_mesh_box(_crate), right, up))
	rect = rect.merge(_plane_rect(_mesh_box(_truck, _truck.home_global_position() - _truck.global_position), right, up))
	rect = rect.grow_individual(config.pan_margin * size * aspect, config.pan_margin * size, config.pan_margin * size * aspect, config.pan_margin * size)
	var shop: Control = find_child("ShopPanel", true, false) as Control
	var shop_share: float = clampf((view.y - shop.global_position.y) / view.y, 0.0, 0.9) if shop != null and shop.visible and not shop.top_level else 0.0   # item 14: a hidden or open sheet takes no farm room
	var width: float = size * aspect
	var fits: bool = rect.size.x <= width and rect.size.y <= size * (1.0 - shop_share)
	if not fits:
		CellFlight.warn_once("pan_zoom_size", "main.gd: pan_zoom_size %.3f is too small for the centrifuge, crate and truck plus pan_margin (needs %.3f)." % [size, maxf(rect.size.x / aspect, rect.size.y / (1.0 - shop_share))])
	# 12/6 polish: the composition is laid out for a 9:16 view; a wider window adds its extra width evenly on both sides
	var base_width: float = size * minf(aspect, 720.0 / 1280.0)
	var plane_x: float = rect.position.x + base_width * 0.5                  # view centre on the camera plane
	var plane_y: float = rect.position.y - shop_share * size + size * 0.5
	var home_x: float = _cam_home_pos.dot(right)
	var home_y: float = _cam_home_pos.dot(up)
	return {"position": _cam_home_pos + right * (plane_x - home_x) + up * (plane_y - home_y), "size": size,
			"plane_x": plane_x, "plane_y": plane_y, "fits": fits}


## Where a world point lands on screen (px) when the camera sits at `pose`.
func _pose_screen(point: Vector3, pose: Dictionary) -> Vector2:
	var view: Vector2 = _view_px()
	var size: float = pose["size"]
	var u: float = point.dot(_farm_camera.global_basis.x) - float(pose["plane_x"])
	var v: float = point.dot(_farm_camera.global_basis.y) - float(pose["plane_y"])
	return Vector2((u / (size * view.x / view.y) + 0.5) * view.x, (0.5 - v / size) * view.y)


func _screen_rect(box: AABB, pose: Dictionary) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in 8:
		var q: Vector2 = _pose_screen(box.get_endpoint(i), pose)
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	return Rect2(lo, hi - lo)


## The camera has arrived at the second stop: Back shows, the Hive bar stops left of the hive, Harvest sits below the hive and Spin left of the
## centrifuge (every position from the objects' screen rects, so nothing covers either).
func _enter_second_stop_hud() -> void:
	_at_second_stop = true
	_farm_ui.on_spin_screen = true
	_refresh_icons()   # hides Harvest here
	if _harvest_ui != null:
		_harvest_ui.show_pan()
	var pose: Dictionary = second_stop_pose()
	var view: Vector2 = _view_px()
	var gap: float = Economy.config.pan_margin * view.y
	var screen := Rect2(Vector2.ZERO, view)
	var hive_rect: Rect2 = _screen_rect(_mesh_box(_hive), pose).intersection(screen)
	var cen_rect: Rect2 = _screen_rect(_mesh_box(_centrifuge), pose)
	_farm_ui.fit_top_info([hive_rect, cen_rect] as Array[Rect2], gap)
	# Back stays where the scene puts it: top-right, fixed (0.1.4 item 3); nothing moves it here.


func _leave_second_stop_hud() -> void:
	_at_second_stop = false
	_refresh_icons()   # Harvest was hidden at the second stop; the state table shows it again
	if _farm_ui != null:
		_farm_ui.on_spin_screen = false
		_farm_ui.restore_top_info()
