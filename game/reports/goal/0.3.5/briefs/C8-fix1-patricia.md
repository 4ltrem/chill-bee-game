Goal agent run `0.3.5`, fix round 1 for goal C8 of `game/specs/0.3.5-juice-pass.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: scripts/

You alone work this round. If the cause is in Bob (scenes/)'s folder, change nothing and say which file and line: the next round goes to them. Change only what a failing row names; every other value, pose and position stays as it is (0.1.4: a lid fix asked to change the end also moved the open pose). If neither the failure message nor the code shows the cause, do not guess a fix: change nothing for it and write `diag needed` with the values that would show the cause; the next round asks Quinn to print them. STYLE_GUIDE minimums are approved values, not votes: raise a touch target below 120 px to 120 and a font below 28 px to 28 without asking, and say so in your reply. Where a panel sits, how it opens and what fits on screen come from the designer's Claude Design canvas: read `UI_DESIGN.md` and the matching board in `proposals/design/ui-screens-mockup/project/` for the look and placement of what the spec item asks for. Build only what the spec asks (a board part it does not name, like tabs, waits for a later revision); where the spec text differs, the spec wins. Before writing any `(designer)` row, look for the answer in `UI_DESIGN.md`, the canvas boards, `README.md` (Outstanding TBDs), `proposals/design/ui-screens.md` and `_meta/sessions/*/decisions.md`: if one answers it, apply that answer and cite the file. If the topic is already a listed TBD, build the placeholder, name the TBD and go on; it is not a question. Ask only when none of them covers it. This spec's visuals are placeholders (front matter `visuals: placeholder`): you may set a size, offset, font size or margin when a failing row needs it. Keep it close to the canvas board, change only the numbers the row needs, and list each as `placeholder: <file>: <old> -> <new>`; the designer confirms them at play-test. tests:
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