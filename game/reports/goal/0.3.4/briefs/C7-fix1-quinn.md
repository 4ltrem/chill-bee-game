Goal agent run `0.3.4`, fix round 1 for goal C7 of `game/specs/0.3.4-audio.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. Update only a test whose expectation this change of the spec replaces, and quote the spec line in a comment beside it. Any other failure is a finding against the code: leave the test and say which. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    start     2 errors  (godot exit 1 (1 is normal here), 4 noise lines dropped)  game/reports/_runs/20261203-014231/start.log
    ERROR: Signal 'toggled' is already connected to given callable 'Node(settings_ui.gd)::set_audio_on' in that object.
    ERROR: Signal 'toggled' is already connected to given callable 'Node(settings_ui.gd)::set_audio_on' in that object.
    ERROR: Signal 'toggled' is already connected to given callable 'Node(settings_ui.gd)::set_audio_on' in that object.
    ERROR: Signal 'toggled' is already connected to given callable 'Node(settings_ui.gd)::set_audio_on' in that object.
    ERROR: Signal 'toggled' is already connected to given callable 'Node(settings_ui.gd)::set_audio_on' in that object.
    ERROR: Signal 'toggled' is already connected to given callable 'Node(settings_ui.gd)::set_audio_on' in that object.
    ERROR: Signal 'toggled' is already connected to given callable 'Node(settings_ui.gd)::set_audio_on' in that object.

Spec text:
7. **Sound and Music switches in Settings** (GDD §8: "sound effects, and music can each be turned on or off"). Today `SettingsPanel` has only the language row. After this change it has two more rows under it, **Sound** and **Music** (keys `settings_sound`, `settings_music`; EN "Sound" / "Music", FR "Sons" / "Musique"), each an on/off switch, both on by default. Off mutes its bus (`AudioServer.set_bus_mute`) at once; on unmutes it. The two choices are saved to `user://settings.json` and loaded at start, so they survive a restart (the language is not saved today and stays as it is). The rows' look and sizes are placeholders confirmed at play-test. Patricia adds the two keys to `translations/` and to `content/ui-labels.md` (its tables and CSV block), marked placeholder, as items 12 and 24 of 0.3.3 did.

Reply in at most 150 words.