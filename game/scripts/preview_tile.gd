# Implements 0.3.2 item 7 (game/specs/0.3.2-tests-and-quick-buy.md): a preview on every upgrade row and on the QuickBuy bar.
# Item 14: fills Bob's `PreviewTile` with a TextureRect showing assets/icons/upgrades/<id>.png (made by _tools/model_snap.py).
# No live SubViewport. A tile with no PNG is hidden (no white square).
class_name PreviewTile
extends RefCounted

const TILE: String = "PreviewTile"
const IMAGE: String = "PreviewImage"
const DIR: String = "res://assets/icons/upgrades/"
const NUMBER: String = "PatchNumber"
const NUMBER_FONT_PX: int = 40   # placeholder size (designer confirms at play-test)
const PX: int = 144  # 144 x 144 at 720 x 1280 (placeholder; the designer confirms at play-test)
const FILES: Dictionary = {   # Economy upgrade id -> preview file (spec item 7 ids)
	"swarm": "swarm", "flight": "flight_endurance", "heated_fork": "heated_fork", "gearing": "centrifuge_gearing",
	"spigot_flow": "spigot_flow", "faster_delivery": "faster_delivery", "deep_frame": "heated_fork", "long_fork": "heated_fork", "auto_sell": "auto_sell", "plant_patch": "wildflower_patch",
}


## 0.3.6 item 11: the Plant patch tile shows the patch Buy would give (owned + 1, the max at the max) in its upper-right corner.
## Size and colour are placeholders the designer confirms at play-test (cream text, ink outline: STYLE_GUIDE tokens).
static func _set_patch_number(tile: Control, upgrade_id: String, level: int, max_level: int) -> void:
	var label: Label = tile.find_child(NUMBER, false, false) as Label
	if upgrade_id != "plant_patch":
		if label != null:
			label.visible = false
		return
	if label == null:
		label = Label.new()
		label.name = NUMBER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		label.offset_top = 4.0
		label.offset_right = -8.0
		label.add_theme_font_size_override("font_size", NUMBER_FONT_PX)
		label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))   # cream
		label.add_theme_color_override("font_outline_color", Color(0.20, 0.12, 0.02))   # ink
		label.add_theme_constant_override("outline_size", 8)
		tile.add_child(label)
	var shown: int = level + 1
	if max_level > 0:
		shown = mini(shown, max_level)
	label.text = str(shown)
	label.visible = true


## 0.3.3 item 19: the icon Buy would give: <id>_<min(level + 1, max)>.png when it exists (max level: the max icon), else <id>.png.
static func icon_path(upgrade_id: String, level: int, max_level: int) -> String:
	if max_level > 0:
		var leveled: String = DIR + upgrade_id + "_" + str(mini(level + 1, max_level)) + ".png"
		if ResourceLoader.exists(leveled):
			return leveled
	return DIR + upgrade_id + ".png"


## Draws `upgrade_id`'s model into `tile` once. Safe to call again: the same icon is a no-op, a new id or level re-renders once.
## `level` and `max_level` (the Economy's) pick the per-level icon; max_level 0 keeps the single <id>.png.
static func fill(tile: Control, upgrade_id: String, level: int = 0, max_level: int = 0) -> void:
	if tile == null:
		return
	_fill_image(tile, upgrade_id, level, max_level)
	_set_patch_number(tile, upgrade_id, level, max_level)   # after the image exists, so the number draws above it
	var number: Node = tile.find_child(NUMBER, false, false)
	if number != null:
		tile.move_child(number, tile.get_child_count() - 1)


static func _fill_image(tile: Control, upgrade_id: String, level: int, max_level: int) -> void:
	if not FILES.has(upgrade_id):
		return
	var path: String = icon_path(upgrade_id, level, max_level)
	if str(tile.get_meta("preview_id", "")) == path:
		return
	tile.set_meta("preview_id", path)
	var image: TextureRect = tile.find_child(IMAGE, false, false) as TextureRect
	if not ResourceLoader.exists(path):
		# no PNG yet (swarm, flight, auto_sell wait for the Milo vote): no white square
		tile.visible = false
		if image != null:
			image.texture = null
		return
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		tile.visible = false
		return
	tile.visible = true
	if tile is Panel:   # drop the white panel fill so only the picture shows
		tile.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if image == null:
		image = TextureRect.new()
		image.name = IMAGE
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		image.set_anchors_preset(Control.PRESET_FULL_RECT)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tile.add_child(image)
	image.texture = tex
