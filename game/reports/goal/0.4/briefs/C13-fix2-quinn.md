Goal agent run `0.4`, fix round 2 for goal C13 of `game/specs/0.4-full-automation.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. You alone work this round: Patricia put the fault in tests/. Check each failing test against the spec text: if it expects what the spec does not say (a wrong expectation, or state left over from an earlier run in the same scene), fix the test and quote the spec line beside it; if the game breaks the spec, change nothing and say which file and line: the next round goes to the code owners. Where the spec does not say what the game should do, change nothing for it and write one line ending `(designer)`: the question, with options A: and B:. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    unit      371 passed, 1 failed  (godot exit 1, 16619 noise lines dropped)  game/reports/_runs/20261212-110000/unit.log
    FAIL  t_journal_csv_equals_script_output  journal_csv.py output equals the committed journal.csv byte for byte (6725 vs 7032 bytes)  (71 ms)
    ERROR: Player is inactive. Call play() before requesting get_stream_playback().
    ERROR: Player is inactive. Call play() before requesting get_stream_playback().
    ERROR: Player is inactive. Call play() before requesting get_stream_playback().
    ERROR: Player is inactive. Call play() before requesting get_stream_playback().
    ERROR: Player is inactive. Call play() before requesting get_stream_playback().

Patricia (last round):
I made one fix, and the three shop failures need work outside `scripts/`. I ran no checks, as instructed.

**Fixed:** `honeycomb.gd:594` used `Economy.` directly, which gave "Identifier not found: Economy" when scripts were compiled in `--script` runs. That error is the likely cause of the compile errors across the `test_*.gd` files. I switched it to `get_node_or_null("/root/Economy")` with a null check, the same pattern `dev_panel.gd:173` uses. I made the same change in `centrifuge.gd:316`, which has the same pattern and would fail next. No placeholders changed, and no touch targets or fonts were raised.

**Not fixed:**
- **Tab split:** `shop_ui.gd` `TAB_IDS`, `TAB_OF` and `TAB_NODES` (lines 93-101) already match spec item 13, so I left them alone.
- **Tab layout:** `t_shop_sheet_rows_header_tabs_on_screen_no_overlap_every_tab` fails because `ShopTabs` is 878 px wide on a 720 px screen. I'm not sure whether the test should allow the tab row to scroll sideways, as the spec says.
- **Old-layout tests:** `t_shop_compact_layout_lists_all_eight_rows_no_tabs` and `t_shop_seven_rows_on_screen_no_scroll` also fail. They look like old-layout assertions, since the first expects the old row order and the second expects no `ScrollContainer`, which the 12/6 sheet and tab row now use. They need Quinn, and possibly `Shop.tscn` from Bob.

`diag needed`: re-run after the compile fix. If the tab-width failure remains, print each `ShopTabs` ancestor's size and clip setting.

Spec text:
13. **The Shop's Tree B rows split over three tabs** (designer 12/12, AskUserQuestion during the 0.4 run: "split the tab", then "3 tabs, 5/3/3"; the 0.4 rows no longer fit one tab at 720×1280, and on 12/6 the designer moved the sheet top to 120 so a tab fits without scrolling). Today `shop_ui.gd` `TAB_IDS` (:92) is bees, hive, habitat, research, refinery, and `TAB_OF` (:93-97) puts heated_fork, gearing, spigot_flow, faster_delivery, deep_frame and auto_sell in hive. After this change the tabs are, in order, Bees, Hive, Machines, Sales, Habitat, Research, Refinery. Hive holds Heated Fork, Long Fork, Deep Frame, Overflow Storage and Centrifuge Gearing; Machines holds the motor, the auto-scraper and Spigot Flow; Sales holds Faster Delivery, Auto-Sell and Artisanal Branding. No tab holds more than 5 rows, so every row of every tab is whole on screen at 720×1280 without scrolling. The tab row keeps its ScrollContainer (12/6), so seven tab names may scroll sideways; the tab names (EN and FR) are placeholders the designer confirms at play-test. The Tools rows in the zooms are unchanged by this item.

Reply in at most 150 words.