extends "res://tests/test_fork_icon.gd"

# Quinn: 0.3.6 item 5 (the audio exit leak), written from game/specs/0.3.6-after-final-polish.md before the code.
# The leak itself (a .ogg playback still held by the audio thread at --quit-after) shows only in `godot_run.py start`; Rex runs 10 of them
# (T5.1, the report cites the 10 run folders). This unit test pins the cause the spec names ("a looping AudioStreamPlayer still playing
# when the tree is freed"): when main leaves the tree, no AudioStreamPlayer under it is playing or holds a playback.
# Node names (existing): SfxPlayer (the bee hum and meadow bed loops, via loop_player), MusicPlayer.


func _ax_players(m: Node) -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	for n in m.find_children("*", "AudioStreamPlayer", true, false):
		out.append(n as AudioStreamPlayer)
	return out


# goal T5.1
## Start the game, let the loops run, take main out of the tree (what the tree free does first): nothing plays, no playback is held. Twice.
func t_audio_exit_leaves_no_looping_player_playing_or_holding_a_playback_twice() -> void:
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco().call("reset")
		var m: Node = await _mk_main()
		ck(m != null, "%s step start: the game starts" % L)
		if m == null:
			_fin()
			return
		await _frames(6)
		var players: Array[AudioStreamPlayer] = _ax_players(m)
		var playing: int = 0
		for p in players:
			if p.playing:
				playing += 1
		ck(playing > 0, "%s step start: at least one looping player is playing before the exit (else the test proves nothing)" % L)
		var sfx: Node = _nn(m, "SfxPlayer")
		if sfx != null:
			for id in ["bee_hum", "meadow_bed"]:
				var lp: AudioStreamPlayer = sfx.call("loop_player", id)
				ck(lp != null and lp.playing, "%s step start: %s plays before the exit" % [L, id])
		m.get_parent().remove_child(m)   # fires _exit_tree on every node, as the tree free does at --quit-after
		for p in players:
			ck(not p.playing, "%s step exit: %s is not playing after the tree exit" % [L, p.get_path() if p.is_inside_tree() else p.name])
			ck(p.get_stream_playback() == null, "%s step exit: %s holds no stream playback after the tree exit" % [L, p.name])
		_pt_drop(m)
	_eco().call("reset")
	_fin()
