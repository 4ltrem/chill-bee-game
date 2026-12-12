class_name MusicPlayer
extends Node
# Implements GDD "Audio" (0.3.4 item 6): the backing-track slot. Plays main_theme.ogg looped on the Music bus
# at GameConfig.music_db if the file exists; otherwise plays nothing (one warning, no error).

const TRACK_PATH: String = "res://assets/audio/music/main_theme.ogg"
const MUSIC_BUS: String = "Music"

static var track_path_override: String = ""   # tests only: the no-file case now that main_theme.ogg exists (12/6)

var _player: AudioStreamPlayer

func _ready() -> void:
	var path: String = track_path_override if track_path_override != "" else TRACK_PATH
	if not ResourceLoader.exists(path):
		push_warning("MusicPlayer: %s not found; no backing track." % path)
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		push_warning("MusicPlayer: %s could not be loaded; no backing track." % path)
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_player = AudioStreamPlayer.new()
	_player.name = "Track"
	_player.stream = stream
	_player.bus = MUSIC_BUS if AudioServer.get_bus_index(MUSIC_BUS) >= 0 else "Master"
	_player.volume_db = GameConfig.live().music_db
	add_child(_player)
	_player.play()

func _process(_delta: float) -> void:
	if _player != null:
		_player.volume_db = GameConfig.live().music_db   # stays live in Dev

## 0.3.6 item 5: release the looping track before the tree frees (see SfxPlayer._exit_tree).
func _exit_tree() -> void:
	if _player != null:
		_player.stop()
		_player.stream = null
		AudioServer.lock()
		AudioServer.unlock()


func is_playing() -> bool:
	return _player != null and _player.playing
