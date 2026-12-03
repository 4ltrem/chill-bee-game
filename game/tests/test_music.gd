extends "res://tests/test_loops.gd"

# Quinn: 0.3.4 item 6 (the backing-track slot), written from game/specs/0.3.4-audio.md, contract line T6.1.
# Spec names used: child MusicPlayer of main, the file res://assets/audio/music/main_theme.ogg, the Music bus.
# The spec fixes the no-file case only: nothing plays and the game starts without error (one warning, not capturable here).

const MU_TRACK: String = "res://assets/audio/music/main_theme.ogg"


func _mu_any_playing(node: Node) -> bool:
	if node is AudioStreamPlayer and (node as AudioStreamPlayer).playing:
		return true
	if node.has_method("is_playing") and bool(node.call("is_playing")):
		return true
	for c in node.get_children():
		if _mu_any_playing(c):
			return true
	return false


## No main_theme.ogg: the game starts, MusicPlayer exists and plays nothing. Twice.
# goal T6.1
func t_music_player_plays_nothing_when_main_theme_ogg_is_absent_twice() -> void:
	ck(not ResourceLoader.exists(MU_TRACK) and not FileAccess.file_exists(MU_TRACK),
			"precondition: %s is absent (this test is the no-file case; drop the file and it no longer applies)" % MU_TRACK)
	if ResourceLoader.exists(MU_TRACK) or FileAccess.file_exists(MU_TRACK):
		_fin()
		return
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco().call("reset")
		var m: Node = await _mk_main()
		ck(m != null, "%s step start: the game starts without the track" % L)
		if m == null:
			_fin()
			return
		await _frames(6)
		var mp: Node = _nn(m, "MusicPlayer")
		ck(mp != null, "%s step start: main has the child MusicPlayer" % L)
		if mp != null:
			ck(mp.get_parent() == m, "%s step start: MusicPlayer is a child of main" % L)
			ck(not _mu_any_playing(mp), "%s step start: MusicPlayer is not playing" % L)
			ck(mp.find_children("*", "AudioStreamPlayer", true, false).is_empty(),
					"%s step start: no player node was made for a missing file" % L)
		_pt_drop(m)
	_eco().call("reset")
	_fin()
