---
name: session-handoff
description: "Where work stands (2026-11-30 evening): 0.3.2 play-tested (fresh build), notes are 0.3.3 items 23-28 + item 18 level; A6 feedback scheduled; next = itch decision, then lint/fact-check and run 0.3.3; read first"
metadata:
  node_type: memory
  type: project
  originSessionId: 07a94b6d-d289-4a7b-88b4-6d60465cfa56
  modified: 2026-12-01T03:39:50.287Z
---

Current state only; history lives in `_meta/sessions/*/decisions.md` and git. Replace, don't append.

**Newest (2026-11-30 evening): 0.3.2 PLAY-TESTED.** Rex rebuilt 0.3.2 (Windows + web, smoke OK, 19:44; the 11/26 exports predated the 11/29 fixes). The designer's notes are in `game/specs/0.3.3-playtest-fixes.md`: item 23 (popups over every HUD icon), 24 (hint bubble: Next + Skip all), 25 (text behind quick-buy / cut off at the left edge), 26 (ShopButton "Boutique", `shop_ui.gd:245` tr once), 27 (quick-buy label left pad, `quick_buy_label_pad_px` 16), 28 (`camera_pan_seconds` 1.2 → 0.6, both zoom timings live in Dev), item 18 extended (quick-buy shows the level). Shot tool: `_tools/window_shot.ps1` (shot in `game/reports/playtest-0.3.2/`). The per-level previews were already item 19. **A6 grader feedback** received: two style-loop steps, built before the next `style_loop.py` run (MILESTONES.md Open, [[future-tbd]] 9b). The placeholders list (NEXT 5) got no confirmations this play-test.

**Before (2026-11-29 ~17:15): 0.3.2 CLOSED BY HAND (designer).** Every goal is built or accepted. Full suite `all --time-scale 6 --shards 4` (`_runs/20261129-163839`): unit 312/312, measure, snapshot, ui and touch green; play had 1 fail at x6 (jar count), green at x1 246/246 (`_runs/20261129-170718`): a timing flake. The goal agent can't reach `done` (stops `waiting-tests`, 25/43): learning **L63** (built goals with no test evidence). The end-of-run mutations never ran.
- Today's run, hand fixes and accepts: L62 fix in `goal_agent.py` (`c2287d4`: bare `# goal` marks from old specs ignored); T3.6 accepted as set aside; T7.1 (quick-buy preview loop, size mutation expect trimmed, `f49d653`); T9.1 and T1.1 built by the run; T5.1 (Patricia's app-pause input gate in `honeycomb.gd`/`centrifuge.gd`; 10/10 adversarial tests at x6); T8.1 accepted as set aside.
- **Set aside as `t_probe_` (designer), with what to restore:** 0.3.3 item 13 (the Back test, portrait fork offset), item 20 (three Settings/French tests + the T5.1 locale-with-panel test; tr() and Settings-victory mutations), item 21 (two zoom-hint tests, 6 item 8 mutations from `e7a08bb`), item 22 (T10.1, T11.1, T14.1 never got a 0.3.2 test, plus the goal-scan fix).
- Unexplained, not failing anything: "lambda on a null instance" SCRIPT ERRORs in the adversarial/sharded logs (no file:line). Checkpoint labels' "N unit fails" come from a stale unit log (scan reads the newest log, which was a parse-error run).

**NEXT:**
1. Designer: decide whether 0.3.2 goes to itch (rule: only at a milestone number or an assignment demo).
2. 0.3.3 goal run (`game/specs/0.3.3-playtest-fixes.md`, items incl. 13, 18, 20-28): items 23-28 linted 11/30 (no FAIL/WARN); fact-check (`spec_factcheck.py`) items 20-28 first. Budget guard is the designer's command.
2a. Audio: Andrew's SFX shortlist done (`audio/sfx-harvest-loop.md`, draft; 15 CC0 picks in `audio/sfx-harvest-loop/`; gaps: honey pour, truck putter, the truck start is a car); designer marked 7 approved (✓ in the file); the 9 open moments (truck start/drive-off incl. V8 D candidates, coins, buy, jar clink, hint, patch, bee hum, pour stand-in) are on Design Votes version 30, section "Sound effects, round 1" (audio files published beside the page; `compare_page.py add --audio`, notes in `game/reports/votes/sfx-r1/notes.json`); VOTES READ 11/30 → `game/reports/votes/sfx-r1/decisions.json`: picked truck-start A (diesel) and jar-clink C (impactGlass medium); maybes buy A, hint B (too digital), patch B (louder), bee hum A (distance-based volume: loud near hive, near-silent in farm view); all-no drive-off, coins, pour. Next: write the picks into the shortlist's verdict column, then Andrew round 2 for the open ones with the decisions' rules (no duplicate files across sections; no muffled lq Freesound previews; no voices); held back: 2 CC0 files over 1 MB (bee window buzz, grass rustle); the backing track is the designer's own, arriving soon. Then an audio spec (bus, Settings sound/music toggles per GDD §8, SFX on the juice beats).
2b. Planner job: the A6 grader's two style-loop steps (MILESTONES.md), before any `style_loop.py` run.
2c. Juice pass (instructor feedback): `proposals/design/juice-pass.md` APPLIED 11/30 (GDD §8 Reduce Motion + Aesthetic "Motion & Particles"). Truck bob + exhaust smoke added (designer 11/30). Write its spec (8 ranked effects, Reduce motion switch, 32 placeholder params in config/Dev) after 0.3.3 item 17's FPS report.
3. Planner job from L63 + L57: goal scan counts accepted goals as done, marks wherever registered, `--accept` re-queues a ledger-built test goal with no test.
4. **Milo's upgrade-preview vote** (swarm, flight, auto_sell have no PNG): 2 variants x 3 in `game/scenes/variants/preview-<id>-r1/`, `compare_page.py add` section `upgrade-previews`; STOP for the pick; Bob promotes; the tiles fill.
5. **Final leftovers:** UI pass, balance sim, polish; placeholders to confirm at the 0.3.2 play-test: quick-buy bar, Habitat bar size and colours, welcome/victory/Settings/hint bubble sizes, minutes to victory (Terry: 25), the Close X stroke, preview tile 144 px, the loading screen's look.

**Still open:** L57 (goal_agent ignores a spec item's "**Stop:**"); L63; gear flake `t_gear_hidden_under_every_sheet_and_panel_twice`; 2 hint-walk mutation MISSes; `UI_DESIGN.md` pill rule vs item 9 (no answer yet); [[pending-approvals]]; `proposals/design/roadmap.md` still `proposed`; first `/dream` pass; stale README TBD boxes (ask first). UI canvas https://claude.ai/artifact/ErtHvkxYUpDQHRM8RLRLca; Design Votes https://claude.ai/artifact/17i3YsGsf9zD7NowGxtDSa (version 29).

**Lessons from this run:** Claude Code kills background runs under low memory and leaves `_meta/usage/goal-run.lock` stale (remove it before a restart); a mutation is MISSED unless every expect test fails, so check the expect list before blaming the tests; `--accept` after a hand-fix commit prints "commit failed: no changes" (harmless); after a hand fix Rex runs only `start` + `unit --only <names> --time-scale 6` ([[test-speed-fixes]]); play at x6 can flake on jar counts, so recheck at x1.

**Rules:** all Godot scripts go to Rex ([[rex-runs-scripts]]); stage by glob; questions in AskUserQuestion ([[ask-with-quiz-tool]]); [[one-folder-rule]], [[spec-consistency]], [[fix-needs-commit]], [[look-before-done]], [[edit-lines-only]], [[french-house-style]], [[ui-vote-shots]].

**How to apply:** keep CLI replies short ([[cost-rules]]). At the end of each session, rewrite this file to the new current state.
