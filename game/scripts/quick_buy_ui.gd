# Implements 0.3.2 item 6 (game/specs/0.3.2-tests-and-quick-buy.md): bottom slot A, the QuickBuy bar (ui-screens.md §3 option A).
# Wires Bob's QuickBuy panel (QuickBuyName, QuickBuyPrice, QuickBuyButton). Added at runtime by shop_ui.gd, like JournalUI.
# The next upgrade = the Shop row (Economy.UPGRADE_IDS order) that is unlocked, not maxed, with the lowest price; a tie goes to the earlier row.
# Buy runs Economy.buy(id), the call the Shop's own row buttons make. Shown only on the uncovered farm view.
class_name QuickBuyUI
extends Node

const BAR: String = "QuickBuy"
const MIN_BUTTON_PX: float = 120.0   # V11
const FONT_PX: int = 28              # V12
const TILE_PX: float = 112.0       # 0.3.5 play-test: was 136; the title line now sits above it
const BUTTON_W_PX: float = 136.0   # was 160; still over V11's 120
const NAME_KEYS: Dictionary = ShopUI.NAME_KEYS   # the Shop row's own tr() keys
const UiPad = preload("res://scripts/ui_pad.gd")
const BAR_PAD: float = 12.0   # least px between the bar's content and its edge

var _bar: Control
var _name: Label
var _title: Label
var _price: Label
var _level: Label
var _button: Button
var _main: Node
var _victory: Node
var _next: String = ""
var _shown_key: String = ""
var _pad_applied: float = -1.0
var _was_shown: bool = false


func _ready() -> void:
	Economy.money_changed.connect(_on_money_changed)   # bound methods: Godot disconnects them when this node frees
	Economy.upgrade_changed.connect(_on_upgrade_changed)


func _on_money_changed(_m: int) -> void:
	_refresh()


func _on_upgrade_changed(_id: String, _l: int) -> void:
	_refresh()


func _process(_delta: float) -> void:
	if _bar == null or not is_instance_valid(_bar):
		_bind()
		if _bar == null:
			return
	_sync_visibility()


func _bind() -> void:
	var root: Node = get_tree().root
	_bar = root.find_child(BAR, true, false) as Control
	if _bar == null:
		return
	UiPad.pad_box(_bar, "panel", 0.0, BAR_PAD, BAR_PAD, BAR_PAD)   # final UI polish 12/6: Buy touched the bar's right edge; 12 px right, top and bottom
	_name = _bar.find_child("QuickBuyName", true, false) as Label
	_price = _bar.find_child("QuickBuyPrice", true, false) as Label
	_button = _bar.find_child("QuickBuyButton", true, false) as Button
	_level = _bar.find_child("QuickBuyLevel", true, false) as Label
	if _level == null and _button != null and _button.get_parent() != null:   # fallback until Bob's scene has QuickBuyLevel: left of the button
		_level = Label.new()
		_level.name = "QuickBuyLevel"
		_level.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_button.get_parent().add_child(_level)
		_button.get_parent().move_child(_level, _button.get_index())
	if _name != null:
		_name.autowrap_mode = TextServer.AUTOWRAP_OFF   # 0.3.5 play-test: the short effect text is one line
	_build_stack()
	if _button != null:
		_button.custom_minimum_size.y = maxf(_button.custom_minimum_size.y, MIN_BUTTON_PX)
		_button.add_theme_font_size_override("font_size", FONT_PX)
		UiPad.pad_button(_button, BAR_PAD)
		_button.pressed.connect(_buy)
	for label: Label in [_name, _price, _level]:
		if label != null:
			label.add_theme_font_size_override("font_size", FONT_PX)
	var n: Node = _bar
	while n != null and not n.has_method("any_panel_open"):
		n = n.get_parent()
	_main = n
	_victory = root.find_child("VictoryOverlay", true, false)
	_refresh()


## 0.3.5 play-test: QuickBuyStack (a VBox in the bar) holds QuickBuyTitle (the upgrade's name, 28 px, one line) above the existing QuickBuyRow.
## The bar's bottom edge is anchored, so it grows upward by the title's height.
func _build_stack() -> void:
	var row: Control = _bar.find_child("QuickBuyRow", true, false) as Control
	if row == null or _bar.find_child("QuickBuyStack", true, false) != null:   # contract: optional
		return
	var stack := VBoxContainer.new()
	stack.name = "QuickBuyStack"
	stack.add_theme_constant_override("separation", 4)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parent: Node = row.get_parent()
	var at: int = row.get_index()
	parent.add_child(stack)
	parent.move_child(stack, at)
	_title = Label.new()
	_title.name = "QuickBuyTitle"
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title.clip_text = true
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", FONT_PX)   # the bar's own cream label colour (the panel is dark brown; ink would vanish)
	var top := HBoxContainer.new()   # name left, level right: the level leaves the row so the one-line effect fits the 552 px slot in French
	top.name = "QuickBuyTitleRow"
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 12)
	stack.add_child(top)
	top.add_child(_title)
	if _level != null:
		_level.reparent(top, false)
		_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.reparent(stack, false)
	var tile: Control = row.find_child("PreviewTile", true, false) as Control   # contract: optional
	if tile != null:
		tile.custom_minimum_size = Vector2(TILE_PX, TILE_PX)
	if _button != null:
		_button.custom_minimum_size.x = BUTTON_W_PX


## The Shop row to offer, or "" when none is left (all maxed or locked).
func next_upgrade() -> String:
	var best: String = ""
	var best_cost: int = 0
	for id: String in Economy.UPGRADE_IDS:
		if Economy.is_maxed(id) or Economy.is_locked(id):
			continue
		var c: int = Economy.cost(id)
		if best == "" or c < best_cost:   # strict: a tie keeps the earlier row
			best = id
			best_cost = c
	return best


func _buy() -> void:
	if _next != "":
		Economy.buy(_next)   # money, level, effects, toasts, Health and thriving all follow the signals; the bar refreshes on upgrade_changed


func _price_text(id: String) -> String:
	var c: int = Economy.cost(id)
	return "%d $" % c if TranslationServer.get_locale().begins_with("fr") else "$%d" % c   # French price order ("%d $", house style)


func _refresh() -> void:
	if _bar == null:
		return
	_next = next_upgrade()
	if _next == "":
		return
	PreviewTile.fill(_bar.find_child("PreviewTile", true, false) as Control, _next, Economy.level(_next), Economy.max_level(_next))   # item 19: the icon of the level Buy gives; 0.3.2 item 7: re-rendered once when the next upgrade changes
	if _name != null:
		_name.text = ShopUI.quick_note_text(_next)   # 0.3.5 play-test: the short one-line effect (quick_note_*), not the Shop row's RowNote
	if _title != null:
		_title.text = tr(ShopUI.NAME_KEYS[_next])
	if _level != null:
		_level.text = ShopUI.level_text(_next)
	var price: String = _price_text(_next)
	if _price != null:
		_price.text = price
	if _button != null:
		_button.text = price   # the Shop row's buy text is its price
		_button.disabled = not Economy.can_buy(_next)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh()


func _sync_visibility() -> void:
	var cfg: GameConfig = GameConfig.live()
	if _name != null and not is_equal_approx(_pad_applied, cfg.quick_buy_label_pad_px):   # item 27: live in Dev
		_pad_applied = cfg.quick_buy_label_pad_px
		var box := StyleBoxEmpty.new()
		box.content_margin_left = _pad_applied
		_name.add_theme_stylebox_override("normal", box)
		if _title != null:   # the title line gets the same inset: name from the left edge, level from the right
			var tb := StyleBoxEmpty.new()
			tb.content_margin_left = maxf(_pad_applied, 16.0)
			tb.content_margin_top = 8.0
			_title.add_theme_stylebox_override("normal", tb)
		if _level != null and _title != null and _level.get_parent() == _title.get_parent():
			var lb := StyleBoxEmpty.new()
			lb.content_margin_right = 16.0
			lb.content_margin_top = 8.0
			_level.add_theme_stylebox_override("normal", lb)
	var want: bool = cfg.shop_layout == 1 and cfg.bottom_slot == 1 and _next != "" and _covered() == false
	if _bar.visible != want:
		_bar.visible = want
	# C17: the disabled state follows money_changed / upgrade_changed (_refresh); only a show re-checks it here
	if want and not _was_shown and _button != null:
		_button.disabled = not Economy.can_buy(_next)
	_was_shown = want


## True while anything covers the farm view: a zoom, the second stop, the welcome, a panel or sheet (any_panel_open) or the victory.
func _covered() -> bool:
	if _victory == null or not is_instance_valid(_victory):
		_victory = get_tree().root.find_child("VictoryOverlay", true, false)
	if _victory != null and _victory.has_method("is_showing") and bool(_victory.call("is_showing")):
		return true
	if _main == null or not is_instance_valid(_main):
		return false
	if _main.has_method("farm_view_idle"):
		return not bool(_main.call("farm_view_idle"))
	return bool(_main.call("any_panel_open"))
