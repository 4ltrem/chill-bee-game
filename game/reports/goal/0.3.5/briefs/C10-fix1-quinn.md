Goal agent run `0.3.5`, fix round 1 for goal C10 of `game/specs/0.3.5-juice-pass.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. Update only a test whose expectation this change of the spec replaces, and quote the spec line in a comment beside it. Any other failure is a finding against the code: leave the test and say which. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    unit      304 passed, 1 failed  (godot exit 1, 15388 noise lines dropped)  game/reports/_runs/20261204-144751/unit.log
    FAIL  t_flower_patch_b  Head1 has a StandardMaterial3D | Head2 has a StandardMaterial3D | Head3 has a StandardMaterial3D | Head4 has a StandardMaterial3D | HeadTall has a StandardMaterial3D | FlowerPatch1 Head1 has a material_override Stand
    ERROR: Parameter "m" TIME  t_adv_double_tap_shop_settings_journal_same_frame_and_two_frames_hint_off_on_twice  6215 ms wall
    ERROR: Trying to call a lambda with an invalid instance.
    SCRIPT ERROR: Attempt to call function '<anonymous lambda>(lambda) (Callable)' on a null instance.
    ERROR: Trying to call a lambda with an invalid instance.
    SCRIPT ERROR: Attempt to call function '<anonymous lambda>(lambda) (Callable)' on a null instance.

Spec text:
10. **Tests and shots run with juice off** (proposal "Other systems"). Today tests, `ui_shots.py`, vote shots and the `model_snap.py` icon recipes run with no juice to switch off. After this change every test run sets `juice_enabled = false` the way it sets `show_hint = false`, except the juice tests; `ui_shots.py`, `model_shots.py`, `model_snap.py` and the style shots pass `--set juice_enabled=false`, so particle randomness never changes a picture. (The shot-tool flags are tooling: the main session adds them before the run.)

Reply in at most 150 words.