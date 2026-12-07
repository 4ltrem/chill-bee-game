---
name: future-tbd
description: "Designer's backlog for the workspace's own tooling - episodic memory upgrade, a dream skill, syncing transcripts between machines"
metadata:
  node_type: memory
  type: project
  originSessionId: 472d224a-a84f-4a66-bfff-00b669226a91
  modified: 2026-12-07T01:30:49.798Z
---

Tooling backlog the designer named (from 2026-11-01); status per item. Open: 1, 3, 6, 8, 9b, 10, 11, 12 (left part).

1. **Episodic memory upgrade.** Use the session records (`_meta/sessions/*/decisions.md` in git; transcripts,
   subagent and `runs/` transcripts kept locally) so a future session can recall what happened in past ones,
   not only the short facts in `_meta/memory/`.
2. **Dream skill.** BUILT as `.claude/skills/dream/` (221e34c); first pass 2026-12-03 (`_meta/drafts/dream/2026-12-03.md`).
3. **Sync transcripts between machines** (desktop PC and laptop). Transcripts stay out of git (designer's
   decision, 2026-11-01: they hold the account email, my reasoning and everything read, and add 2-4 MB per
   session), so they need another route.
4. **Learnings file** (D92). BUILT: one record per break in `_meta/learnings/` (index `_index.md`), kept by end-of-day.
5. **See the headless agents again.** BUILT 2026-11-21 and committed (adc0cc0): `_tools/live.py`, `watch.py`, side pane `_tools/live-pane/` (`claude --plugin-dir _tools/live-pane`, `/live`).

6. **Onboarding guide** (deferred 2026-11-07, "not a priority rn"). `ONBOARDING.md` draft at the repo root, share
   link https://claude.ai/claude-code/onboard/34Mn5DdRy4BS (short_code 34Mn5DdRy4BS). Still to do: confirm the team
   name, fill Team Tips and Get Started, then refresh the link with ShareOnboardingGuide mode=update.

7. **Assignment 3 grader's next steps.** BUILT: (a) Bee Journal entry in `game/translations/journal.csv` (TranslationServer); (b) cap-stop summary in `generate.py` (a468036).

8. **`/goal` + `goal_agent.py` together** (designer, 2026-11-08, after running `/goal finish 0.1.4` in a parallel
   session and finding it more intuitive). Use native `/goal` as the outer loop with a checkable condition, e.g.
   "`python -I _tools/goal_agent.py SPEC --plan` reports nothing left to build and the latest unit run is green", so the
   script's gaps decide when the work is done. Pitfalls seen in that run: the judge reads only the transcript (it trusted an
   old unit.log), and it repeated "stuck at the same step" when budget_guard blocked it, so the condition should allow
   "paused by budget_guard" as a stop. Final run: "finish 0.1.4" was judged unmet 16× (it needed the designer's play-test
   and the itch upload), while "feedback for 0.1.4 implemented and bugs fixed" was met on its first check, so never put a
   human step in the condition. Comparison written up in GOAL_AGENT.md "Compared with Claude Code's `/goal`".

9. **Assignment 4 grader's next steps.** BUILT: `_tools/voice_check.py` (11/17) and `_tools/source_cache.py` (11/20; no Haiku pass, see MILESTONES.md Open). The content-run gate is lifted.

9a. **Assignment 5 and 7 grader feedback** (logged 2026-12-06, MILESTONES.md Open). A5's next step, "cap the visual
   fix-its so they escalate instead of grinding", is covered by goal_agent.py's visual-number stop (since 11/22). A7: no
   next step. A3 to A7 now all have their feedback on file.

9b. **Assignment 6 grader's next steps** (feedback received 2026-11-30). SCHEDULED by the designer 2026-11-30:
   both built BEFORE the next `style_loop.py` run (MILESTONES.md Open). If asked to start a style run first, build
   these first or say so. (a) The test gate re-runs a new failure once before undoing a turn. (b) style_check.py's
   blocking rows go to Bob/Patricia and are re-measured before Vera is called.

10. **Godot 4.2.1 -> 4.7.2 upgrade** (designer, 2026-11-17: assessed by a subagent, "add it to future-tbd").
    NOT before the final turn-in (12/6); after it, on a branch. Assessment (subagent, not yet
    re-checked): 4.7.2-stable is real (18 Aug 2026; 4.8 in beta); no GDScript API break found in the 4.3-4.7 guides;
    watch `scripts/ui_bounds_overlay.gd` lines in shots. One-way: the newer editor rewrites project.godot/.tscn/.tres,
    adds `.uid` sidecars, and 4.2.1 can't reopen it. To change: the hard-coded 4.2.1 exe path (`_tools/godot_run.py`,
    `build.py`, `model_shots.py`, `pick_match.py`, `style_loop.py`, `.claude/settings.json`, `builder.md`, `render.gd`,
    `game/CONTEXT.md`); 4.7.2 export templates; the Web preset turns single-threaded (fine for itch). Unverified until a
    real run: `godot_run.py` noise filter, the "exits 1 on empty project" workaround, `build.py`'s exit-139 retry, Android
    SDK/JDK needs. Procedure: (1) 4.7.2 alongside 4.2.1, `GODOT` env to the new exe, branch; (2) open/refresh once and
    commit the format-only rewrite alone; (3) Rex: unit then `all` vs 178/178; (4) `ui_shots.py` + style shots old vs
    new by eye; (5) `build.py --smoke` + a real browser check; (6) only then update paths and the workarounds.

11. **A UI agent** (designer, 2026-11-20: "Patricia for now, add the UI agent to backlog"). The visual style loop
    sends UI rows (Vera's `(UI)` rows, V10-V12, rows on the FarmUIRoot tree or UI scripts) to a UI refiner, not
    Bob; Patricia does it for now (`style_loop.py` `ui_prompt`, guard: no screen_offset/anchor/position/layout edits).
    A dedicated agent hired through Martin would read `UI_DESIGN.md` first, own the UI scenes and UI scripts, and
    later the 0.3.0 UI pass. Swap `UI_FIXER` in `style_loop.py` to it once hired.

12. **Tests that survive feature changes** (added 2026-11-21; learnings L39). Items 9 and 14 of 0.2.1 turned
    6-11 stale tests red each, and the play suite sat red from 0.1.4 unseen because `goal_agent.py` checks unit only.
    BUILT 2026-11-21 (Opus session): (b) `goal_agent.py` test-impact list briefs Quinn beside each change
    (`--impact GOAL`); (c) the windowed suites it reaches run in the step, and the full suite at the end of a run;
    (a)/(d) as rules in Quinn's briefs and agent file. Left: a one-off Quinn pass moving the existing copied flows
    (second stop, shop open, CRANKING waits, the 720x1280 literals in about 20 lines) onto shared helpers and
    `tests/flow.gd`, after the 0.3.3 run; optionally a lint for literal sizes and indexes in `game/tests/`.

**Why:** the designer keeps every session for analysis and wants memory to work across machines.

**How to apply:** when the designer asks what's next for the workspace tooling, or touches memory, sessions or
exports, raise these. Don't start them unasked. Related: [[end-of-day-routine]].
