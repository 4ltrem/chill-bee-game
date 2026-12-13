class_name AutoScraper
extends Node3D
## Implements GDD 3 Automation ("the auto-scraper: the Long Fork mounted on a moving gantry, which uncaps frames by itself"), spec 0.4 item 3.
## Owned = Economy.owns_auto_scraper() (bought, or the Dev toggle). While no zoom is open and a frame is completely Capped, one pass
## uncaps that whole frame over `auto_scraper_seconds_per_frame`: each cell goes through Hive.scrape, then to the bucket while it
## accepts cells, else to the pile (as main.gd _on_cell_scraped does). main.gd calls advance(); the node shows only while owned.
## Scene (Bob): root `AutoScraper` with this script, a child `ScraperHead` (Node3D, the Long Fork head). The head follows the frame being scraped: over that frame's bar, sweeping its
## bar's AABB length (Hive.frame_bar_aabb). Fallback when no bar: optional markers `HeadStart` / `HeadEnd`, else head_span either side on x.

@export var head_span: float = 1.0   # PLACEHOLDER: half-width (local x) the head travels when no HeadStart/HeadEnd markers exist

var scraping_frame: int = -1   # the frame being uncapped, or -1 when idle
var passes_done: int = 0

var _hive: Hive
var _centrifuge: Centrifuge
var _pile: Pile
var _elapsed: float = 0.0
var _scraped: int = 0         # cells of the pass already scraped
var _head: Node3D
var _start: Node3D
var _end: Node3D
var _owned: bool = false


func setup(hive: Hive, centrifuge: Centrifuge, pile: Pile) -> void:
	_hive = hive
	_centrifuge = centrifuge
	_pile = pile
	_head = find_child("ScraperHead", true, false) as Node3D
	_start = find_child("HeadStart", true, false) as Node3D  # contract: optional (fallback when the scraped frame has no bar)
	_end = find_child("HeadEnd", true, false) as Node3D  # contract: optional (fallback when the scraped frame has no bar)
	if not Economy.upgrade_changed.is_connected(_on_upgrade_changed):
		Economy.upgrade_changed.connect(_on_upgrade_changed)
	_sync_owned()


func _on_upgrade_changed(_id: String, _level: int) -> void:
	_sync_owned()


func _sync_owned() -> void:
	_owned = Economy.owns_auto_scraper()
	visible = _owned
	if not _owned:
		_abort()


## One step. `paused` is true while a zoom is open: nothing scrapes and the pass keeps its place.
func advance(delta: float, paused: bool = false) -> void:
	if _hive == null:
		return
	if Economy.owns_auto_scraper() != _owned:
		_sync_owned()
	if not _owned or paused:
		return
	if scraping_frame < 0:
		var f: int = _next_full_frame()
		if f < 0:
			return
		scraping_frame = f
		_elapsed = 0.0
		_scraped = 0
	var total: float = maxf(Economy.config.auto_scraper_seconds_per_frame, 0.01)
	_elapsed += delta
	var progress: float = minf(_elapsed / total, 1.0)
	var cells: int = _hive.frame_cells(scraping_frame).size()
	var target: int = ceili(progress * float(cells)) if progress < 1.0 else cells
	while _scraped < target:
		_scrape_cell(_scraped)
		_scraped += 1
	_move_head(progress)
	if progress >= 1.0:
		scraping_frame = -1
		passes_done += 1


## The first frame with every cell Capped, not the one a zoom has risen; -1 if none.
func _next_full_frame() -> int:
	for i in _hive.frame_count():
		if i == _hive.risen:
			continue
		var cells: int = _hive.frame_cells(i).size()
		if cells > 0 and _hive.frame_capped_count(i) == cells:
			return i
	return -1


func _scrape_cell(cell: int) -> void:
	var value: float = _hive.scrape(scraping_frame, cell)
	if value <= 0.0:
		return
	if _centrifuge != null and _centrifuge.accepts_cells():
		_centrifuge.add_cells(1, value)
		_centrifuge.land_cells(1)
	elif _pile != null:
		_pile.add(1, value)
		_pile.land(1)


func _abort() -> void:
	scraping_frame = -1
	_elapsed = 0.0
	_scraped = 0


func _move_head(progress: float) -> void:
	if _head == null:
		return
	var box: AABB = _hive.frame_bar_aabb(scraping_frame) if scraping_frame >= 0 else AABB()
	if box.size.length_squared() > 0.0:
		# follow the frame being scraped: over its bar's centre line, sweeping along its full length (a deep frame is longer)
		var a: Vector3 = Vector3(box.get_center().x, 0.0, box.position.z)
		var b: Vector3 = Vector3(box.get_center().x, 0.0, box.end.z)
		var along: Vector3 = to_local(_hive.to_global(a.lerp(b, progress)))
		_head.position.x = along.x
		_head.position.z = along.z
	elif _start != null and _end != null:
		_head.position = _start.position.lerp(_end.position, progress)
	else:
		_head.position.x = lerpf(-head_span, head_span, progress)
