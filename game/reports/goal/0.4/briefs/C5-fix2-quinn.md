Goal agent run `0.4`, fix round 2 for goal C5 of `game/specs/0.4-full-automation.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. You alone work this round: Patricia put the fault in tests/. Check each failing test against the spec text: if it expects what the spec does not say (a wrong expectation, or state left over from an earlier run in the same scene), fix the test and quote the spec line beside it; if the game breaks the spec, change nothing and say which file and line: the next round goes to the code owners. Where the spec does not say what the game should do, change nothing for it and write one line ending `(designer)`: the question, with options A: and B:. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
    FAIL  t_quickbuy_preview_shows_icon_of_level_buy_gives_twice  run 1 buy 46 (faster_delivery at level 4) step before: the bar's tile shows | run 1 buy 46 (faster_delivery at level 4) step before: the bar shows faster_delivery_5.png | run 1 s
    FAIL  t_quickbuy_shows_lowest_price_row_name_and_price_en_fr_hides_when_none_left  en step 46 (next=faster_delivery): the bar matches the spec: expected [] got ["no bar label shows the quick note \'-15% Trip\' (en) for next=faster_delivery;
    FAIL  t_rowdesc_every_shop_row_has_desc_and_note_en_fr_twice  run 1 en step open: the Shop shows all eight rows over its tabs: expected 8 got 9 | run 1 fr step open: the Shop shows all eight rows over its tabs: expected 8 got 9 | run 2 en s
    FAIL  t_rowdesc_rows_no_overlap_every_tab_on_screen_hive_five_at_720_twice  run 1 level 0 step tab Hive: rows apart and whole on screen: expected [] got ["run 1 level 0 tab Hive: Row_auto_sell is not whole on screen [P: (24, 1232), S: (672,
    FAIL  t_shop_no_row_overlaps_other_controls  row 'Auto-Sell' is whole on screen without scrolling (item 14)  (704 ms)
    SCRIPT ERROR: Compile Error: Identifier not found: Economy
    SCRIPT ERROR: Compile Error:
    SCRIPT ERROR: Compile Error:
    SCRIPT ERROR: Compile Error:
    SCRIPT ERROR: Compile Error:
FAIL    touch     3 passed, 1 failed  (godot exit 1, 0 noise lines dropped)  game/reports/_runs/20261212-093708/touch.log
    FAIL  6 touch taps spaced past the cap count exactly 6 turns (got 7)

Patricia (last round):
Not run, per the brief. One change in `scripts/shop_ui.gd` (`_build_header_and_tabs`): `_wrap_in_scroll` was never called, so `ShopTabsScroll` and `ShopRowsScroll` didn't exist. I now wrap the tab row and `ShopRows` in them. The Hive tab's sixth row (Deep Frame) should then scroll instead of running off the 1280 px sheet. That targets the "whole on screen, or reachable by scrolling" failures.

**Quinn:** these failures are stale test expectations, and the spec (item 5) wins:
- Total rows are now 9 and the Hive tab has 6; the tests expect 8 and 5.
- `t_shop_rows_order_and_level_text` expects Auto-Sell at row 6, but Deep Frame is now row 6 (after `faster_delivery`).

**Unexplained:** the "Identifier not found: Economy" compile errors. The output doesn't say which script triggers them. `diag needed`: the script path from the full error. A script that names `Economy` directly (e.g. `save_game.gd`) compiled under `--script` would do it.

No placeholders or touch-target changes.

Spec text:
5. **Deep Frame: more jars per frame** (roadmap row 5; GDD §3 Tree B: "Increases frame capacity from 2 jars to 5 jars per frame (10 to 25 jars per full hive) ... (base cost $150, 1.45x growth, max level 3)"). Today every frame holds `frame_jars` 2 jars (`game_config.gd`:10) over `grid_cols` × `grid_rows` cells (:25-26; `cells_per_frame`, :294), so a cell is worth `cell_value()` (:299), a full hive's `capacity` is 10 jars (`hive.gd`:48), and `centrifuge.gd` `turns_needed` (:250) reads `frame_jars` too. The hive allocates its frames once (`hive.gd` `_init` and `_alloc`, :57-70). After this change a `deep_frame` row (`deep_frame_base_cost` $150, `deep_frame_cost_growth` 1.45, `deep_frame_max_level` 3) sits in the Hive tab and among the first zoom's Tools rows. Jars per frame are `frame_jars + deep_frame_jars_per_level × level` (`deep_frame_jars_per_level` 1: 2, 3, 4, 5 jars, so 10 to 25 per full hive), and every reader of the per-frame jars (`cell_value`, `capacity`, `turns_needed`) uses that value. On a purchase the hive rebuilds its frames at the new size keeping its stored jars (within one cell's worth); while a frame is raised in the zoom the rebuild waits until the zoom ends.

Reply in at most 150 words.