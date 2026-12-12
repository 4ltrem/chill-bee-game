Goal agent run `0.4`, fix round 1 for goal C10 of `game/specs/0.4-full-automation.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. Update only a test whose expectation this change of the spec replaces, and quote the spec line in a comment beside it. Any other failure is a finding against the code: leave the test and say which. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
    FAIL  round 1: all 10 jars bottled over 7 batches (the leftover fractions were carried, none lost); diag: [in_bucket=16 TOTAL=50 pile=0 bucket=20 state=3] (expected 10, got 28)
    FAIL  round 1: bucket EMPTY at the end (expected 0, got 3)
    FAIL  round 1: bucket open at the end (expected true, got false)
    FAIL  round 2: the bucket is EMPTY (expected 0, got 3)
    FAIL  round 2: fork shows at a full hive
    FAIL  round 2: the fork icon floats above the hive
    FAIL  round 2: the fork icon sits at its anchor's projected position
    FAIL  round 2: tapping the fork raised a frame
FAIL    ui        12 passed, 1 failed  (godot exit 1, 0 noise lines dropped)  game/reports/_runs/20261212-021742/ui.log
    FAIL  toggled off: the outline is gone again (24 samples still differ)
FAIL    touch     3 passed, 1 failed  (godot exit 1, 0 noise lines dropped)  game/reports/_runs/20261212-021742/touch.log
    FAIL  touch hold of 2.00 s counts about 1 + T x rate = 11.0 turns (got 8)

Spec text:
10. **Save and load** (roadmap row 9, implied row; GDD §7: "Until a save system exists, every launch is a new farm, so Welcome back and Offline Earnings wait for saving."). Today nothing saves the farm: the only files the game writes are the Dev overrides `user://dev_config.json` (`game_config.gd`:287; `dev_panel.gd`:126), the Settings choice `user://settings.json` (`settings_ui.gd`:22, :286) and input recordings under `user://recordings` (`input_recorder.gd`:9); money and levels live only in the `Economy` autoload (`economy.gd`:11-13, :66). After this change a new `save_game.gd` writes `user://save.json` (`save_path`, which tests point at a scratch file as `settings_ui.gd`:22 does): a `version` number, the device-clock time stamp (`Time.get_unix_time_from_system()`), money, every upgrade level, the phase, Habitat Health and whether `thriving` has fired, the hive's cell states, overflow and pending honey, the pile, the centrifuge's unbottled jars, the truck's bed and crate jars, and whether the first-time hint has ended. It saves every `save_interval_seconds` (placeholder 30), after each purchase and sale, and when the app is paused or closed. At launch, before the welcome screen, it loads the file if one exists: the farm comes back as saved, in the farm view. A batch in progress loads as a FULL bucket holding the same unbottled jars; a truck that was away loads home with its held money credited. A missing, unreadable or newer-version file starts a new farm, as today, with no crash. With `save_enabled` false nothing is read or written.

Reply in at most 150 words.