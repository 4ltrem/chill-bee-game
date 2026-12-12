Goal agent run `0.4`, fix round 2 for goal C7 of `game/specs/0.4-full-automation.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. You alone work this round: Patricia put the fault in tests/. Check each failing test against the spec text: if it expects what the spec does not say (a wrong expectation, or state left over from an earlier run in the same scene), fix the test and quote the spec line beside it; if the game breaks the spec, change nothing and say which file and line: the next round goes to the code owners. Where the spec does not say what the game should do, change nothing for it and write one line ending `(designer)`: the question, with options A: and B:. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    unit      31 passed, 1 failed  (godot exit 1, 851 noise lines dropped)  game/reports/_runs/20261212-114319/unit.log
    FAIL  t_journal_csv_equals_script_output  journal_csv.py output equals the committed journal.csv byte for byte (7032 vs 7264 bytes)  (66 ms)
    ERROR: Parameter "m" is nulTIME  t_rowdesc_every_shop_row_has_desc_and_note_en_fr_twice  4472 ms wall
    ERROR: Parameter "m" is nuTIME  t_shop_tabs_hold_their_rows_coming_soon_reopens_on_last_tab_twice  3041 ms wall

Patricia (last round):
Status: I read `economy.gd`, `shop_ui.gd` and `quick_buy_ui.gd` against the failing rows and made **no changes**.

- **Count failures:** `one row per upgrade`, `expected 9 got 10`, and the Sales tab `expected 2 got 3` are test-side. `Economy.UPGRADE_IDS` now has ten ids after `artisanal`, and the Sales tab has three rows under item 13. Quinn's tests still hard-code the old counts, and `test_helpers_7.gd:11` still lists only three Hive rows. `economy.gd` and `shop_ui.gd` match the spec.
- **Compact layout order:** the diag output is truncated, so I can't see which row is out of place. Its order starts like `UPGRADE_IDS`. This is probably the same stale test expectation.
- **Quick-buy failures when `plant_patch` is next** (missing "+15 Health" label, number not visible, wrong icon): `diag needed`. The code refreshes on `upgrade_changed`, so I can't see a cause. Print the bar's visible label texts, `_next`, `_qb_shown`, and `Economy.is_locked("plant_patch")` at step 30.
- **`Parameter "m" is null` errors:** these come from the test harness (`m` is the farm scene the tests load). Not a scripts/ cause.

No placeholders changed.

Spec text:
7. **Artisanal Branding: a higher jar price** (roadmap row 6; GDD §3 Tree B: "Increases base sale value per jar by +$2.50 (base cost $60, 1.25x growth, max level 10)"). Today a jar sells for `sale_value_per_jar` $3 (`game_config.gd`:23), read by `Economy.jar_value()` (`economy.gd`:171) and by `truck.gd` `load_value` (:83), which a sale pays. After this change an `artisanal` row (`artisanal_base_cost` $60, `artisanal_cost_growth` 1.25, `artisanal_max_level` 10) sits in the Sales tab (item 13) after Auto-Sell (Shop only, not a Tools row). A jar's value is `sale_value_per_jar + artisanal_value_per_level × level` (`artisanal_value_per_level` 2.5), and a load pays `floor(jars × value)`; the Sell icon's price, Auto-Sell and the summary all use that value, and the truck's coin stack follows the paid amount.

Reply in at most 150 words.