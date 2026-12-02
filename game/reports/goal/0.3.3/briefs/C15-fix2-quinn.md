Goal agent run `0.3.3`, fix round 2 for goal C15 of `game/specs/0.3.3-playtest-fixes.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. You alone work this round: Patricia put the fault in tests/. Check each failing test against the spec text: if it expects what the spec does not say (a wrong expectation, or state left over from an earlier run in the same scene), fix the test and quote the spec line beside it; if the game breaks the spec, change nothing and say which file and line: the next round goes to the code owners. Where the spec does not say what the game should do, change nothing for it and write one line ending `(designer)`: the question, with options A: and B:. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    unit      1 passed, 2 failed  (godot exit 1, 22 noise lines dropped)  game/reports/_runs/20261201-205121/unit.log
    FAIL  t_fork_reach_by_level  Heated 0: uncapped cell 5 lies 1.00 pitches from the hit, within the reach 0.50 | Heated 0: exactly the capped cells within reach 0.50 pitches of the hit are uncapped (diag: hit=5 foot=[P: (-0.220652, -3.248631)
    FAIL  t_tools_first_zoom_sheet_fork_only_buy_blocks_exits_twice  run 1 step blocked: with the sheet open the fork scraped no cell (diag: sheet_open=true zoom=3 caps_before=47): expected 47 got 45 | run 2 step blocked: with the sheet open th

Patricia (last round):
No changes made this round.

**`t_fork_reach_by_level`:** the test still asserts the old rule, where cells within `reach_radius()` of the hit cell uncap. Item 15 replaced that with the cells under the tines' footprint, so `honeycomb.gd` (lines 430–470) does what the spec says. This test is Quinn's to update, so the next round goes to Quinn, with the footprint rule (width scaled by `reach_radius()` / `uncap_radius`).

**`t_tools_first_zoom_sheet_fork_only_buy_blocks_exits_twice`:** 2–3 cells uncap during the "sheet open" drag, and I can't tell why from the code. Uncapping only runs from `_probe`, which needs `active` and `_held`. The test's press on the dim should close the sheet and leave `_held` false. `diag needed`, and Quinn should print these:
- `active` and `_held` on the Honeycomb at each drag step.
- Which cell indices uncap, and which caller (`_probe` hit or `_follow_over_emptied`) uncaps them.
- Whether the sheet is already closed by the time the drag motion arrives.
- `head_footprint` rect, `cell_radius` and `grow` at that moment.

No placeholders or touch-target changes.

Spec text:
15. **The fork uncaps under its tines, not under the pointer** (designer, 2026-11-26, play-test: "the hitbox of the fork should be around the model not the cursor"; picked: the tines' footprint). Today `honeycomb.gd` uncaps the cell under the pointer's ray plus every capped cell within `reach_radius()` of it. After this change the cells uncapped are those under the fork's head where it sits over the comb (the tines' width across, as drawn), so what the player sees the fork touch is what uncaps; Heated Fork reach widens that footprint as it widened the radius. With item 13, nothing uncaps while the fork is still travelling out.

Reply in at most 150 words.