Goal agent run `0.4`, fix round 2 for goal C1 of `game/specs/0.4-full-automation.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. You alone work this round: Patricia put the fault in tests/. Check each failing test against the spec text: if it expects what the spec does not say (a wrong expectation, or state left over from an earlier run in the same scene), fix the test and quote the spec line beside it; if the game breaks the spec, change nothing and say which file and line: the next round goes to the code owners. Where the spec does not say what the game should do, change nothing for it and write one line ending `(designer)`: the question, with options A: and B:. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    unit      352 passed, 2 failed  (godot exit 1, 16637 noise lines dropped)  game/reports/_runs/20261212-122854/unit.log
    FAIL  t_crate_fulls_fly_to_truck_on_return  exactly truck_capacity_jars (3) full jars flew from the crate onto the truck; diag: traces=21 loaded=3 crate=2 away=false: expected 3 got 2  (1025 ms)
    FAIL  t_quickbuy_every_quick_note_fits_one_line_in_the_bar_en_fr  en long_fork: the bar [P: (-8, 1069), S: (600, 195)] stays whole on screen (diag: viewport [P: (0, 0), S: (720, 1280)], bar local pos (-8, 1069), bar min (600, 195), label si
    ERROR: Parameter "m" is nulTIME  t_bottling_35_single_cells_is_2_jars  382 ms wall
    ERROR: Parameter "m" is nuTIME  t_combs_fill_frame_and_hive_whole  438 ms wall
    ERROR: Parameter "m" is TIME  t_dev_button_clear_of_hud  18823 ms wall
    ERROR: Parameter "m" isTIME  t_dev_show_welcome_and_show_victory_buttons_show_their_overlays_twice  663 ms wall
    ERROR: Parameter "m"TIME  t_hive_five_upright_frames_four_walls  480 ms wall

Patricia (last round):
Nothing changed. This needs `diag needed`.

The failing row is `deep_frame`, the third Tools row in the first zoom (`_tools_ids` in `shop_ui.gd`, :237). It fails only after `long_fork` was added as the second row, and it fails in English runs 1 and 2. I can't see why from the code.

Three rows should fit the sheet. It runs from `SHEET_TOP` 120 to the bottom of a 1280 px view, and the Hive tab holds five rows plus tabs. In Tools mode the tabs are hidden, so there is more room. A sizing cause is therefore unproven, and I won't guess a fix.

The next round should ask Quinn to print these in `_tl_open_check` when the `deep_frame` check fails:
- `get_viewport_rect()` and the sheet's global rect.
- The global rect of `Row_heated_fork`, `Row_long_fork` and `Row_deep_frame`.
- `ShopRowsScroll` rect, `scroll_vertical` and its content's minimum height.
- Whether `Row_long_fork` shows its gate line.

The two `Parameter "m" is null` lines (`t_adv_tap_back…`, `t_focus_styles`) are engine noise, not failures. No placeholders changed and no touch targets or fonts were raised.

Spec text:
1. **Long Fork: one sweep uncaps the whole frame** (roadmap row 1; GDD §2 Stage 1: "With the Long Fork (Tree B), tapping the fork icon hands the player the Long Fork, which uncaps the entire frame in one sweep."; §3 Tree B: "unlocks at Heated Fork level 3, one-time cost $200, provisional"). Today `Economy.UPGRADE_IDS` (`economy.gd`:61) has no Long Fork, and each drag point uncaps only the Capped cells inside the fork head's ellipse (`honeycomb.gd` `uncap_footprint`, :519, and `uncap_ellipse`, :542), which only Heated Fork's reach grows. After this change a one-time `long_fork` row (cost `long_fork_cost` $200, locked until Heated Fork reaches `long_fork_unlock_heated_level` 3, gate line "Needs Heated Fork 3") sits in the Shop's Hive tab after Heated Fork and among the first zoom's Tools rows (`shop_ui.gd` `_tools_ids`, :226). With it owned, every Capped cell in the same grid column as a cell the footprint covers uncaps too, so one stroke along the frame from its first column to its last uncaps every cell. Heated Fork's reach still applies; without the Long Fork nothing changes. The fork that grows out of the Harvest icon shows Bob's `LongHead` group (a colorbox head whose tines span the frame's rows) in place of `Head`, and the heat pulse tints it as it tints `Head`.

Reply in at most 150 words.