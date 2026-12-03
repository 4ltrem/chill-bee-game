Goal agent run `0.3.3`, fix round 1 for goal C12 of `game/specs/0.3.3-playtest-fixes.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. Update only a test whose expectation this change of the spec replaces, and quote the spec line in a comment beside it. Any other failure is a finding against the code: leave the test and say which. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    start     2 errors  (godot exit 1 (1 is normal here), 4 noise lines dropped)  game/reports/_runs/20261202-191409/start.log
    ERROR: not all arguments converted during string formatting
    ERROR: not all arguments converted during string formatting
    ERROR: not all arguments converted during string formatting
    ERROR: not all arguments converted during string formatting
    ERROR: not all arguments converted during string formatting
    ERROR: not all arguments converted during string formatting
    ERROR: not all arguments converted during string formatting
    ERROR: not all arguments converted during string formatting
    ERROR: not all arguments converted during string formatting
    ERROR: not all arguments converted during string formatting
    ERROR: not all arguments converted during string formatting

Spec text:
12. **What each upgrade does, on its row** (designer, 2026-11-26, play-test: "the benefits of the upgrades aren't listed anywhere on the shop screen so would need a description section and also a little note exemple +15% hive filling speed"; picked: in each row). Today a Shop or Tools row has no description or note line (its text is the name, `LevelLabel` and Buy). After this change each row also shows, under its name, a one-line description (`RowDesc`, key `shop_desc_<id>`) and a small note (`RowNote`, key `shop_note_<id>`) giving what the next level adds, with its number read from config, not written into the text:
   - Worker Swarm Count: "+%d%% hive filling speed" (`swarm_fill_bonus_per_level`);
   - Flight Endurance: "+%d%% bee speed" (`flight_speed_bonus_per_level`);
   - Heated Uncapping Fork: "+%d%% fork reach" (`heated_fork_radius_bonus_per_level`);
   - Centrifuge Gearing: "−%d%% crank turns" (`gearing_cut_per_level`);
   - Spigot Flow: "−%d%% bottling time" (`spigot_flow_cut_per_level`);
   - Faster Delivery: "−%d%% truck trip time" (`faster_delivery_trip_cut_per_level`);
   - Auto-Sell: "Sells full crates by itself" (one-time, no number);
   - Plant wildflower patch: "+%d Habitat Health" (`habitat_health_per_patch`).
   At max level the note hides. Both lines go through `tr()` (French in `translations/`, "vous", prices "%d $"), so a language switch updates them; the quick-buy bar's label shows the same note (item 18). Note text 22 px, description 24 px, both ink on the sheet. Rows still don't overlap, and every row of the selected tab, with item 7's preview tiles, stays on screen at 720 × 1280 (the Hive tab's five rows the most). **Text and sizes are placeholders** (designer, 2026-11-26: "add to play-test notes"): the description wording, the note wording and the French are written as placeholders in the build and settled by the designer at the 0.3.3 play-test. Patricia also adds each new `shop_desc_<id>` and `shop_note_<id>` row to `content/ui-labels.md` (its tables and CSV block), marked placeholder: the designer pre-approved this on 2026-12-01 (L64/L65 follow-up; C16 stopped when the approved hint file lacked a new key).

Reply in at most 150 words.