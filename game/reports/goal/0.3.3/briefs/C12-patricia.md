Goal agent run `0.3.3`, spec `game/specs/0.3.3-playtest-fixes.md`, goal C12. Work in the main folder on branch `main`; do not commit, switch branch or edit outside your folder. Follow `game/CONTEXT.md` (Process 2-5, 8). Read only the spec text below, not the whole spec.

Build your part (scripts/) of this change. Bob works on the scenes in parallel; the handoff is your contract. Run `python -I _tools/contract_check.py` before you finish. Where a panel sits, how it opens and what fits on screen come from the designer's Claude Design canvas: read `UI_DESIGN.md` and the matching board in `proposals/design/ui-screens-mockup/project/` for the look and placement of what the spec item asks for. Build only what the spec asks (a board part it does not name, like tabs, waits for a later revision); where the spec text differs, the spec wins. Before writing any `(designer)` row, look for the answer in `UI_DESIGN.md`, the canvas boards, `README.md` (Outstanding TBDs), `proposals/design/ui-screens.md` and `_meta/sessions/*/decisions.md`: if one answers it, apply that answer and cite the file. If the topic is already a listed TBD, build the placeholder, name the TBD and go on; it is not a question. Ask only when none of them covers it. STYLE_GUIDE minimums are approved values, not votes: raise a touch target below 120 px to 120 and a font below 28 px to 28 without asking, and say so in your reply. 

Your contract lines:
- Item 12: `shop_ui.gd` fills each row's `RowDesc` and `RowNote` through `tr()`, the note's number from config, hidden at max; the 16 placeholder rows (`shop_desc_<id>`, `shop_note_<id>`, EN/FR) in `translations/`.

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

Recipes: `game/RECIPES.md` says how to add what the game already has (a panel, a corner icon, a translated label, a config value, a Dev button, a toast, their tests). Follow the one that fits instead of working it out again.

Code map: run `python -I _tools/code_map.py --for LevelLabel,RowDesc,RowNote,faster_delivery_trip_cut_per_level,flight_speed_bonus_per_level,gearing_cut_per_level,habitat_health_per_patch,heated_fork_radius_bonus_per_level,shop_ui,spigot_flow_cut_per_level,swarm_fill_bonus_per_level` (too long to inline) and read it before opening any script.

Reply in at most 150 words: files changed, node names used, open questions.