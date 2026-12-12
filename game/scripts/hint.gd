# Implements 0.3.1 item 4 (game/specs/0.3.1-playtest-fixes.md): the first-time hint. `HintBubble` (FarmUIRoot) is a small panel with one
# line (HintBubbleLabel), a Skip button (HintSkipButton, key hint_skip) and a tail (HintTail) that points at the target of the current step.
# The hint follows the game's state, not a script of taps: each frame it shows the first step whose condition holds and that is not
# done. It starts once the welcome overlay is gone (play_pressed), ends for good when the first patch is planted or on Skip, and
# `config.show_hint` (read when used) turns it off. Texts are the hint_* rows of game/translations/journal.csv (content/first-time-hint.md).
# State pattern (PATTERNS.md): WAITING -> ACTIVE -> DONE through one _set_state. The bubble only reads game state; nothing here
# changes the game.
class_name HintBubble
extends Control

const MainScript := preload("res://scripts/main.gd")

enum State { WAITING, ACTIVE, DONE }
enum Step { NONE, HABITAT, WAIT, HARVEST, UNCAP, SPIN, CRANK, SELL, SHOP, PLANT }

## The translation key of each Step (index = Step value). 0.3.3 item 16: hint_habitat opens the walk.
const STEP_KEYS: Array[String] = ["", "hint_habitat", "hint_wait", "hint_harvest", "hint_uncap", "hint_spin", "hint_crank", "hint_sell", "hint_shop", "hint_plant"]
const SKIP_KEY: String = "hint_skip"
const NEXT_KEY: String = "hint_next"
const PLANT_ID: String = "plant_patch"
const DRAW_Z: int = 60   # above the Shop sheet (z 51) and its dim (z 50): hint_plant draws over the sheet
const TAIL_MIN_EDGE: float = 32.0   # the tail's half width (its polygon is 64 px wide): keeps it on the panel

var state: int = State.WAITING
var step: int = Step.NONE

var _main: Node
var _label: Label
var _skip: Button
var _tail: Polygon2D
var _tail_h: float = 44.0
var _nodes: Dictionary = {}          # name -> Node, looked up once and re-found when freed
var _blocked: Dictionary = {}        # source -> true: other panels that hide the bubble (e.g. the Tools sheet, item 8)
var _shown_key: String = ""
var _dismissed: Dictionary = {}      # Step -> true: ended with Next (0.3.3 item 24); cleared by replay
var _next: Button
# progress seen this farm (a step is done once its outcome was seen; cleared by replay)
var _fork_seen: bool = false         # the Harvest icon has been pressable
var _spin_reached: bool = false      # the bucket has been full: Harvest and uncap are done
var _crank_started: bool = false     # the crank was started: Spin is done
var _crank_turned: bool = false      # a crank turn was counted: the crank step is done
var _sold: bool = false              # the first sale happened (a fact about the farm, kept by replay)
# 0.3.3 item 16: hint_habitat ends on a tap or after hint_habitat_seconds of showing (the timer only runs while the bubble shows)
var _habitat_done: bool = false
var _glow_t: float = 0.0   # seconds the hint has run, for the glow's pulse
var _plant_last_rect: Rect2 = Rect2()   # hint_plant's target last frame: the bubble waits while the sliding sheet moves it
var _habitat_t: float = 0.0
var _glow: Panel                     # honey glow around HabitatPill while hint_habitat shows
var _glow_style: StyleBoxFlat
const HONEY_GLOW: Color = Color(1.0, 0.76, 0.12, 1.0)   # the Harvest fill's honey colour (HarvestFill in main.tscn)


func _ready() -> void:
	z_index = DRAW_Z
	visible = false
	_label = find_child("HintBubbleLabel", true, false) as Label   # 0.3.1 item 7: HintLabel is the zoom's instruction (unique names)
	_skip = find_child("HintSkipButton", true, false) as Button
	_tail = find_child("HintTail", true, false) as Polygon2D
	if _tail != null:
		_tail_h = 0.0
		for p: Vector2 in _tail.polygon:
			_tail_h = maxf(_tail_h, p.y)
	if _skip != null:
		_skip.pressed.connect(skip)
	_next = find_child("HintNextButton", true, false) as Button
	if _next != null:
		_next.pressed.connect(next_step)
	_main = owner
	_to_popup_layer.call_deferred()
	_make_glow()
	var truck: Truck = _find("Truck") as Truck
	if truck != null:
		truck.sold.connect(func() -> void: _sold = true)   # at the sale, not the departure: the truck waits for jars in flight
	_watch_covers.call_deferred()
	Economy.upgrade_changed.connect(_on_upgrade_changed)   # bound method: Godot disconnects it when this node frees


func _on_upgrade_changed(id: String, level: int) -> void:
	if id == PLANT_ID and level >= 1 and state != State.DONE:
		_set_state(State.DONE)


# Item 23: the Shop sheet moved to PopupLayer (layer 60), so the hint_plant bubble that draws over it moves there too, as its last child.
func _to_popup_layer() -> void:
	var popup: Node = get_tree().root.find_child("PopupLayer", true, false)
	if popup == null or get_parent() == popup:
		return
	reparent(popup, false)
	popup.move_child(self, popup.get_child_count() - 1)
	# PopupLayer sits before FarmUIRoot in the tree, so without this the bubble placed itself before farm_ui.gd showed a toast that frame.
	process_priority = 1


# 0.3.1 item 4: a panel or the victory overlay opens in the input phase or another node's _process; the bubble hides on that change,
# not a frame later in its own _process (it drew one frame over the Journal and the victory).
func _watch_covers() -> void:
	if _main == null:
		return
	for p: Node in _main.find_children("*", "ModalPanel", true, false):
		(p as CanvasItem).visibility_changed.connect(_on_cover_changed)
	var victory: VictoryOverlay = _find("VictoryOverlay") as VictoryOverlay
	if victory != null:
		victory.visibility_changed.connect(_on_cover_changed)


func _on_cover_changed() -> void:
	if visible and _main != null and _covered():
		_hide()


# --- state ---

func _set_state(next: int) -> void:
	if next == state:
		return
	if state == State.ACTIVE:   # exit: the bubble goes away
		_hide()
	state = next
	if next == State.ACTIVE:
		_shown_key = ""
	elif next == State.DONE:
		step = Step.NONE


## Skip (button): the hint ends for good.
func skip() -> void:
	_habitat_done = true   # Skip ends the whole walk, hint_habitat included; replay starts at the step that fits
	_set_state(State.DONE)


## 0.3.3 item 24, Next button (HintNextButton): ends the step showing and moves on, as if its action were done; on the last
## step (hint_plant) it ends the walk as finishing it does.
func next_step() -> void:
	if step == Step.NONE or not visible:
		return
	if step == Step.PLANT:
		_set_state(State.DONE)
		return
	if step == Step.HABITAT:
		_habitat_done = true
	_dismissed[step] = true
	_hide()


## Dev "Replay hint": starts again at the step that fits where the player now is.
func replay() -> void:
	_dismissed.clear()
	_fork_seen = false
	_spin_reached = false
	_crank_started = false
	_crank_turned = false
	state = State.WAITING
	step = Step.NONE
	_hide()


## 0.4 item 10 (save_game.gd): whether the first-time hint has ended.
func save_state() -> Dictionary:
	return {"done": state == State.DONE}


func load_state(d: Dictionary) -> void:
	if bool(d.get("done", false)):
		_set_state(State.DONE)


## Another panel (the Tools sheet) hides the bubble while `on`.
func set_blocked(source: StringName, on: bool) -> void:
	if on:
		_blocked[source] = true
	else:
		_blocked.erase(source)


## The translation key of the step showing now ("" when no bubble shows).
func step_key() -> String:
	return STEP_KEYS[step] if visible else ""


## 0.3.3 item 16: a tap on the bubble ends hint_habitat (the Skip button ends the whole walk).
## C20: read in _input and never accepted, so the bubble never takes a tap meant for a button under it (the Settings gear).
func _unhandled_input(event: InputEvent) -> void:
	if step != Step.HABITAT or not visible:
		return
	var pos: Vector2 = Vector2.INF
	if event is InputEventMouseButton and event.pressed:   # touch arrives as an emulated mouse click, which a button consumes
		pos = (event as InputEventMouseButton).position
	if pos != Vector2.INF and get_global_rect().has_point(pos):
		_habitat_done = true


## The glow: a border-only honey panel (top level, laid over HabitatPill's rect each frame), pulsing its alpha.
func _make_glow() -> void:
	_glow = Panel.new()
	_glow.name = "HabitatGlow"
	_glow.add_to_group("habitat_glow")   # habitat_pill.gd skips its bounce while this shows (0.3.5 item 8)
	_glow.top_level = true
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.visible = false
	_glow_style = StyleBoxFlat.new()
	_glow_style.bg_color = Color(HONEY_GLOW, 0.0)
	_glow_style.border_color = HONEY_GLOW
	_glow_style.set_border_width_all(6)
	_glow_style.set_corner_radius_all(40)
	_glow_style.anti_aliasing = true
	_glow_style.shadow_color = Color(HONEY_GLOW, 0.6)
	_glow_style.shadow_size = 18
	_glow.add_theme_stylebox_override("panel", _glow_style)
	add_child(_glow)


func _update_glow(on: bool, target: Rect2, cfg: GameConfig) -> void:
	if _glow == null:
		return
	_glow.visible = on
	if not on:
		return
	var pad: float = 8.0
	_glow.global_position = target.position - Vector2(pad, pad)
	_glow.size = target.size + Vector2(pad, pad) * 2.0
	var period: float = maxf(cfg.hint_glow_pulse_seconds, 0.1)
	_glow.modulate.a = 0.55 + 0.45 * (0.5 + 0.5 * sin(_glow_t * TAU / period))   # game time, not the wall clock (time scale, pause)


func _hide() -> void:
	_update_glow(false, Rect2(), Economy.config)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	step = Step.NONE
	_shown_key = ""


func _process(delta: float) -> void:
	if _main == null or not _main.has_method("welcome_active"):
		return
	var cfg: GameConfig = Economy.config
	if state == State.DONE or not cfg.show_hint or bool(_main.call("welcome_active")):
		if visible:
			_hide()
		return
	if Economy.level(PLANT_ID) >= 1:
		_set_state(State.DONE)
		return
	if state == State.WAITING:
		_set_state(State.ACTIVE)
	_observe()
	var next: int = _current_step()
	if next == Step.NONE or _covered():
		if visible:
			_hide()
		return
	var target: Rect2 = _target_rect(next)
	# 0.3.5 item 7: while the Shop sheet slides up, the plant row/tab moves after this _process (tweens step last) and starts below the view,
	# so a bubble placed on it lags onto it: show hint_plant only once its target is wholly on screen and stood still for a frame
	if next == Step.PLANT:
		var moving: bool = target != _plant_last_rect
		_plant_last_rect = target
		if moving or not get_viewport_rect().encloses(target):
			target = Rect2()
	if target.size == Vector2.ZERO:
		if visible:
			_hide()
		return
	step = next
	if _shown_key != STEP_KEYS[next]:
		_shown_key = STEP_KEYS[next]
		_apply_text()
		if SfxPlayer.instance != null:   # 0.3.4 item 3: each hint step has its own variant (step index modulo 6)
			SfxPlayer.instance.play_variant("hint_appear", (next - 1) % 6)
	visible = true
	_place(target, cfg)
	if next == Step.HABITAT:
		_habitat_t += delta
		if _habitat_t >= cfg.hint_habitat_seconds:
			_habitat_done = true
	_glow_t += delta
	_update_glow(next == Step.HABITAT, target, cfg)
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # hint_habitat's ending tap is read in _input, so buttons under the bubble still get taps


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _label != null:
		_apply_text()


func _apply_text() -> void:
	if _label != null and step != Step.NONE:
		_label.text = tr(STEP_KEYS[step])
	if _skip != null:
		_skip.text = tr(SKIP_KEY)
	if _next != null:
		_next.text = tr(NEXT_KEY)


# --- what the game is doing ---

func _find(node_name: String) -> Node:
	var cached: Node = _nodes.get(node_name) as Node
	if cached == null or not is_instance_valid(cached):
		cached = _main.find_child(node_name, true, false) if _main != null else null
		_nodes[node_name] = cached
	return cached


func _fork_available() -> bool:
	return bool(_main.call("fork_available"))


func _observe() -> void:
	if _fork_available():
		_fork_seen = true
	var c: Centrifuge = _find("Centrifuge") as Centrifuge
	if c == null:
		return
	if c.state >= Centrifuge.State.FULL:
		_spin_reached = true
		_fork_seen = true
	if c.state == Centrifuge.State.CRANKING:
		_crank_started = true
		if c.turns_counted > 0:
			_crank_turned = true


func _shop_open() -> bool:
	var shop: ShopUI = _find("ShopPanel") as ShopUI
	return shop != null and shop.is_sheet_open()


func _icon_shows(icon_name: String) -> bool:
	var icon: FloatingIcon = _find(icon_name) as FloatingIcon
	return icon != null and icon.is_wanted() and icon.is_visible_in_tree()


## Any open panel (main.gd any_panel_open(); the Shop sheet is left out, hint_plant shows over it), the victory overlay and any
## set_blocked() source hide the bubble.
func _covered() -> bool:
	if not _blocked.is_empty():
		return true
	if bool(_main.call("any_panel_open", true)):
		return true
	if int(_main.get("zoom")) == MainScript.Zoom.CLOSE_DELAY:
		return true   # item 8/21: the zoom's HintLabel (zoom_all_uncapped) shows now; the bubble stays off it
	var victory: VictoryOverlay = _find("VictoryOverlay") as VictoryOverlay
	return victory != null and victory.is_showing()


## The first step whose condition holds and that is not done, in the spec's order; with the Shop sheet open only hint_plant.
func _current_step() -> int:
	if _shop_open():
		return Step.PLANT   # the last step: Next ends the walk, so it is never dismissed
	var zoom: int = int(_main.get("zoom"))
	var second: bool = bool(_main.call("at_second_stop"))
	if not _habitat_done and (zoom != MainScript.Zoom.NONE or second):
		_habitat_done = true   # designer, 2026-12-01: opening a zoom before hint_habitat ends counts it done; the walk goes on
	if not _habitat_done:
		return Step.HABITAT   # 0.3.3 item 16: first in the walk, from the moment the welcome closes
	var farm_view: bool = zoom == MainScript.Zoom.NONE and not second
	var fork_ok: bool = _fork_available()
	if not _fork_seen and farm_view and not fork_ok and not _dismissed.has(Step.WAIT):
		return Step.WAIT
	if not _spin_reached and farm_view and fork_ok and not _dismissed.has(Step.HARVEST):
		return Step.HARVEST
	var hive: Hive = _find("Hive") as Hive
	if not _spin_reached and hive != null and hive.has_capped_cells() and not _dismissed.has(Step.UNCAP) \
			and (zoom == MainScript.Zoom.OPENING or zoom == MainScript.Zoom.RISING or zoom == MainScript.Zoom.WORKING):
		return Step.UNCAP
	if not _crank_started and not _dismissed.has(Step.SPIN) and _icon_shows("CentrifugeIcon"):
		return Step.SPIN
	var c: Centrifuge = _find("Centrifuge") as Centrifuge
	# 0.3.1 item 4: only once the crank takes turns (a paused crank, camera still panning back, counts none: asking then loses the tap)
	if second and not _crank_turned and not _dismissed.has(Step.CRANK) and c != null and c.state == Centrifuge.State.CRANKING and c.turns_counted == 0 and c.crank_enabled:
		return Step.CRANK
	if not _sold and not _dismissed.has(Step.SELL) and _icon_shows("SellIcon"):
		return Step.SELL
	if _sold and farm_view and not _dismissed.has(Step.SHOP):
		return Step.SHOP
	return Step.NONE


## The screen rect of the step's target (zero size = nothing to point at, no bubble).
func _target_rect(which: int) -> Rect2:
	match which:
		Step.HABITAT:
			return _control_rect("HabitatPill")
		Step.WAIT:
			return _control_rect("HiveCountLabel")
		Step.HARVEST:
			return _control_rect("ForkIcon")
		Step.UNCAP:
			return _point_rect(_find("Honeycomb") as Node3D)
		Step.SPIN:
			return _control_rect("CentrifugeIcon")
		Step.CRANK:
			return _point_rect(_find("Crank") as Node3D)
		Step.SELL:
			return _control_rect("SellIcon")
		Step.SHOP:
			return _control_rect("ShopButton")
		Step.PLANT:
			if _plant_on_tab():
				return (_find("TabHabitat") as Control).get_global_rect()
			return _control_rect("Row_plant_patch")
	return Rect2()


## 0.3.1 item 4: hint_plant still points at TabHabitat (it is shown and not yet selected).
func _plant_on_tab() -> bool:
	var tab: Control = _find("TabHabitat") as Control
	return tab != null and tab.is_visible_in_tree() and not (tab is BaseButton and (tab as BaseButton).button_pressed)


func _control_rect(node_name: String) -> Rect2:
	var c: Control = _find(node_name) as Control
	if c == null or not c.is_visible_in_tree():
		return Rect2()
	return c.get_global_rect()


## A 3D anchor's screen position (as the floating icons place themselves), as a box of hint_point_radius_px around it.
func _point_rect(anchor: Node3D) -> Rect2:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if anchor == null or camera == null or camera.is_position_behind(anchor.global_position):
		return Rect2()
	var r: float = Economy.config.hint_point_radius_px
	return Rect2(camera.unproject_position(anchor.global_position) - Vector2(r, r), Vector2(r, r) * 2.0)


# --- placing the bubble ---

## Above the target (tail down) when it fits, else below (tail flipped); inside the screen margins, never over the target or the
## toasts' place (PhaseToast), whose rect the bubble keeps clear of.
func _place(target: Rect2, cfg: GameConfig) -> void:
	var view: Vector2 = get_viewport_rect().size
	var m: float = cfg.button_screen_margin
	var gap: float = cfg.hint_gap_px + _tail_h
	var x: float = clampf(target.get_center().x - size.x * 0.5, m, maxf(view.x - m - size.x, m))
	var toast: Rect2 = _toast_rect()
	var above_y: float = target.position.y - gap - size.y
	var below_y: float = target.end.y + gap
	var y: float = above_y
	var below: bool = false
	# 0.3.1 item 4: hint_plant on the row draws below it when it fits: above, the bubble sits over the tab strip and its tail ends nearer the tab than the row
	var row_step: bool = step == Step.PLANT and not _plant_on_tab()
	if row_step and _fits(Rect2(x, below_y, size.x, size.y), view, m, target, toast):
		below = true
		y = below_y
	elif not _fits(Rect2(x, above_y, size.x, size.y), view, m, target, toast):
		if _fits(Rect2(x, below_y, size.x, size.y), view, m, target, toast):
			below = true
			y = below_y
		else:   # neither is clear: below the toasts' place, else the roomier side, kept on screen
			var under_toast: float = toast.end.y + cfg.hint_gap_px
			if toast.size != Vector2.ZERO and _fits(Rect2(x, under_toast, size.x, size.y), view, m, target, toast):
				y = under_toast
				below = under_toast >= target.end.y
			elif _fits(Rect2(x, below_y, size.x, size.y), view, 0.0, target, toast):   # 0.3.3 item 24: the taller bubble must not cover the target's button: use the margin if that keeps the target clear
				below = true
				y = below_y
			elif _fits(Rect2(x, above_y, size.x, size.y), view, 0.0, target, toast):
				y = above_y
			else:
				below = view.y - target.end.y > target.position.y
				y = below_y if below else above_y
	var ym: float = m
	if y < m or y + size.y > view.y - m:
		ym = 0.0   # only the margin-free fallback above reaches here
	y = clampf(y, ym, maxf(view.y - ym - size.y, ym))
	global_position = Vector2(x, y)
	if _tail != null:
		_tail.visible = true
		var tx: float = clampf(target.get_center().x - x, TAIL_MIN_EDGE, maxf(size.x - TAIL_MIN_EDGE, TAIL_MIN_EDGE))
		_tail.position = Vector2(tx, 0.0 if below else size.y)
		_tail.scale = Vector2(1.0, -1.0 if below else 1.0)


func _fits(box: Rect2, view: Vector2, m: float, target: Rect2, toast: Rect2) -> bool:
	if box.position.y < m or box.end.y > view.y - m:
		return false
	return not box.intersects(target) and not (toast.size != Vector2.ZERO and box.intersects(toast))


func _toast_rect() -> Rect2:
	var toast: Control = _find("PhaseToast") as Control
	# a hidden toast holds no place: its empty wrapping label measures ~1800 px tall, which left the bubble no clear side.
	# _place runs every frame, so the bubble moves clear as soon as a toast shows.
	if toast == null or toast.size == Vector2.ZERO or not toast.is_visible_in_tree():
		return Rect2()
	return toast.get_global_rect()
