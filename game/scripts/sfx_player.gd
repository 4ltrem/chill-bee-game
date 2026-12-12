# Implements 0.3.4 items 2-5 (game/specs/0.3.4-audio.md): the one SFX player, a child node "SfxPlayer" of main (no autoload).
# Observer (PATTERNS.md): the game scripts only emit their existing signals (or make one SfxPlayer.fire call at a named callback);
# only this script knows the files. Type Object: each moment's file and settings are a preset in GameConfig.sfx_presets.
# Object Pool: one-shots share `sfx_pool_size` AudioStreamPlayers (all busy: the oldest stops). All sounds play on the SFX bus.
# Loops that follow the game: the crank (per Gearing level and spin), the bee hum (per bee count and view), the meadow bed (periodic).
class_name SfxPlayer
extends Node

enum MeadowState { PLAYING, GAP }

const BUS: StringName = &"SFX"
const SOUND_EXTENSIONS: PackedStringArray = ["ogg", "wav", "mp3"]
const BUY_BUTTON_NAMES: PackedStringArray = ["BuyButton", "UpgradeButton", "QuickBuyButton"]   # a Buy press plays buy_upgrade instead of ui_tap
const SILENT_DB: float = -60.0
const POUR_FADE_SECONDS: float = 0.25   # PLACEHOLDER (0.3.4 item 3): honey_pour fade-out at JarFill.set_full
const HUM_WRAP_SECONDS: float = 0.5     # a playback position this far back means the hum looped

## The live player (set in _ready, cleared when it leaves the tree); null in a scene without one, where fire() does nothing.
static var instance: SfxPlayer

## Ids played, in order, since the last clear_played() (for tests: headless runs use the dummy audio driver).
var played: Array[String] = []

var _pool: Array[AudioStreamPlayer] = []
var _serial: int = 0
var _started: Dictionary = {}          # AudioStreamPlayer -> serial of its last start
var _last_play: Dictionary = {}        # id -> game clock of its last play (min_gap)
var _last_variant: Dictionary = {}     # id -> variant index of its last play
var _next_variant: Dictionary = {}     # id -> next index for play_next
var _variants: Dictionary = {}         # folder path -> sorted Array[String] of sound files
var _streams: Dictionary = {}          # file path -> AudioStream
var _rng := RandomNumberGenerator.new()
var _arrive_player: AudioStreamPlayer = null   # row 16: the truck_arrive player, louder as the truck nears home
var _arrive_truck: Node = null
var _pitch_override: float = -1.0  # > 0 replaces the preset's pitch for one play (buy_upgrade by level)
var _clock: float = 0.0                # game seconds (scales with Engine.time_scale), advanced in _process
var _warned: Dictionary = {}
var _main: Node
var _patches_planted: int = 0
# crank
var _crank: AudioStreamPlayer
var _crank_on: bool = false
var _crank_level: int = 0
# bee hum
var _hum: AudioStreamPlayer
var _hum_variant: int = -1
var _hum_last_pos: float = 0.0
var _hum_db: float = 0.0
var _hum_target: float = INF
var _hum_tween: Tween
# meadow bed
var _meadow: AudioStreamPlayer
var _meadow_state: int = MeadowState.GAP
var _meadow_left: float = 0.0


func _ready() -> void:
	instance = self
	_rng.randomize()
	_main = get_parent()
	_crank = _make_player()
	_hum = _make_player()
	_meadow = _make_player()
	_meadow.finished.connect(_on_meadow_finished)
	wire()
	get_tree().node_added.connect(_on_node_added)
	_hook_buttons(get_tree().root)
	_start_hum()
	_start_meadow()


func _exit_tree() -> void:
	if instance == self:
		instance = null
	# 0.3.6 item 5: stop() only queues the playback's release; the audio thread may still hold the .ogg when the tree frees.
	# Drop the stream refs and make one audio-thread round trip (lock/unlock) so the mixer lets go before exit.
	for child: Node in get_children():
		var p: AudioStreamPlayer = child as AudioStreamPlayer
		if p != null:
			p.stop()
			p.stream = null
	AudioServer.lock()
	AudioServer.unlock()


func _cfg() -> GameConfig:
	return GameConfig.live()


# --- the player's own API ---

## One-shot call for scripts that are not signals (cell_flight, jar_flight, hint, modal_panel): does nothing without a player.
static func fire(id: String) -> void:
	if instance != null:
		instance.play(id)


## Plays the moment `id` (a folder: one variant at random, never the same twice in a row). Returns the player, or null when dropped.
func play(id: String) -> AudioStreamPlayer:
	return _play(id, -1)


## Plays variant `index` of a folder preset (clamped to the file count, files sorted by name); a single file ignores the index.
func play_variant(id: String, index: int) -> AudioStreamPlayer:
	return _play(id, maxi(index, 0))


## The next variant in name order, then the next: Dev's play button, so every file can be heard.
func play_next(id: String) -> AudioStreamPlayer:
	var index: int = int(_next_variant.get(id, 0))
	var count: int = maxi(variant_count(id), 1)
	_next_variant[id] = (index + 1) % count
	return _play(id, index, true)   # Dev's play button always sounds: it skips the min_gap check


## Plays `id` after `seconds` of game time.
func play_later(id: String, seconds: float) -> void:
	if seconds <= 0.0 or not is_inside_tree():
		play(id)
		return
	get_tree().create_timer(seconds).timeout.connect(func() -> void: play(id))


func clear_played() -> void:
	played.clear()


## Variant index of the last play of `id`, -1 when it never played.
func last_variant(id: String) -> int:
	return int(_last_variant.get(id, -1))


## Number of files behind a preset (1 for a single file, 0 when missing).
func variant_count(id: String) -> int:
	var preset: Dictionary = _preset(id)
	return _files(String(preset.get("path", ""))).size() if not preset.is_empty() else 0


## True while a one-shot of `id` or one of its loops is sounding.
func is_playing(id: String) -> bool:
	match id:
		"crank_loop":
			return _crank_on and _crank.playing
		"bee_hum":
			return _hum.playing
		"meadow_bed":
			return _meadow.playing
	for p: AudioStreamPlayer in _pool:
		if p.playing and p.get_meta("sfx_id", "") == id:
			return true
	return false


## The player behind a loop id ("crank_loop", "bee_hum", "meadow_bed"), for tests and Dev.
func loop_player(id: String) -> AudioStreamPlayer:
	match id:
		"crank_loop": return _crank
		"bee_hum": return _hum
		"meadow_bed": return _meadow
	return null


## The variant the crank or the hum is on now.
func loop_variant(id: String) -> int:
	if id == "crank_loop":
		return _crank_level
	if id == "bee_hum":
		return _hum_variant
	return -1


func _preset(id: String) -> Dictionary:
	var presets: Dictionary = _cfg().sfx_presets
	if not presets.has(id):
		_warn_once(id, "SfxPlayer: no preset for '%s' in config sfx_presets." % id)
		return {}
	return presets[id]


func _warn_once(key: String, text: String) -> void:
	if not _warned.has(key):
		_warned[key] = true
		push_warning(text)


## Each play keeps the id's own base volume: meadow_bed and bee_hum read their flat config keys (item 5), the rest only the preset.
func _base_db(id: String) -> float:
	match id:
		"meadow_bed": return _cfg().sfx_meadow_db
		"bee_hum": return _cfg().sfx_bee_hum_db_farm
	return 0.0


## Sound files of a path: the file itself, or every sound file in a folder (path ends with "/"), sorted by name.
func _files(path: String) -> Array[String]:
	if _variants.has(path):
		return _variants[path]
	var list: Array[String] = []
	if path.ends_with("/"):
		var seen: Dictionary = {}
		for file_name: String in DirAccess.get_files_at(path):
			var clean: String = file_name.trim_suffix(".import").trim_suffix(".remap")   # an exported build lists the imported or remapped name
			if clean.get_extension() in SOUND_EXTENSIONS and not seen.has(clean):
				seen[clean] = true
				list.append(path + clean)
		list.sort()
	elif path != "":
		list.append(path)
	_variants[path] = list
	return list


func _stream(path: String, loop: bool) -> AudioStream:
	var stream: AudioStream = _streams.get(path, null)
	if stream == null:
		if not ResourceLoader.exists(path):
			_warn_once(path, "SfxPlayer: sound file %s not found." % path)
			return null
		stream = load(path) as AudioStream
		_streams[path] = stream
	if loop and stream != null:
		_set_loop(stream)
	return stream


## Loops are set on the stream in code, so the .import files stay as imported.
func _set_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		if wav.loop_end <= 0:
			var bytes: int = 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
			wav.loop_end = wav.data.size() / (bytes * (2 if wav.stereo else 1))


## Picks the variant: a given index (clamped), else random and never the last one played.
func _pick(id: String, count: int, index: int) -> int:
	if index >= 0:
		return mini(index, count - 1)
	if count <= 1:
		return 0
	var last: int = last_variant(id)
	var pick: int = _rng.randi_range(0, count - 1)
	if pick == last:
		pick = (pick + 1 + _rng.randi_range(0, count - 2)) % count
	return pick


func _play(id: String, index: int, ignore_gap: bool = false) -> AudioStreamPlayer:
	var preset: Dictionary = _preset(id)
	if preset.is_empty():
		return null
	var gap: float = float(preset.get("min_gap", 0.0))
	if not ignore_gap and gap > 0.0 and _clock - float(_last_play.get(id, -INF)) < gap:
		return null   # a second play inside min_gap is dropped
	var files: Array[String] = _files(String(preset.get("path", "")))
	if files.is_empty():
		_warn_once(id, "SfxPlayer: no sound files for '%s' (path %s)." % [id, preset.get("path", "")])
		return null
	var pick: int = _pick(id, files.size(), index)
	var stream: AudioStream = _stream(files[pick], bool(preset.get("loop", false)))
	if stream == null:
		return null
	var player: AudioStreamPlayer = _acquire()
	_apply(player, id, preset, stream)
	player.play()
	_last_play[id] = _clock
	_last_variant[id] = pick
	played.append(id)
	return player


func _apply(player: AudioStreamPlayer, id: String, preset: Dictionary, stream: AudioStream) -> void:
	var jitter: float = float(preset.get("pitch_jitter", 0.0))
	player.stream = stream
	player.volume_db = _base_db(id) + float(preset.get("volume_db", 0.0))
	var base_pitch: float = _pitch_override if _pitch_override > 0.0 else float(preset.get("pitch", 1.0))
	player.pitch_scale = maxf(base_pitch + (_rng.randf_range(-jitter, jitter) if jitter > 0.0 else 0.0), 0.01)
	player.set_meta("sfx_id", id)


func _make_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = BUS
	add_child(player)
	return player


## A free pooled player, else the one that started longest ago (it stops).
func _acquire() -> AudioStreamPlayer:
	var size: int = maxi(_cfg().sfx_pool_size, 1)
	while _pool.size() < size:
		_pool.append(_make_player())
	var oldest: AudioStreamPlayer = null
	var oldest_serial: int = 0x7fffffff
	for i in size:
		var p: AudioStreamPlayer = _pool[i]
		if not p.playing:
			oldest = p
			break
		var s: int = int(_started.get(p, 0))
		if s < oldest_serial:
			oldest_serial = s
			oldest = p
	_kill_fade(oldest)
	oldest.stop()
	_serial += 1
	_started[oldest] = _serial
	return oldest


func _kill_fade(player: AudioStreamPlayer) -> void:
	if not player.has_meta("sfx_fade"):
		return
	var tween: Variant = player.get_meta("sfx_fade", null)
	if tween is Tween and (tween as Tween).is_valid():
		(tween as Tween).kill()
	player.remove_meta("sfx_fade")


## Fades a one-shot out over `seconds` (game time), then stops it.
func fade_out(player: AudioStreamPlayer, seconds: float) -> void:
	if player == null or not is_instance_valid(player) or not player.playing:
		return
	_kill_fade(player)
	var tween: Tween = create_tween()
	player.set_meta("sfx_fade", tween)
	tween.tween_property(player, "volume_db", SILENT_DB, maxf(seconds, 0.001))
	tween.tween_callback(player.stop)


# --- honey_pour: starts with the fill tween, fades at JarFill.set_full ---

static func pour_start(jar: Node) -> void:
	if instance == null or not is_instance_valid(jar):
		return
	var player: AudioStreamPlayer = instance.play("honey_pour")
	if player == null:
		return
	jar.set_meta("pour_player", player)
	jar.tree_exiting.connect(func() -> void: pour_stop(jar), CONNECT_ONE_SHOT)   # a jar freed mid-fill ends its pour


static func pour_stop(jar: Node) -> void:
	if instance == null or not is_instance_valid(jar) or not jar.has_meta("pour_player"):
		return
	var player: Variant = jar.get_meta("pour_player")
	jar.remove_meta("pour_player")
	if player is AudioStreamPlayer and is_instance_valid(player as AudioStreamPlayer):
		instance.fade_out(player as AudioStreamPlayer, POUR_FADE_SECONDS)


# --- the crank: file per Gearing level, volume follows the spin (item 5) ---

## Called each frame by centrifuge.gd while it spins. `level` picks the file at the start only (-1 keeps it).
## `speed_fraction` is spin_speed / spin_max; `fade` is 1, or falls to 0 as the barrel eases to rest.
func crank_update(level: int, speed_fraction: float, fade: float) -> void:
	var preset: Dictionary = _preset("crank_loop")
	if preset.is_empty():
		return
	if not _crank_on:
		var files: Array[String] = _files(String(preset.get("path", "")))
		if files.is_empty():
			return
		_crank_level = clampi(maxi(level, 0), 0, files.size() - 1)   # a level past the last file uses the last
		var stream: AudioStream = _stream(files[_crank_level], true)
		if stream == null:
			return
		_apply(_crank, "crank_loop", preset, stream)
		_crank_on = true
		_crank.play()
		_last_variant["crank_loop"] = _crank_level
		played.append("crank_loop")
	var loud: float = clampf(speed_fraction, 0.0, 1.0)
	_crank.volume_db = float(preset.get("volume_db", 0.0)) - _cfg().sfx_crank_spin_db_range * (1.0 - loud) \
			+ linear_to_db(clampf(fade, 0.001, 1.0))


func crank_stop() -> void:
	if _crank_on:
		_crank_on = false
		_crank.stop()


# --- the bee hum: variant by drawn bees, volume by view (item 5) ---

func _desired_hum_variant() -> int:
	var cfg: GameConfig = _cfg()
	var economy: Node = get_node_or_null("/root/Economy")   # by path so the script also compiles in --script test runs (as dev_panel.gd)
	if economy == null:
		return 0
	var drawn: int = mini(int(economy.call("bee_count")), cfg.visual_bee_cap)   # the count bees.gd draws
	return 1 if drawn >= cfg.sfx_bee_hum_many_bees else 0


func _hum_view_db() -> float:
	var cfg: GameConfig = _cfg()
	var in_hive: bool = false
	if _main != null:
		in_hive = int(_main.get("zoom")) != 0 or (_main.has_method("at_second_stop") and bool(_main.call("at_second_stop")))
	return cfg.sfx_bee_hum_db_hive if in_hive else cfg.sfx_bee_hum_db_farm


func _start_hum() -> void:
	var preset: Dictionary = _preset("bee_hum")
	if preset.is_empty():
		return
	var files: Array[String] = _files(String(preset.get("path", "")))
	if files.is_empty():
		return
	_hum_variant = mini(_desired_hum_variant(), files.size() - 1)
	var stream: AudioStream = _stream(files[_hum_variant], true)
	if stream == null:
		return
	_hum_target = _hum_view_db()
	_hum_db = _hum_target
	_apply(_hum, "bee_hum", preset, stream)
	_hum.volume_db = _hum_db + float(preset.get("volume_db", 0.0))
	_hum.play(_rng.randf() * maxf(stream.get_length() - 0.1, 0.0))   # a random point in the file (cut r3)
	_hum_last_pos = _hum.get_playback_position()
	_last_variant["bee_hum"] = _hum_variant
	played.append("bee_hum")


func _update_hum() -> void:
	if not _hum.playing:
		return
	var preset: Dictionary = _preset("bee_hum")
	var target: float = _hum_view_db()
	if target != _hum_target:
		_hum_target = target
		if _hum_tween != null and _hum_tween.is_valid():
			_hum_tween.kill()
		_hum_tween = create_tween()
		_hum_tween.tween_property(self, "_hum_db", target, maxf(_cfg().zoom_seconds, 0.001))   # over the camera's zoom time
	_hum.volume_db = _hum_db + float(preset.get("volume_db", 0.0))
	var pos: float = _hum.get_playback_position()
	if pos < _hum_last_pos - HUM_WRAP_SECONDS:   # the loop wrapped: swap the variant here, at the loop end
		var want: int = _desired_hum_variant()
		var files: Array[String] = _files(String(preset.get("path", "")))
		if not files.is_empty():
			want = mini(want, files.size() - 1)
			if want != _hum_variant:
				var stream: AudioStream = _stream(files[want], true)
				if stream != null:
					_hum_variant = want
					_hum.stream = stream
					_hum.play()
					_last_variant["bee_hum"] = want
					pos = 0.0
	_hum_last_pos = pos


# --- the meadow bed: once through, then a random gap, forever (item 5) ---

func _start_meadow() -> void:
	var preset: Dictionary = _preset("meadow_bed")
	if preset.is_empty():
		return
	var files: Array[String] = _files(String(preset.get("path", "")))
	if files.is_empty():
		return
	var stream: AudioStream = _stream(files[0], false)
	if stream == null:
		return
	_apply(_meadow, "meadow_bed", preset, stream)
	_meadow.play()
	_meadow_state = MeadowState.PLAYING
	_last_variant["meadow_bed"] = 0
	played.append("meadow_bed")


func _on_meadow_finished() -> void:
	var cfg: GameConfig = _cfg()
	_meadow_state = MeadowState.GAP
	_meadow_left = _rng.randf_range(minf(cfg.sfx_meadow_gap_min, cfg.sfx_meadow_gap_max), maxf(cfg.sfx_meadow_gap_min, cfg.sfx_meadow_gap_max))


func _process(delta: float) -> void:
	_clock += delta
	_update_hum()
	_update_arrive_volume()
	if _meadow_state == MeadowState.GAP:
		_meadow_left -= delta
		if _meadow_left <= 0.0:
			_start_meadow()
	elif _meadow.playing:
		_meadow.volume_db = _cfg().sfx_meadow_db + float(_preset("meadow_bed").get("volume_db", 0.0))


# --- the hooks: one connect per existing signal ---

## Connects the existing signals of the farm (idempotent; main.gd calls it again once its own nodes are found).
func wire() -> void:
	if _main == null:
		return
	_link(_main.find_child("Honeycomb", true, false), &"cell_scraped", _on_cell_scraped)
	_link(_main.find_child("Centrifuge", true, false), &"jar_bottled", _on_jar_bottled)
	var truck: Node = _main.find_child("Truck", true, false)
	_link(truck, &"sold", _on_sold)
	_link(truck, &"departed", _on_departed)
	if truck != null and truck.has_signal(&"return_leg") and not truck.is_connected(&"return_leg", _on_return_leg):
		truck.connect(&"return_leg", _on_return_leg)   # written out (not _link) so contract_check sees the listener
	var patches: Node = _main.find_child("PatchSlots", true, false)
	if patches != null and patches.has_method("planted_count") and not patches.is_connected(&"planted", _on_planted):
		_patches_planted = int(patches.call("planted_count"))   # only a count that rises from here plays
	_link(patches, &"planted", _on_planted)
	_link(_main.find_child("VictoryOverlay", true, false), &"shown", _on_victory)
	_link(get_node_or_null("/root/Economy"), &"upgrade_changed", _on_upgrade_changed)


func _link(node: Node, signal_name: StringName, callable: Callable) -> void:
	if node != null and node.has_signal(signal_name) and not node.is_connected(signal_name, callable):
		node.connect(signal_name, callable)


func _on_cell_scraped(_cell: int, _value: float, _where: Vector3) -> void:
	play("uncap_pop")


func _on_jar_bottled(_count: int) -> void:
	play("lid_pop")


func _on_sold() -> void:
	pass   # 0.3.5 row 8: sale_coins plays when the coins land on the counter (farm_ui.gd), not at the sale


func _on_departed() -> void:
	play("truck_start")
	play_later("truck_drive_off", _cfg().sfx_drive_off_delay)


## 0.3.5 row 9: truck_arrive starts with the return leg so it ends on arrival (the sound is as long as the trip's last slice).
func _on_return_leg() -> void:
	_arrive_player = play("truck_arrive")
	_arrive_truck = _main.find_child("Truck", true, false) if _main != null else null
	_update_arrive_volume()


## Row 16: truck_arrive volume = preset volume + sfx_arrive_start_db x (1 - return-leg progress): faint at the start, full on arrival.
func arrive_db(progress: float) -> float:
	return _base_db("truck_arrive") + float(_preset("truck_arrive").get("volume_db", 0.0)) + _cfg().sfx_arrive_start_db * (1.0 - clampf(progress, 0.0, 1.0))


func _update_arrive_volume() -> void:
	if _arrive_player == null or not is_instance_valid(_arrive_player) or not _arrive_player.playing or _arrive_truck == null \
			or not is_instance_valid(_arrive_truck) or _arrive_player.get_meta("sfx_id", "") != "truck_arrive":
		return
	var start: float = float(_arrive_truck.call("return_leg_start"))
	var span: float = maxf(float(_arrive_truck.call("trip_seconds")) - start, 0.001)
	_arrive_player.volume_db = arrive_db((float(_arrive_truck.get("trip_elapsed")) - start) / span)


func _on_planted(count: int) -> void:
	var added: bool = count > _patches_planted
	_patches_planted = count
	if added:
		play("patch_dig")
		play_later("patch_thump", _cfg().sfx_thump_after_dig)


func _on_victory() -> void:
	play("victory")


## Only a Buy (economy.gd sets `buying` around it) makes a sound; the Dev panel and a load set levels without one.
func _on_upgrade_changed(_id: String, level: int) -> void:
	var economy: Node = get_node_or_null("/root/Economy")
	if economy != null and bool(economy.get("buying")):
		_pitch_override = upgrade_pitch(level)
		play("buy_upgrade")
		_pitch_override = -1.0


## 0.3.5 row 12: buy_upgrade pitch = 1 + sfx_upgrade_pitch_step x level, capped at sfx_upgrade_pitch_max (jitter is the preset's).
func upgrade_pitch(level: int) -> float:
	var cfg: GameConfig = _cfg()
	return minf(1.0 + cfg.sfx_upgrade_pitch_step * float(maxi(level, 0)), cfg.sfx_upgrade_pitch_max)


# --- ui_tap: every BaseButton under the UI, connected as nodes enter the tree ---

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		_hook_button(node as BaseButton)


func _hook_buttons(node: Node) -> void:
	if node is BaseButton:
		_hook_button(node as BaseButton)
	for child: Node in node.get_children():
		_hook_buttons(child)


func _hook_button(button: BaseButton) -> void:
	if _main == null or not _main.is_ancestor_of(button) or button.has_meta("sfx_tap"):
		return
	button.set_meta("sfx_tap", true)
	UiPress.hook(button)   # 0.3.5 item 7: the press squash
	button.pressed.connect(_on_button_pressed.bind(button))


func _on_button_pressed(button: BaseButton) -> void:
	if not is_instance_valid(button) or String(button.name) in BUY_BUTTON_NAMES or _in_dev_panel(button):
		return
	play("ui_tap")


func _in_dev_panel(node: Node) -> bool:
	var parent: Node = node.get_parent()
	while parent != null and parent != _main:
		if parent.name == &"DevPanel":
			return true
		parent = parent.get_parent()
	return false
