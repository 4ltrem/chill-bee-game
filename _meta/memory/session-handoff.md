---
name: session-handoff
description: "Where work stands (2026-11-29 ~17:15): 0.3.2 closed by hand (designer) after full suite green; set-asides in 0.3.3 items 13, 20, 21, 22; next = 0.3.2 play-test / itch decision, then 0.3.3; read first"
metadata:
  node_type: memory
  type: project
  originSessionId: 07a94b6d-d289-4a7b-88b4-6d60465cfa56
  modified: 2026-11-29T22:10:05.794Z
---

Current state only; history lives in `_meta/sessions/*/decisions.md` and git. Replace, don't append.

**Newest (2026-11-29 ~17:15): 0.3.2 CLOSED BY HAND (designer).** Every goal is built or accepted. Full suite `all --time-scale 6 --shards 4` (`_runs/20261129-163839`): unit 312/312, measure, snapshot, ui and touch green; play had 1 fail at x6 (jar count), green at x1 246/246 (`_runs/20261129-170718`): a timing flake. The goal agent can't reach `done` (stops `waiting-tests`, 25/43): learning **L63** (built goals with no test evidence). The end-of-run mutations never ran.
- Today's run, hand fixes and accepts: L62 fix in `goal_agent.py` (`c2287d4`: bare `# goal` marks from old specs ignored); T3.6 accepted as set aside; T7.1 (quick-buy preview loop, size mutation expect trimmed, `f49d653`); T9.1 and T1.1 built by the run; T5.1 (Patricia's app-pause input gate in `honeycomb.gd`/`centrifuge.gd`; 10/10 adversarial tests at x6); T8.1 accepted as set aside.
- **Set aside as `t_probe_` (designer), with what to restore:** 0.3.3 item 13 (the Back test, portrait fork offset), item 20 (three Settings/French tests + the T5.1 locale-with-panel test; tr() and Settings-victory mutations), item 21 (two zoom-hint tests, 6 item 8 mutations from `e7a08bb`), item 22 (T10.1, T11.1, T14.1 never got a 0.3.2 test, plus the goal-scan fix).
- Unexplained, not failing anything: "lambda on a null instance" SCRIPT ERRORs in the adversarial/sharded logs (no file:line). Checkpoint labels' "N unit fails" come from a stale unit log (scan reads the newest log, which was a parse-error run).

**NEXT:**
1. Designer: play-test 0.3.2 (Windows or web export) and decide whether it goes to itch (rule: only at a milestone number or an assignment demo; the final is due 11/29).
2. 0.3.3 goal run (`game/specs/0.3.3-playtest-fixes.md`, items incl. 13, 20, 21, 22): lint + fact-check items 20-22 first (added today, not checked). Budget guard is the designer's command.
3. Planner job from L63 + L57: goal scan counts accepted goals as done, marks wherever registered, `--accept` re-queues a ledger-built test goal with no test.
4. **Milo's upgrade-preview vote** (swarm, flight, auto_sell have no PNG): 2 variants x 3 in `game/scenes/variants/preview-<id>-r1/`, `compare_page.py add` section `upgrade-previews`; STOP for the pick; Bob promotes; the tiles fill.
5. **Final leftovers:** UI pass, balance sim, polish; placeholders to confirm at the 0.3.2 play-test: quick-buy bar, Habitat bar size and colours, welcome/victory/Settings/hint bubble sizes, minutes to victory (Terry: 25), the Close X stroke, preview tile 144 px, the loading screen's look.

**Still open:** L57 (goal_agent ignores a spec item's "**Stop:**"); L63; gear flake `t_gear_hidden_under_every_sheet_and_panel_twice`; 2 hint-walk mutation MISSes; `UI_DESIGN.md` pill rule vs item 9 (no answer yet); [[pending-approvals]]; `proposals/design/roadmap.md` still `proposed`; first `/dream` pass; stale README TBD boxes (ask first). UI canvas https://claude.ai/artifact/ErtHvkxYUpDQHRM8RLRLca; Design Votes https://claude.ai/artifact/17i3YsGsf9zD7NowGxtDSa (version 29).

**Lessons from this run:** Claude Code kills background runs under low memory and leaves `_meta/usage/goal-run.lock` stale (remove it before a restart); a mutation is MISSED unless every expect test fails, so check the expect list before blaming the tests; `--accept` after a hand-fix commit prints "commit failed: no changes" (harmless); after a hand fix Rex runs only `start` + `unit --only <names> --time-scale 6` ([[test-speed-fixes]]); play at x6 can flake on jar counts, so recheck at x1.

**Rules:** all Godot scripts go to Rex ([[rex-runs-scripts]]); stage by glob; questions in AskUserQuestion ([[ask-with-quiz-tool]]); [[one-folder-rule]], [[spec-consistency]], [[fix-needs-commit]], [[look-before-done]], [[edit-lines-only]], [[french-house-style]], [[ui-vote-shots]].

**How to apply:** keep CLI replies short ([[cost-rules]]). At the end of each session, rewrite this file to the new current state.
