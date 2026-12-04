Goal agent run `0.3.5`, fix round 1 for goal C7 of `game/specs/0.3.5-juice-pass.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. Update only a test whose expectation this change of the spec replaces, and quote the spec line in a comment beside it. Any other failure is a finding against the code: leave the test and say which. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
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