Goal agent run `0.3.5`, fix round 1 for goal C8 of `game/specs/0.3.5-juice-pass.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. Update only a test whose expectation this change of the spec replaces, and quote the spec line in a comment beside it. Any other failure is a finding against the code: leave the test and say which. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    start     4 errors  (godot exit 1 (1 is normal here), 31 noise lines dropped)  game/reports/_runs/20261204-053313/start.log
    SCRIPT ERROR: Parse Error: Could not parse global class "PatchSlots" from "res://scripts/patch_slots.gd".
    ERROR: Failed to load script "res://scripts/flower_patch.gd" with error "Parse error".
    SCRIPT ERROR: Parse Error: Expected statement, found "Indent" instead.
    ERROR: Failed to load script "res://scripts/patch_slots.gd" with error "Parse error".
    FAIL  not run: a script does not parse (see the start suite's errors)
    FAIL  not run: a script does not parse (see the start suite's errors)
    FAIL  not run: a script does not parse (see the start suite's errors)
    FAIL  not run: a script does not parse (see the start suite's errors)
    FAIL  not run: a script does not parse (see the start suite's errors)

Spec text:
8. **Patch petals and the Habitat bar tween** (rank 6; rows 7-8). Today a patch grows in over `patch_grow_seconds` (`patch_slots.gd`) and the Habitat bar jumps to its new value. After this change a planted patch bursts `patch_petal_count` (6) petals (small `PlaneMesh`, one of the three petal materials at random) as it grows in, and the Habitat bar tweens to its new value over `habitat_bar_tween_seconds` (0.4; info cue) while its blossom icon bounces once. While 0.3.3 item 16's `hint_habitat` glow shows, the bar adds no second pulse. Health is read from Economy, never from the bar's drawn width. The toast's timing is unchanged; the skip icon and Dev plant also trigger the petals.

Reply in at most 150 words.