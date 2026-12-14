# Implements GDD 3 (Tree A: Worker Swarm Count) and 9 (Upgrade Shop panel) for Prototype 0.
# 0.2 item 1: one row per upgrade in Economy's table, duplicated from RowTemplate (names in game/specs/0.2-node-handoff.md).
# 0.2 item 14: no scroll container; rows go into whatever parent RowTemplate has (all seven shown at once).
# Each buy button shows the next cost and is disabled when unaffordable, maxed or locked.
class_name ShopUI
extends Control

const HudGlyph = preload("res://scripts/hud_glyph.gd")   # 0.3.5 play-test: the drawn Shop stall glyph
const UiPad = preload("res://scripts/ui_pad.gd")   # final UI polish 12/6: inner padding
const HUD_MARGIN: float = 16.0   # screen-edge margin of the Shop button and the Dev button, at any window size
const PAD: float = 12.0          # least px between a caption or label and its box edge
const TAB_FONT: int = 28         # the 11/23 tab size (designer play-test); with 12 px padding the five tabs fit 672 px; no scrolling (item 14)
const ROW_PAD_V: float = 4.0   # rows: 12 px at the sides, 4 px top and bottom, so the Hive tab's five rows still fit 720 x 1280 without scrolling
var _rows: Dictionary = {}   # id -> {"buy": Button, "level": Label, "gate": Label, "name": Label}
const NAME_KEYS: Dictionary = {   # 0.3.1 item 7: row name keys (content/ui-labels.md)
	"swarm": "shop_row_swarm", "flight": "shop_row_endurance", "heated_fork": "shop_row_fork", "gearing": "shop_row_gearing",
	"spigot_flow": "shop_row_spigot", "faster_delivery": "shop_row_delivery", "auto_sell": "shop_row_autosell", "plant_patch": "shop_row_patch",
	"deep_frame": "shop_row_deepframe", "artisanal": "shop_row_artisanal", "overflow_storage": "shop_row_overflow", "long_fork": "shop_row_longfork", "motor": "shop_row_motor", "auto_scraper": "shop_row_autoscraper",
}


func _ready() -> void:
	var template: Control = find_child("RowTemplate", true, false) as Control
	if template != null:
		var holder: Node = template.get_parent()
		if template is PanelContainer:   # final UI polish 12/6: 12 px inside the row on every side; the row grows to fit its text
			UiPad.pad_box(template, "panel", PAD, ROW_PAD_V, PAD, ROW_PAD_V)   # 12 px sides; the Buy button gives back the 24 px (below) so the text column keeps its width and no row grows
		var template_buy: Button = template.find_child("BuyButton", true, false) as Button
		if template_buy != null:
			UiPad.pad_button(template_buy, PAD)   # "Thriving" at 36 px sat 5 px from the button edge
			template_buy.custom_minimum_size.x = 136.0   # was 160 (V11 120): gives the row's 24 px side padding back to the text column (the 144 px tile is pinned)
		for id: String in Economy.UPGRADE_IDS:
			var row: Control = template.duplicate() as Control
			row.name = "Row_" + id
			row.visible = true
			holder.add_child(row)
			var buy: Button = row.find_child("BuyButton", true, false) as Button
			(row.find_child("NameLabel", true, false) as Label).text = tr(ROW_NAME_KEYS[id]) if ROW_NAME_KEYS.has(id) else Economy.upgrade_name(id)
			if buy != null:   # 0.3.1 item 4: every row's button is UpgradeButton (the hint tests tap the plant row's); find_child still finds the swarm row's first
				buy.name = "UpgradeButton"   # play_loop.gd looks the first row's button up by this name
			if buy != null:
				buy.pressed.connect(func() -> void: Economy.buy(id))
			_row_nodes[id] = row
			PreviewTile.fill(row.find_child("PreviewTile", true, false) as Control, id)   # 0.3.2 item 7: the row's model, rendered once
			_rows[id] = {
				"buy": buy,
				"level": row.find_child("LevelLabel", true, false) as Label,
				"gate": row.find_child("GateLabel", true, false) as Label,
			}
		for tl in template.find_children("*", "Label", true, false):   # the hidden template shows nothing: no English left in French
			(tl as Label).text = ""
	var farm_ui: Node = get_parent()   # ShopPanel sits under FarmUI: walk up, so it also works when main is not the current scene (tests)
	while farm_ui != null and farm_ui.name != "FarmUI":
		farm_ui = farm_ui.get_parent()
	if farm_ui == null and is_inside_tree():
		farm_ui = get_tree().root.find_child("FarmUI", true, false)   # item 23: ShopPanel sits under PopupLayer, not FarmUI
	if farm_ui != null:
		var journal := JournalUI.new()   # item 8: wires JournalButton / JournalPanel (added at runtime)
		farm_ui.add_child.call_deferred(journal)
		farm_ui.add_child.call_deferred(QuickBuyUI.new())   # 0.3.2 item 6: wires Bob's QuickBuy bar
	Economy.money_changed.connect(_on_money_changed)   # bound methods: Godot disconnects them when this node frees
	Economy.upgrade_changed.connect(_on_upgrade_changed)
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_view_resized):
		vp.size_changed.connect(_on_view_resized)   # final UI polish 12/6: a bound method, so it goes with this node
	_refresh()
	_farm_ui = farm_ui as Control
	_apply_layout()


# --- 0.2 item 14: layout options, all read from GameConfig (shop_layout, shop_row_height, shop_font_size) ---
# compact: the panel stays in the Column at the bottom, rows shrunk to shop_row_height, and the DevButton moves above it.
# sheet: the panel is hidden on the farm view and opens from a Shop button; it floats (top_level) over the farm with a
# dim backdrop that closes it on a tap, plus a Close button, and hands the crank input back when it closes.

const SHEET: int = 1
const DEV_BUTTON: String = "DevButton"
var _farm_ui: Control
var _cfg: GameConfig
var _applied: Vector3i = Vector3i(-1, -1, -1)
var _open: bool = false
var _shop_button: Button
const CLOSE_STROKE_WIDTH: float = 10.0   # placeholder; designer confirms at play-test (0.3.2 item 10)
var _close_button: Button
var _dim: ColorRect
var _dev_button: Button
var _dev_home: Vector2 = Vector2(-1.0, -1.0)
var _home: Node
var _home_index: int = 0

# 0.3.1 item 3: the sheet as drawn on Shop.dc.html: header, five tabs, the selected tab's rows. Tree map from GDD 3.
# 0.4 item 13: seven tabs, Tree B rows split 5/3/3 (Hive / Machines / Sales). Row ids long_fork, overflow_storage and artisanal_branding are the ids the purchase goals are expected to use.
const TAB_IDS: Array[String] = ["bees", "hive", "machines", "sales", "habitat", "research", "refinery"]
const TAB_OF: Dictionary = {
	"swarm": "bees", "flight": "bees",
	"heated_fork": "hive", "long_fork": "hive", "deep_frame": "hive", "overflow_storage": "hive", "gearing": "hive",
	"motor": "machines", "auto_scraper": "machines", "spigot_flow": "machines",
	"faster_delivery": "sales", "auto_sell": "sales", "artisanal": "sales",
	"plant_patch": "habitat",
}
const TAB_NODES: Dictionary = {"bees": "TabBees", "hive": "TabHive", "machines": "TabMachines", "sales": "TabSales", "habitat": "TabHabitat", "research": "TabResearch", "refinery": "TabRefinery"}
var _slide_tween: Tween
var _slide_offset: float = 0.0:   # 0.3.5 item 7: px below SHEET_TOP while the sheet slides up
	set(value):
		_slide_offset = value
		if _open and top_level:
			position.y = SHEET_TOP + value
const SHEET_TOP: float = 120.0   # px below the screen top (placeholder; was 168, raised 12/6 so the Hive tab's five rows fit with the polish pass's button padding)
const TAB_HEIGHT: float = 120.0  # V11
const SHEET_FONT: int = 28       # V12
var _tab: String = "bees"        # remembered while this node lives (the farm reset reloads the scene)
var _tab_buttons: Dictionary = {}
var _money_label: Label
var _header: Control
var _tabs_row: Control
var _tabs_holder: Control   # the ScrollContainer around _tabs_row (final UI polish 12/6)
var _rows_scroll: Control   # the ScrollContainer around ShopRows
var _coming_soon: Label
var _row_nodes: Dictionary = {}   # id -> row Control
var _tools_mode: bool = false     # 0.3.1 item 8: the sheet shows the machine in view's rows, no tabs
var _tools_button: Button


func _process(_delta: float) -> void:
	if _cfg == null:
		_cfg = GameConfig.live()
	var key := Vector3i(clampi(_cfg.shop_layout, 0, 1), _cfg.shop_row_height, _cfg.shop_font_size)
	if key != _applied:
		_apply_layout()
		_buttons_dirty = true
	if _view_node == null:
		_find_view_node()
	if _buttons_dirty or _tools_button == null or _shop_button == null:   # C17: button state follows events (view_changed, sheet open/close, layout, locale), not every frame
		_buttons_dirty = false
		if _shop_button != null and _applied.x == SHEET:
			var show_btn: bool = not _open and _on_farm_view()
			if _shop_button.visible != show_btn:
				_shop_button.visible = show_btn
		if _open and _tools_mode and _on_farm_view():
			set_sheet_open(false)   # the zoom ended on its own: the Tools sheet closes with it
		_sync_tools_button()
	if _dev_button == null or not is_instance_valid(_dev_button):
		if GameConfig.dev_mode_enabled():
			_dev_button = get_tree().root.find_child(DEV_BUTTON, true, false) as Button   # built at runtime by dev_panel.gd
			if _dev_button != null:
				_place_dev_button()
	elif _applied.x != SHEET:
		_place_dev_button()   # compact: follow the panel's top edge once the container has laid it out


var _buttons_dirty: bool = true
var _view_node: Node


## C17: finds the node that owns the view (main.gd) once and listens to its view_changed.
func _find_view_node() -> void:
	var n: Node = _farm_ui
	while n != null and not n.has_method("at_second_stop"):
		n = n.get_parent()
	if n == null:
		return
	_view_node = n
	if n.has_signal("view_changed"):
		n.connect("view_changed", func() -> void: _buttons_dirty = true)


func is_sheet_open() -> bool:
	return _open


## Opens or closes the sheet (sheet layout only); in compact the panel is always shown.
func set_sheet_open(on: bool) -> void:
	var was_open: bool = _open
	_buttons_dirty = true
	_open = on and _applied.x == SHEET
	if _open != was_open:
		SfxPlayer.fire("panel_open" if _open else "panel_close")   # 0.3.4 item 3
	if not _open:
		_tools_mode = false
	_apply_mode()
	if _open:
		_select_tab(_tab)   # opens on the last selected tab (Bees the first time); Tools mode shows the machine's rows instead
	_sync_visibility()
	for dev_layer in get_tree().get_nodes_in_group("dev_button_layer") if is_inside_tree() else []:
		(dev_layer as CanvasLayer).visible = not _open   # Dev sits on CanvasLayer 50, above any z_index here; hidden it neither draws nor takes presses
	if _open and not was_open:   # 0.3.5 item 7: slides up over the dim; _fit_sheet adds the offset, so the deferred re-measure keeps it
		if _slide_tween != null and _slide_tween.is_valid():
			_slide_tween.kill()
		_slide_offset = maxf(get_viewport_rect().size.y - SHEET_TOP, 0.0)
		_slide_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_slide_tween.tween_property(self, "_slide_offset", 0.0, ModalPanel.slide_seconds())
	elif not _open:
		if _slide_tween != null and _slide_tween.is_valid():
			_slide_tween.kill()
		_slide_offset = 0.0
	if _open:
		_to_front()
		_place_sheet()
		_place_sheet.call_deferred()   # labels wrap at the final width, so re-measure once laid out


## Item 23: on PopupLayer an open SummaryModal sat after the sheet in the tree and took its taps (input picking ignores z_index).
## The opened sheet and its dim go last, then the hint bubble, which draws over the sheet (0.3.1 item 4).
func _to_front() -> void:
	var p: Node = get_parent()
	if p == null or p.name != "PopupLayer":
		return
	if _dim != null and _dim.get_parent() == p:
		p.move_child(_dim, -1)
	p.move_child(self, -1)
	for child: Node in p.get_children():   # hint.gd reparents HintBubble here at runtime, so no scene path holds it
		if child is HintBubble:
			p.move_child(child, -1)
			break


## 0.3.1 item 8: the sheet in Tools mode, over a zoom or the second stop only. Closing goes through set_sheet_open(false) (Close, dim, Back, zoom end).
func set_tools_open(on: bool) -> void:
	if on and (_applied.x != SHEET or _on_farm_view()):
		return
	_tools_mode = on
	set_sheet_open(on)


func is_tools_open() -> bool:
	return _open and _tools_mode


## Ids of the machine in view: Heated Fork in the first zoom; Gearing and Spigot Flow at the second stop.
func _tools_ids() -> Array[String]:
	var n: Node = _farm_ui
	while n != null and not n.has_method("at_second_stop"):
		n = n.get_parent()
	if n != null and n.at_second_stop() and int(n.get("zoom")) == 0:
		var second: Array[String] = ["gearing", "motor", "spigot_flow"]   # 0.4 item 2: the motor row is among the second stop's Tools rows
		return second
	var first: Array[String] = ["heated_fork", "long_fork", "auto_scraper", "deep_frame"]   # 0.4 item 5: Deep Frame is among the first zoom's Tools rows
	return first


## Title and tabs follow the mode; the Shop's remembered tab is never written here.
func _apply_mode() -> void:
	var title: Label = _header.find_child("ShopTitle", true, false) as Label if _header != null else null
	if title != null:
		title.text = tr("tools_icon") if _tools_mode else tr("shop_title")



## ToolsButton (Bob's node, under FarmUIRoot): shown in the zooms and at the second stop, sheet layout only, hidden while its sheet is open.
func _sync_tools_button() -> void:
	if _tools_button == null or not is_instance_valid(_tools_button):
		_tools_button = get_tree().root.find_child("ToolsButton", true, false) as Button
		if _tools_button == null:
			return
		_tools_button.pressed.connect(func() -> void: set_tools_open(true))
	var show_btn: bool = _applied.x == SHEET and not _open and not _on_farm_view()
	if _tools_button.visible != show_btn:
		_tools_button.visible = show_btn
	var word: Label = _tools_button.find_child("ToolsLabel", false, false) as Label
	if word != null and word.text != tr("tools_icon"):
		word.text = tr("tools_icon")   # 0.3.1 items 7-8: the word under the icon through tr(), so a language switch updates it


## Sizes the sheet to its real minimum height and anchors it to the bottom of the view.
func _place_sheet() -> void:
	if not _open or not top_level:
		return
	_fit_sheet()


## The sheet runs from SHEET_TOP to the bottom of the view, full width.
func _fit_sheet() -> void:
	var view: Vector2 = get_viewport_rect().size
	position = Vector2(0.0, SHEET_TOP + _slide_offset)
	size = Vector2(view.x, maxf(view.y - SHEET_TOP, 0.0))


## Final UI polish 12/6: the window changed shape (the viewport grows one way, aspect "expand"): everything this node placed from the
## viewport size is placed again: the Shop button in the bottom-right corner, the dim, the open sheet, the Dev button.
func _on_view_resized() -> void:
	_place_shop_button()
	if _dim != null and is_instance_valid(_dim):
		_dim.size = get_viewport_rect().size
	if _open and top_level:
		_fit_sheet()
	_place_dev_button()


func _place_shop_button() -> void:
	if _shop_button == null or not is_instance_valid(_shop_button):
		return
	var view: Vector2 = get_viewport_rect().size
	_shop_button.position = Vector2(view.x - _shop_button.size.x - HUD_MARGIN, view.y - _shop_button.size.y - HUD_MARGIN)


func _apply_layout() -> void:
	if _cfg == null:
		_cfg = GameConfig.live()
	var layout: int = clampi(_cfg.shop_layout, 0, 1)
	_applied = Vector3i(layout, _cfg.shop_row_height, _cfg.shop_font_size)
	for id: String in _rows:
		var r: Dictionary = _rows[id]
		var buy: Button = r["buy"]
		if buy != null:
			buy.custom_minimum_size.y = float(_cfg.shop_row_height)
		for key: String in ["level", "gate"]:
			var lab: Label = r[key]
			if lab != null:
				lab.add_theme_font_size_override("font_size", _cfg.shop_font_size - (2 if key == "gate" else 0))
		var row: Node = buy.get_parent().get_parent() if buy != null else null
		var name_label: Label = row.find_child("NameLabel", true, false) as Label if row != null else null
		if name_label != null:
			name_label.add_theme_font_size_override("font_size", _cfg.shop_font_size)
	var journal: Control = find_child("JournalButton", true, false) as Control
	if journal != null:
		journal.custom_minimum_size.y = float(_cfg.shop_row_height)
	_move_parts.call_deferred(layout == SHEET)   # deferred: the scene's parents are still setting up children in _ready
	if layout == SHEET:
		_build_sheet_parts()
		top_level = true
		var view: Vector2 = get_viewport_rect().size
		_fit_sheet()
		_dim.top_level = true
		_dim.position = Vector2.ZERO
		_dim.size = view
	else:
		_open = false
		if top_level:
			top_level = false
			var p: Control = get_parent() as Control
			if p != null:
				p.queue_sort()
		if _dim != null:
			_dim.visible = false
	_sync_visibility()
	_select_tab(_tab)   # compact: every row shown, no header or tabs
	_place_dev_button()


func _build_sheet_parts() -> void:
	if _shop_button != null:
		return
	_shop_button = Button.new()   # the Shop icon: bottom-right of the farm HUD (placement is Bob's call; see the 0.2.1 handoff)
	_shop_button.name = "ShopButton"
	_shop_button.text = ""   # 0.3.5 play-test: a gold circle with a drawn market stall, no word (UI_DESIGN rule 6)
	_shop_button.focus_mode = Control.FOCUS_NONE
	_shop_button.custom_minimum_size = Vector2(120.0, 120.0)
	HudGlyph.style_circle(_shop_button)
	HudGlyph.add_glyph(_shop_button, "stall")
	_shop_button.size = _shop_button.custom_minimum_size
	_place_shop_button()
	_shop_button.pressed.connect(func() -> void: set_sheet_open(true))
	if _farm_ui != null:
		_hud_root().add_child.call_deferred(_shop_button)   # 0.2 item 15: under FarmUIRoot, so it stays when main hides FarmUI in the zoom
	_dim = ColorRect.new()   # a tap outside the sheet closes it; show_behind_parent keeps it under the sheet
	_dim.name = "ShopDim"
	_dim.color = Color(0.0, 0.0, 0.0, 0.35)
	_dim.z_index = 50   # sheet z 51 above it; both above the HUD (Dev button) so only the farm is dimmed
	z_index = 51
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			set_sheet_open(false))
	_attach_dim.call_deferred()   # a sibling placed before the sheet: a child draws over its parent's panel
	var box: Node = find_child("ShopBox", true, false)
	if box != null:
		_build_header_and_tabs(box)
	_sheet_style()


## Rounded top corners on the sheet panel (placeholder colours from the palette's cream; the designer confirms at play-test).
func _sheet_style() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.96, 0.86, 1.0)
	sb.corner_radius_top_left = 32
	sb.corner_radius_top_right = 32
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = 16.0   # 12/6: kept at 16 so the Hive tab's five rows fit (the title gets its inset from its own left pad)
	sb.content_margin_bottom = 16.0
	add_theme_stylebox_override("panel", sb)


## ShopHeader (ShopTitle, ShopMoney, ShopCloseButton) and ShopTabs (five tab buttons) sit above ShopRows in ShopBox.
## Nodes Bob drew in the scene are used by name; any that are missing are made here.
func _build_header_and_tabs(box: Node) -> void:
	_header = find_child("ShopHeader", true, false) as Control
	if _header == null:
		_header = HBoxContainer.new()
		_header.name = "ShopHeader"
		box.add_child(_header)
		box.move_child(_header, 0)
	var title: Label = _header.find_child("ShopTitle", true, false) as Label
	if title == null:
		title = Label.new()
		title.name = "ShopTitle"
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_header.add_child(title)
	title.text = tr("shop_title")
	title.add_theme_font_size_override("font_size", SHEET_FONT)
	_money_label = _header.find_child("ShopMoney", true, false) as Label
	if _money_label == null:
		_money_label = Label.new()
		_money_label.name = "ShopMoney"
		_header.add_child(_money_label)
	_money_label.add_theme_font_size_override("font_size", SHEET_FONT)
	UiPad.pad_box(title, "normal", 8.0, 0.0, 0.0, 0.0)   # final UI polish 12/6: 24 px sheet margin + 8 px: the title was jammed into the corner
	UiPad.pad_box(_money_label, "normal", 8.0, 0.0, 0.0, 0.0)
	_close_button =_header.find_child("ShopCloseButton", true, false) as Button
	if _close_button == null:
		_close_button = Button.new()
		_close_button.name = "ShopCloseButton"
		_header.add_child(_close_button)
		var round_box := StyleBoxFlat.new()   # round: radius = half the 120 px target
		round_box.bg_color = Color(0.2, 0.12, 0.02, 0.12)
		round_box.set_corner_radius_all(60)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			_close_button.add_theme_stylebox_override(state, round_box)
	_close_button.text = ""   # 0.3.2 item 10: X is drawn, not a glyph
	_close_button.focus_mode = Control.FOCUS_NONE
	_close_button.custom_minimum_size = Vector2(120.0, 120.0)
	for stroke_name: String in ["CloseStrokeA", "CloseStrokeB"]:
		if _close_button.get_node_or_null(stroke_name) == null:
			var stroke := Line2D.new()
			stroke.name = stroke_name
			var a: Vector2 = Vector2(38, 38) if stroke_name == "CloseStrokeA" else Vector2(82, 38)
			var b: Vector2 = Vector2(82, 82) if stroke_name == "CloseStrokeA" else Vector2(38, 82)
			stroke.points = PackedVector2Array([a, b])
			stroke.width = CLOSE_STROKE_WIDTH
			stroke.default_color = Color(0.2, 0.12, 0.02, 1)   # ink, as BackButton arrow
			stroke.begin_cap_mode = Line2D.LINE_CAP_ROUND
			stroke.end_cap_mode = Line2D.LINE_CAP_ROUND
			_close_button.add_child(stroke)
	_close_button.pressed.connect(func() -> void: set_sheet_open(false))
	_tabs_row = find_child("ShopTabs", true, false) as Control
	if _tabs_row == null:
		_tabs_row = HBoxContainer.new()
		_tabs_row.name = "ShopTabs"
		box.add_child(_tabs_row)
		box.move_child(_tabs_row, _header.get_index() + 1)
	for t: String in TAB_IDS:
		var node_name: String = TAB_NODES[t]
		var b: Button = _tabs_row.find_child(node_name, true, false) as Button
		if b == null:
			b = Button.new()
			b.name = node_name
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_tabs_row.add_child(b)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = false   # designer play-test 11/23: "Research" lost its "h" in an equal-width clipped tab
		b.custom_minimum_size.y = TAB_HEIGHT
		b.add_theme_font_size_override("font_size", TAB_FONT)   # final UI polish 12/6: 32 px (V12) with 12 px inside each tab edge; a row too wide scrolls
		UiPad.pad_button(b, PAD)
		# designer 12/6 (play-test row 18): no hover change on the selected tab; it keeps its pressed look under the mouse
		b.add_theme_stylebox_override("hover_pressed", b.get_theme_stylebox("pressed"))
		b.add_theme_color_override("font_hover_pressed_color", b.get_theme_color("font_pressed_color"))
		b.pressed.connect(_select_tab.bind(t))
		_tab_buttons[t] = b
	if _tabs_row is HBoxContainer:
		_tabs_row.add_theme_constant_override("separation", 6)
	_size_tabs_to_words()
	_tabs_holder = _wrap_in_scroll(_tabs_row, true)   # test_ui_press / test_carried_b name ShopTabsScroll and ShopRowsScroll
	var rows_holder: Node = find_child("ShopRows", true, false)
	if rows_holder != null:
		_rows_scroll = _wrap_in_scroll(rows_holder as Control, false)
		_coming_soon = Label.new()
		_coming_soon.name = "ComingSoonLabel"
		_coming_soon.modulate = Color(1.0, 1.0, 1.0, 0.5)   # greyed
		_coming_soon.add_theme_color_override("font_color", Color(0.2, 0.12, 0.02, 1.0))   # ink: the default white was invisible on the cream sheet (play-test 11/23)
		_coming_soon.add_theme_font_size_override("font_size", SHEET_FONT)
		rows_holder.add_child(_coming_soon)
	_update_tab_texts()
	_select_tab(_tab)


## Final UI polish 12/6: `content` (the tab row, the rows) goes into a ScrollContainer between its parent and itself, so text at its V12 size and
## the rows' padding never clip or run off the sheet: what does not fit scrolls (sideways for the tabs, down for the rows; no scroll bars drawn).
func _wrap_in_scroll(content: Control, horizontal: bool) -> Control:
	var parent: Node = content.get_parent()
	if parent == null:
		return content
	if parent is ScrollContainer:
		return parent as Control
	var sc := ScrollContainer.new()
	sc.name = String(content.name) + "Scroll"
	var at: int = content.get_index()
	parent.add_child(sc)
	parent.move_child(sc, at)
	content.reparent(sc, false)
	if horizontal:
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size.y = TAB_HEIGHT
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return sc


func _update_tab_texts() -> void:
	for t: String in _tab_buttons:
		(_tab_buttons[t] as Button).text = tr("shop_tab_" + t)
	_size_tabs_to_words()


## 12/6 polish: each tab is at least its word + 12 px a side wide (equal shares squeezed "Research"/"Refinery" onto the border); the rest is shared.
func _size_tabs_to_words() -> void:
	for t: String in _tab_buttons:
		var b: Button = _tab_buttons[t]
		var font: Font = b.get_theme_font("font")
		if font == null:
			continue
		var w: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, b.get_theme_font_size("font_size")).x
		b.custom_minimum_size.x = ceilf(w + 2.0 * PAD + 2.0)
	if _shop_button != null:
		_shop_button.text = ""   # glyph only (0.3.5 play-test)
	if _coming_soon != null:
		_coming_soon.text = tr("shop_coming_soon")
	if _money_label != null:
		_money_label.text = "$%d" % Economy.money


const ROW_NAME_KEYS: Dictionary = {
	"swarm": "shop_row_swarm", "flight": "shop_row_endurance", "heated_fork": "shop_row_fork", "gearing": "shop_row_gearing",
	"spigot_flow": "shop_row_spigot", "faster_delivery": "shop_row_delivery", "auto_sell": "shop_row_autosell", "plant_patch": "shop_row_patch",
	"deep_frame": "shop_row_deepframe", "artisanal": "shop_row_artisanal", "overflow_storage": "shop_row_overflow", "long_fork": "shop_row_longfork", "motor": "shop_row_motor", "auto_scraper": "shop_row_autoscraper",
}


## A language switch rewrites the title, the Shop button, the tabs, the row names and the row level / gate lines at once.
func _refresh_translated() -> void:
	_update_tab_texts()
	if _header != null:
		_apply_mode()
	for id: String in _row_nodes:
		var nl: Label = (_row_nodes[id] as Control).find_child("NameLabel", true, false) as Label
		if nl != null and ROW_NAME_KEYS.has(id):
			nl.text = tr(ROW_NAME_KEYS[id])
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_translated()
		_buttons_dirty = true
	# The dim goes with the panel only when the panel is deleted: a reparent also exits the tree, and freeing the dim then left
	# _dim pointing at a freed node, so the sheet opened with no dim and a tap reached the crank (T8.1).
	elif what == NOTIFICATION_PREDELETE and _dim != null and is_instance_valid(_dim):
		_dim.queue_free()


## Shows one tab's rows (sheet layout); Research and Refinery show the greyed "Coming soon" line. Compact shows all rows, no tabs.
func _select_tab(t: String) -> void:
	if not TAB_IDS.has(t):
		return
	if not _tools_mode:
		_tab = t   # Tools mode never changes the remembered tab
	var sheet: bool = _applied.x == SHEET
	var tools: bool = sheet and _tools_mode
	var tool_ids: Array[String] = []
	if tools:
		tool_ids = _tools_ids()
	for id: String in _row_nodes:
		var show_row: bool = tool_ids.has(id) if tools else ((not sheet) or TAB_OF.get(id, "") == _tab)
		(_row_nodes[id] as Control).visible = show_row
	for k: String in _tab_buttons:
		(_tab_buttons[k] as Button).set_pressed_no_signal(k == _tab)
	if _coming_soon != null:
		_coming_soon.visible = sheet and not tools and not TAB_OF.values().has(_tab)
	if _header != null:
		_header.visible = sheet
	if _tabs_row != null:
		(_tabs_holder if _tabs_holder != null else _tabs_row).visible = sheet and not tools
	if _rows_scroll is ScrollContainer:
		(_rows_scroll as ScrollContainer).scroll_vertical = 0   # a new tab starts at its first row


## 0.2 item 15: the node main.gd hides on zoom is FarmUI; the sheet, its dim, the Shop button and the Journal panel live under its parent
## (FarmUIRoot) while shop_layout = 1, so they stay visible. Compact puts the panel back in the Column (farm-only).
func _hud_root() -> Node:   # item 23: the Shop button is HUD, so it stays on FarmUIRoot (never on PopupLayer)
	return _farm_ui.get_parent() if _farm_ui != null and _farm_ui.get_parent() != null else self


## Item 23: sheet, dim and Journal go under PopupLayer (layer 60) when the scene has it; otherwise FarmUIRoot as before.
func _sheet_root() -> Node:
	if is_inside_tree():
		var scope: Node = owner if owner != null and owner.is_inside_tree() else get_tree().root   # own scene first: a second main in the tree must not take the sheet
		var popup: Node = scope.find_child("PopupLayer", true, false)
		if popup != null:
			return popup
	return _hud_root()


func _move_parts(to_root: bool) -> void:
	if _farm_ui == null or _farm_ui.get_parent() == null:
		return
	var root: Node = _sheet_root()
	var journal: Control = _farm_ui.find_child("JournalPanel", true, false) as Control
	if journal == null:
		journal = root.find_child("JournalPanel", true, false) as Control
	if _home == null:
		_home = get_parent()
		_home_index = get_index()
		if _home != null and _home.name == "PopupLayer":   # item 23: the scene parents the sheet under PopupLayer; compact's home is the Column
			var col: Node = _farm_ui.find_child("Column", true, false)
			_home = col if col != null else _home
			_home_index = _home.get_child_count()
	if to_root:
		if get_parent() != root:
			reparent(root, false)
		if _dim != null and _dim.get_parent() != null and _dim.get_parent() != root:
			_dim.reparent(root, false)
		if _dim != null and _dim.get_parent() == root:
			root.move_child(_dim, get_index())
		if journal != null and journal.get_parent() != root:
			journal.reparent(root, false)
	else:
		if _home != null and is_instance_valid(_home) and get_parent() != _home:
			reparent(_home, false)
			_home.move_child(self, mini(_home_index, _home.get_child_count() - 1))
		if journal != null and journal.get_parent() == root and root.name != "PopupLayer":
			journal.reparent(_farm_ui, false)


func _attach_dim() -> void:
	var p: Node = get_parent()
	if p == null or _dim == null or _dim.get_parent() != null:
		return
	p.add_child(_dim)
	p.move_child(_dim, get_index())




func _sync_visibility() -> void:
	var sheet: bool = _applied.x == SHEET
	visible = _open if sheet else true
	if _dim != null:
		_dim.visible = sheet and _open
	if _shop_button != null:
		_shop_button.visible = sheet and not _open and _on_farm_view()   # 0.3.1 item 3: the Shop opens from the farm view only
	if _close_button != null:
		_close_button.visible = sheet


## True unless main is in a zoom or at the second stop (main.gd: zoom, at_second_stop()).
func _on_farm_view() -> bool:
	if _view_node == null or not is_instance_valid(_view_node):
		_find_view_node()
	var n: Node = _view_node
	if n == null:
		return true
	return int(n.get("zoom")) == 0 and not n.at_second_stop()


func _place_dev_button() -> void:
	if _dev_button == null or not is_instance_valid(_dev_button):
		return
	if _dev_home.x < 0.0:
		_dev_home = _dev_button.position
	var at: Vector2 = _dev_home
	if _applied.x != SHEET:   # compact: just above the panel's top edge, clear of it
		var top: float = global_position.y if is_inside_tree() else _dev_home.y + 80.0
		at = Vector2(_dev_home.x, minf(_dev_home.y, top - _dev_button.size.y - 8.0))
	var view: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(720.0, 1280.0)   # final UI polish 12/6: inside the viewport with the 16 px margin at any size
	at.x = clampf(at.x, HUD_MARGIN, maxf(view.x - HUD_MARGIN - _dev_button.size.x, HUD_MARGIN))
	at.y = clampf(at.y, HUD_MARGIN, maxf(view.y - HUD_MARGIN - _dev_button.size.y, HUD_MARGIN))
	_dev_button.position = at


## 0.3.3 item 12: the one-line description (placeholder wording, designer settles at the play-test).
static func desc_text(id: String) -> String:
	return TranslationServer.translate("shop_desc_" + ("spigot" if id == "spigot_flow" else id))   # csv key is shop_desc_spigot


## 0.3.3 item 12 (and item 18's quick-buy label): what the next level adds, its number read from config. "" for an unknown id.
static func note_text(id: String) -> String:
	return _effect_text(id, "shop_note_")


## 0.3.5 play-test: the short one-line effect for the quick-buy bar (keys quick_note_*), same numbers as note_text.
static func quick_note_text(id: String) -> String:
	return _effect_text(id, "quick_note_")


static func _effect_text(id: String, key_prefix: String) -> String:
	var cfg: GameConfig = Economy.config
	var fmt: String = TranslationServer.translate(key_prefix + ("spigot" if id == "spigot_flow" else id))   # csv key is shop_note_spigot
	match id:
		"swarm": return fmt % roundi(cfg.swarm_fill_bonus_per_level * 100.0)
		"flight": return fmt % roundi(cfg.flight_speed_bonus_per_level * 100.0)
		"heated_fork": return fmt % roundi(cfg.heated_fork_radius_bonus_per_level * 100.0)
		"gearing": return fmt % roundi(cfg.gearing_cut_per_level * 100.0)
		"spigot_flow":   # spec 0.3.6 item 6: the jars at once the next level gives (config.spigot_jars_at_once)
			var next: int = clampi(Economy.level("spigot_flow") + 1, 0, cfg.spigot_jars_at_once.size() - 1)
			return fmt % cfg.spigot_jars_at_once[next]
		"faster_delivery": return fmt % roundi(cfg.faster_delivery_trip_cut_per_level * 100.0)
		"deep_frame": return fmt % cfg.deep_frame_jars_per_level
		"overflow_storage": return fmt % roundi(cfg.overflow_storage_hives_per_level * 100.0)
		"auto_sell", "long_fork", "motor", "auto_scraper": return fmt   # one-off machines: the note has no number
		"artisanal": return fmt % cfg.artisanal_value_per_level
		"plant_patch": return fmt % cfg.habitat_health_per_patch
	return ""


## The row's LevelLabel text; 0.3.3 item 18 shows the same text on the quick-buy bar.
static func level_text(id: String) -> String:
	var lv: int = Economy.level(id)
	if id == "plant_patch":
		return "%d / %d" % [lv, Economy.max_level(id)]   # 0.3 item 3
	if Economy.is_one_time(id):
		return TranslationServer.translate("shop_owned") if lv >= 1 else TranslationServer.translate("shop_not_owned")
	return TranslationServer.translate("shop_level") % [lv, Economy.max_level(id)]


func _on_money_changed(_m: int) -> void:
	_refresh()


func _on_upgrade_changed(_id: String, _l: int) -> void:
	_refresh()


func _refresh() -> void:
	if _money_label != null:
		_money_label.text = "$%d" % Economy.money   # header money follows purchases
	for id: String in _rows:
		var r: Dictionary = _rows[id]
		var lv: int = Economy.level(id)
		var maxed: bool = Economy.is_maxed(id)
		if _row_nodes.has(id):   # 0.3.3 item 19: the preview shows the level Buy would give (the max icon at max level)
			PreviewTile.fill((_row_nodes[id] as Node).find_child("PreviewTile", true, false) as Control, id, lv, Economy.max_level(id))
		var gate: String = Economy.gate_text(id)
		var level_label: Label = r["level"]
		var gate_label: Label = r["gate"]
		var desc_label: Label = (_row_nodes[id] as Node).find_child("RowDesc", true, false) as Label if _row_nodes.has(id) else null
		var note_label: Label = (_row_nodes[id] as Node).find_child("RowNote", true, false) as Label if _row_nodes.has(id) else null
		if desc_label != null:
			desc_label.text = desc_text(id)
		if note_label != null:
			note_label.text = note_text(id)
			note_label.visible = not maxed   # at max level the note hides
		var buy: Button = r["buy"]
		if level_label != null:
			level_label.text = level_text(id)
		if gate_label != null:
			gate_label.text = "" if gate == "" else (tr("shop_needs_gearing") % Economy.config.motor_unlock_gearing_level if id == "motor" else tr("shop_needs_heated") % Economy.config.long_fork_unlock_heated_level if id == "long_fork" else tr("shop_needs_longfork") if id == "auto_scraper" else tr("shop_needs_delivery") % Economy.config.auto_sell_unlock_delivery_level)
			gate_label.visible = gate != ""
		if buy != null:
			buy.disabled = not Economy.can_buy(id)
			var price_fmt: String = "%d $" if TranslationServer.get_locale().begins_with("fr") else "$%d"   # French price order ("%d $", house style), as quick_buy_ui.gd
			buy.text = ("Thriving" if id == "plant_patch" else "Max") if maxed else price_fmt % Economy.cost(id)
