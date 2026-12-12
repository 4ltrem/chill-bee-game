Goal agent run `0.4`, fix round 1 for goal C13 of `game/specs/0.4-full-automation.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. Update only a test whose expectation this change of the spec replaces, and quote the spec line in a comment beside it. Any other failure is a finding against the code: leave the test and say which. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    unit      32 passed, 3 failed  (godot exit 1, 2596 noise lines dropped)  game/reports/_runs/20261212-105346/unit.log
    FAIL  t_shop_compact_layout_lists_all_eight_rows_no_tabs  shop_layout 0: the compact panel lists all eight rows in order: expected ["Row_swarm", "Row_flight", "Row_heated_fork", "Row_gearing", "Row_deep_frame", "Row_spigot_flow", "Row_faste
    FAIL  t_shop_seven_rows_on_screen_no_scroll  no ScrollContainer anywhere under ShopPanel (item 14)  (698 ms)
    FAIL  t_shop_sheet_rows_header_tabs_on_screen_no_overlap_every_tab  step open: ShopTabs [P: (24, 268), S: (878, 120)] is whole on screen [P: (0, 0), S: (720, 1280)]  (923 ms)
    SCRIPT ERROR: Compile Error: Identifier not found: Economy
    SCRIPT ERROR: Compile Error:
    SCRIPT ERROR: Compile Error:
    SCRIPT ERROR: Compile Error:
    SCRIPT ERROR: Compile Error:

Spec text:
13. **The Shop's Tree B rows split over three tabs** (designer 12/12, AskUserQuestion during the 0.4 run: "split the tab", then "3 tabs, 5/3/3"; the 0.4 rows no longer fit one tab at 720×1280, and on 12/6 the designer moved the sheet top to 120 so a tab fits without scrolling). Today `shop_ui.gd` `TAB_IDS` (:92) is bees, hive, habitat, research, refinery, and `TAB_OF` (:93-97) puts heated_fork, gearing, spigot_flow, faster_delivery, deep_frame and auto_sell in hive. After this change the tabs are, in order, Bees, Hive, Machines, Sales, Habitat, Research, Refinery. Hive holds Heated Fork, Long Fork, Deep Frame, Overflow Storage and Centrifuge Gearing; Machines holds the motor, the auto-scraper and Spigot Flow; Sales holds Faster Delivery, Auto-Sell and Artisanal Branding. No tab holds more than 5 rows, so every row of every tab is whole on screen at 720×1280 without scrolling. The tab row keeps its ScrollContainer (12/6), so seven tab names may scroll sideways; the tab names (EN and FR) are placeholders the designer confirms at play-test. The Tools rows in the zooms are unchanged by this item.

Reply in at most 150 words.