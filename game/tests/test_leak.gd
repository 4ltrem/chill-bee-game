extends "res://tests/test_fork_icon.gd"

# Quinn: 0.3.6 item 5 (the audio exit leak), written from game/specs/0.3.6-after-final-polish.md before the code.
# The contract line (10 headless starts show no leaked .ogg playback) is a process-exit fact that only `godot_run.py start`
# x10 shows (Rex runs them; the report cites the 10 run folders). What a unit test can see, whatever the cause Patricia names:
# when the game is taken out of the tree, no AudioStreamPlayer under it is still playing (loops and the one-shot pool).
# Open question: the spec names no cause, so no test pins stream refs, the pool or the thread hand-off.


## Main in the tree with the meadow bed and the hum looping and a one-shot playing: take it out of the tree (what exit does).
## Every AudioStreamPlayer under it is stopped, none keeps playing. Twice.
# goal T5.1
func t_audio_players_all_stopped_when_main_leaves_the_tree_twice() -> void:
	for run in [1, 2]:
		var L: String = "run %d" % run
		_eco().call("reset")
		var m: Node = await _mk_main()
		if m == null:
			_fin()
			return
		var sfx: Node = _nn(m, "SfxPlayer")
		if sfx == null:
			_fin()
			return
		await _frames(6)
		var meadow: AudioStreamPlayer = sfx.call("loop_player", "meadow_bed") as AudioStreamPlayer
		var hum: AudioStreamPlayer = sfx.call("loop_player", "bee_hum") as AudioStreamPlayer
		ck(meadow.playing, "%s step before exit: the meadow bed plays" % L)
		ck(hum.playing, "%s step before exit: the hum plays" % L)
		var one: AudioStreamPlayer = sfx.call("play", "sale_coins") as AudioStreamPlayer
		var players: Array[AudioStreamPlayer] = []
		for n: Node in m.find_children("*", "AudioStreamPlayer", true, false):
			players.append(n as AudioStreamPlayer)
		ck(players.size() > 0, "%s step before exit: the game holds AudioStreamPlayers (%d)" % [L, players.size()])
		ck(one == null or players.has(one), "%s step before exit: the one-shot player is one of them" % L)
		m.get_parent().remove_child(m)
		for p: AudioStreamPlayer in players:
			ck(not p.playing, "%s step exit: %s is not playing after the tree let go" % [L, p.name])
			# Godot itself stops a player on EXIT_TREE, so "not playing" alone can't tell; the leak is the stream the mixer still holds.
			ck(p.stream == null, "%s step exit: %s let go of its stream (the audio thread holds no .ogg) diag: stream=%s" % [L, p.name, str(p.stream)])
		_to_free.erase(m)
		m.free()
	_eco().call("reset")
	_fin()
