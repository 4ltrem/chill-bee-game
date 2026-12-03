class_name MusicPlayer
extends Node
# Implements GDD "Audio" (0.3.4 item 6): the backing-track slot. Plays main_theme.ogg looped on the Music bus
# at GameConfig.music_db if the file exists; otherwise plays nothing (one warning, no error).

const TRACK_PATH: String = "res://assets/audio/music/main_theme.ogg"
const MUSIC_BUS: String = "Music"

var _player: AudioStreamPlayer

func _ready() -> void:
	if not ResourceLoader.exists(TRACK_PATH):
		push_warning("MusicPlayer: %s not found; no backing track." % TRACK_PATH)
		return
	var stream: AudioStream = load(TRACK_PATH) as AudioStream
	if stream == null:
		push_warning("MusicPlayer: %s could not be loaded; no backing track." % TRACK_PATH)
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

func is_playing() -> bool:
	return _player != null and _player.playing
