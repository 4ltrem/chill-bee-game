Goal agent run `0.3.5`, fix round 1 for goal C7 of `game/specs/0.3.5-juice-pass.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: scripts/

You alone work this round. If the cause is in Bob (scenes/)'s folder, change nothing and say which file and line: the next round goes to them. Change only what a failing row names; every other value, pose and position stays as it is (0.1.4: a lid fix asked to change the end also moved the open pose). If neither the failure message nor the code shows the cause, do not guess a fix: change nothing for it and write `diag needed` with the values that would show the cause; the next round asks Quinn to print them. STYLE_GUIDE minimums are approved values, not votes: raise a touch target below 120 px to 120 and a font below 28 px to 28 without asking, and say so in your reply. Where a panel sits, how it opens and what fits on screen come from the designer's Claude Design canvas: read `UI_DESIGN.md` and the matching board in `proposals/design/ui-screens-mockup/project/` for the look and placement of what the spec item asks for. Build only what the spec asks (a board part it does not name, like tabs, waits for a later revision); where the spec text differs, the spec wins. Before writing any `(designer)` row, look for the answer in `UI_DESIGN.md`, the canvas boards, `README.md` (Outstanding TBDs), `proposals/design/ui-screens.md` and `_meta/sessions/*/decisions.md`: if one answers it, apply that answer and cite the file. If the topic is already a listed TBD, build the placeholder, name the TBD and go on; it is not a question. Ask only when none of them covers it. This spec's visuals are placeholders (front matter `visuals: placeholder`): you may set a size, offset, font size or margin when a failing row needs it. Keep it close to the canvas board, change only the numbers the row needs, and list each as `placeholder: <file>: <old> -> <new>`; the designer confirms them at play-test. tests:
    SCRIPT ERROR: Invalid get index '_squash' (on base: 'Nil').
    SCRIPT ERROR: Invalid get index '_squash' (on base: 'Nil').
    SCRIPT ERROR: Invalid get index '_squash' (on base: 'Nil').
FAIL    unit      57 passed, 3 failed  (godot exit 1, 2858 noise lines dropped)  game/reports/_runs/20261204-045710/unit.log
    FAIL  t_fork_fill_covers_whole_circle_at_full_hive  the fill [P: (407, 372.6026), S: (88, 88)] covers the whole drawn circle [P: (407, 376), S: (88, 88)] | the honey shape [P: (407, 372.6026), S: (88, 88)] covers the circle [P: (407, 376), 
    FAIL  t_gear_hidden_under_every_sheet_and_panel_twice  run 2 step Shop: the gear is hidden under the Shop sheet (its Close sat on the gear); diag: gear visible=true in_tree=true layer=FarmUI:<Control#3263151742564> modulate_a=1.00 rect=[P: 
    FAIL  t_settings_gear_opens_panel_languages_close_dim_twice  run 1 step gear: the sheet is whole on screen | run 2 step gear: the sheet is whole on screen  (1348 ms)
    SCRIPT ERROR: Invalid get index '_squash' (on base: 'Nil').
    SCRIPT ERROR: Invalid get index '_squash' (on base: 'Nil').
    SCRIPT ERROR: Invalid get index '_squash' (on base: 'Nil').
    SCRIPT ERROR: Invalid get index '_squash' (on base: 'Nil').
    SCRIPT ERROR: Invalid get index '_squash' (on base: 'Nil').

Spec text:
7. **UI press, icon pop-in, bob and sheet slide** (rank 5; rows 11-12; `UI_DESIGN.md` rule 11). Today buttons don't move on press, floating icons appear at once, and sheets appear at once. After this change:
   - a pressed button's drawn part squashes to `button_press_scale` (0.95) and back over `button_press_seconds` (0.08); **its touch rect never shrinks** (V11);
   - a floating icon (Harvest, Spin, Sell, the fork from 0.3.3 item 13) pops in with an overshoot over `icon_pop_in_seconds` (0.18; info cue) and then bobs `icon_bob_amplitude_px` (4 px, period `icon_bob_seconds` 2.0); the bob moves the drawn part only, the touch rect and the hint bubble's tail anchor stay at the rest position, and two icons' drawn circles never meet during a bob (V13); the full Harvest circle keeps its existing pulse;
   - a sheet (`ShopPanel`, `JournalPanel`, `SettingsPanel`) slides up over the dimmed farm over `sheet_slide_seconds` (0.2; info cue) and takes input from its first frame; item 23's draw order holds throughout the slide.

Reply in at most 150 words.