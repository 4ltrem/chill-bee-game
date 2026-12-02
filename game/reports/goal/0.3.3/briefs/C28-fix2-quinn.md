Goal agent run `0.3.3`, fix round 2 for goal C28 of `game/specs/0.3.3-playtest-fixes.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. You alone work this round: Patricia put the fault in tests/. Check each failing test against the spec text: if it expects what the spec does not say (a wrong expectation, or state left over from an earlier run in the same scene), fix the test and quote the spec line beside it; if the game breaks the spec, change nothing and say which file and line: the next round goes to the code owners. Where the spec does not say what the game should do, change nothing for it and write one line ending `(designer)`: the question, with options A: and B:. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    snapshot  11 passed, 1 failed  (godot exit 1, 0 noise lines dropped)  game/reports/_runs/20261202-040203/snapshot.log
    FAIL  the Mesh scale follows 1.3 -> 1 over 0.18 s with a back-out ease at every sample (worst 0.0123); diag: [t=0.0069 got=1.2361 want=1.2484] [t=0.0151 got=1.1926 want=1.1947] [t=0.0300 got=1.1127 want=1.1144] [t=0.0452 got=1.0530 want=1.0

Patricia (last round):
Fixed one thing; the round 1 batch 1 failure is still open (`diag needed`).

- **Changed:** `game/scripts/default_config.tres` still had `camera_pan_seconds = 1.2`, which overrode the new 0.6 default in `game_config.gd`. It now reads 0.6. The Dev labels "Hive zoom (s)" and "Centrifuge zoom (s)" were already in `dev_panel.gd`.
- **Placeholder:** `default_config.tres`: `camera_pan_seconds` 1.2 -> 0.6, per spec item 28. The designer settles it at play-test.
- **Not explained:** the diag shows jars before=1, after=3 and state=2 (DONE). The code in `centrifuge.gd` bottles floor(3.2) = 3, so bottling probably had not finished when the test read the count. I can't tell whether the test's wait is too short.
- **Diag needed:** the centrifuge state and `jars_bottled` against `_bottle_count` at the moment the test reads. Also the test's wait time against `bottling_seconds()` × 3.
- **Lambda errors:** the "invalid instance" errors come from outside what I changed. I can't trace them from the log.

I ran no tests, as instructed.

Spec text:
28. **A faster centrifuge zoom, and both zoom timings in Dev** (designer, 2026-11-30, play-test: "I want the zoom for the centrifuge to be faster, I couldn't find parameters for the hive and centrifuge zoom"). Today the camera pans from the hive (first stop) to the centrifuge (second stop) over `camera_pan_seconds` = 1.2 ("slow on purpose"), the hive zoom in and out takes `zoom_seconds` = 0.6, and the Dev panel (`dev_panel.gd`, which builds a row for every exported config value) already has a row for each, but under its key name, so the designer could not find them. After this change `camera_pan_seconds` defaults to 0.6 (placeholder) and those two rows are relabelled "Hive zoom (s)" for `zoom_seconds` and "Centrifuge zoom (s)" for `camera_pan_seconds`, that changes the value live (the next zoom or pan uses it). Tests that wait on these keys read them from config, as today, so they still pass. The designer settles both values at play-test.

Reply in at most 150 words.