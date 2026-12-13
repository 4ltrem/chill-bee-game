---
author: orchestrator
type: plan
status: draft
description: "style_loop.py's two Assignment 6 grader steps: the test gate re-runs a new failure once before undoing a turn, and blocking script rows go through Bob or Patricia and are re-measured before Vera is called"
---

# Plan: the style loop's two A6 steps (gate re-run, script rows first)

Source: `MILESTONES.md:57-59` (designer, 2026-11-30: both built before the next `style_loop.py` run) and `_meta/memory/future-tbd.md` item 9b. Tooling only, so this is a plan, not a spec. If the designer asks for a style run before this is built, build it first.

## Goal and done

As the designer, I want the style loop's test gate to stop undoing good fixes for a flaky check, and Vera (the costliest call, about 53k tokens a round) to be called only on shots whose script rows are already clear, so that a run spends its tokens on judgement, not on measurements a script can make, and the A6 grader's two next steps are closed.

Already partly built? Neither step. Checked in `_tools/style_loop.py`:
- (a) Not built. `refine()` undoes the turn on the first new failure (`style_loop.py:306-308`: `new = sorted(failing - test_gate)`, `if new: restore(...)`), with no re-run. The only re-run in the file is the render retry (`style_loop.py:523-528`), which is a different thing. The model exists in `goal_agent.py:1756-1769` (`rerun_flaky`: re-run by name with `--only`, those that pass are flaky, logged with a "Flaky:" board line) and `goal_agent.py:1639-1650` (L41, retry once). `gate()` (`style_loop.py:244-264`) has no way to run a named subset.
- (b) Not built. Vera is called every round straight after `style_check.run` (`style_loop.py:529-538`); the blocking script rows only reach Bob in the next round (`open_rows`, `style_loop.py:555`, script rows first). The loop's own docstring says the round passes "only when Vera says PASS and style_check.py has no blocking row" (`style_loop.py:14`), so the verdict logic already combines them (`style_loop.py:550`); only the ordering is missing. `STYLE_LOOP.md:190` already argues for sending Bob script-only rows less often.

Acceptance criteria:
1. **AC1** `gate(game, only=None)` runs the unit suite on the named tests only (`--only t_a,t_b`) when `only` is given, otherwise as today; its return value `(passed, summary, failing)` is unchanged.
2. **AC2** When a refiner's turn shows a new failing test, `refine()` re-runs just those tests once, alone, before any undo. A test that passes the re-run is flaky: the turn is kept and the board says `Flaky: <names> failed, then passed alone on one re-run; the turn stays`.
3. **AC3** A test that fails the re-run too undoes the turn as today; the board line names the re-run (`they broke X, and failed again on a re-run`).
4. **AC4** A baseline failure is never re-run or blamed, and a gate that did not run (the placeholder names `(gate did not run)` / `(unit FAIL)`, which cannot be run by name) is re-run whole, once, not by name.
5. **AC5** When `style_check.py` has blocking rows in a round, Vera is not called that round: the board says `Vera not called: N blocking script row(s)`, the rows go to Bob or Patricia (and `choose()`/designer stops work as before), and the next round re-renders and re-measures.
6. **AC6** Vera is called only on a round with no blocking script row; her prompt, verdict and the PASS rule are unchanged, and her `previous_block`, the loop's `choices` and the resume `--note` are kept for her first call, not lost on a skipped round.
7. **AC7** Script passes count toward `--max-rounds` and `--max-tokens` like any round; a run that ends with script rows still blocking ends `needs-review` with those rows listed, and Vera was never called (cost saved).
8. **AC8** `--resume` still works when the stop came before Vera's first call (no `### Critic` block on the board).
9. **AC9** Docs match: the `style_loop.py` docstring, `STYLE_LOOP.md` (flow, limits, run-5 limit marked closed), `_tools/CONTEXT.md` row, `MILESTONES.md:57-59` and `_meta/memory/future-tbd.md` item 9b say what is built; a learnings record exists for the run-5 gate break.

## Read first

- `.claude/skills/planner/SKILL.md` sections 4-6 (this plan's last three sections follow them) and `AGENTS.md` (the one rule; edits by line, [[edit-lines-only]]).
- `_tools/style_loop.py`: `gate` 244-264 (what to extend; note it returns failing test names by regex `t_\w+`, or placeholder names in parentheses), `restore` 267-274, `refine` 293-313 (task a edits here), `open_rows` 351-357 (`block or ""` already tolerates no Vera block), `choose` 387-432 (the `--taste` addition, commit 43cec2e; unchanged by this plan but it runs on `held` rows, which can now be script rows with no Vera block), `main` 445-607 (task b edits the round loop 515-591; summary at 592-596 calls `open_rows(rows, block)`), `critic_prompt` 327-348.
- `_tools/goal_agent.py:1612-1630` (`failing_tests`), `1756-1769` (`rerun_flaky`, the wording of the "Flaky:" board line to copy), `146` (`ONLY_FLAGS`), `1639-1650` (L41 retry once).
- `_tools/style_check.py:154-157` (row dict: `rule, where, finding, fix, minor, designer`), `401-440` (`run`, `table`, blocking = `not minor`). Script rows can end `(designer)` (`style_check.py:214, 252, 398`), so a script-only round can produce a designer stop.
- `_tools/test_generate.py:1308-1640`, the `StyleLoop` class: fakes `sl.gate` as `lambda game:` (l.1325, l.1432), `fake()` Vera/Bob agents (1341-1364), and the cases a change here touches: `test_script_fail_then_bob_fixes_then_pass` (1379-1389, asserts calls `[CRITIC, BUILDER, CRITIC]`), `test_max_rounds` (1391), `test_sandbox_leaves_the_game_alone...` (1402, expects 2 gate runs), `test_a_round_that_fails_the_gate_is_undone` (1415-1428), `test_a_baseline_failure_does_not_undo_a_turn` (1430), `test_designer_stop_then_resume` (1621+). Also `_tools/test_shot_tools.py:105-117` (calls `style_loop.main`/`render`) and `_tools/test_goal_agent.py:422` (goal_agent shells out to style_loop; the builder greps `goal_agent.py` for anything that reads the style board, such as its `result:` or Critic blocks, and reports it).
- `STYLE_LOOP.md`: 24 (diagram), 67-90 (run 5; the limit sentence at 78 and 88), 180-190 (cost; Vera 53k, Bob), 200 (script table).
- `MILESTONES.md:57-59`; `_meta/memory/future-tbd.md` item 9b (find with Grep `9b`); `_tools/CONTEXT.md:17` (the style loop row).
- `_meta/learnings/_index.md` and L43 (`L43-the-style-loops-refiner-broke-more-than.md`, its "Still open" line is this gap); L38 is about the render cache, not this. Next free id is L76 (L75 is the newest). Format: `_meta/learnings/CONTEXT.md` and `_templates/learning.md`.
- `_templates/blackboard.md`: no new section type is needed; the new board lines are inline text under `## Round N` / `### Test gate (...)`, written with `g.append`. Check at the end that `generate.py`'s board helpers (`finish_board`, `waiting`) still produce a board of this format.
- `.githooks/pre-commit`: compiles `_tools/*.py`, then `consistency.py`, `links.py`, etc. Neither change touches a hook; the commit runs all of them.

## Tasks

Pitfalls from the code, for the builders:
- `refine()` is called from `refine_all()` for both Bob and Patricia and both at the main loop and the "meanwhile" call (`style_loop.py:519, 579`); the re-run lives in `refine()` so all four sites get it.
- The tests replace `sl.gate` with `lambda game: ...`; once `refine()` calls `gate(game, only=...)` those fakes raise `TypeError`. Update the fakes (task T2), do not make `refine()` avoid the keyword.
- Placeholder names such as `(gate did not run)` are never test names: re-run the whole gate for them (AC4), never `--only "(gate did not run)"`.
- In `main`, `choices = None` (line 537) and `a.note if a.resume and n == start` (line 536) are consumed by Vera's prompt. If a round skips Vera, neither may be cleared or lost (AC6). Same for `previous_block = block` (568): a skipped round has `block = None` and must not overwrite Vera's last verdict. `changes` (the diffs since Vera's last look) should accumulate across skipped rounds, not be replaced.
- `v = "PASS" if verdict == PASS and not blocking` (550): a skipped round is FAIL with no verdict; do not call `g.verdict_of(None)`.
- The L43 guard (`guard_motion`) and the sandbox are untouched.

**Checkpoint 1: the gate re-run (a)**

| Task | Files | Change | Runs |
|---|---|---|---|
| T1 | `_tools/style_loop.py` (`gate`, `refine`, module docstring l.20-21) | `gate(game, only=None)`: when `only`, add `--only`, `",".join(only)` to `cmd`. In `refine()`, after computing `new`: if `new`, `names = [t for t in new if t.startswith("t_")]`; re-run `gate(game, only=names)` if every new name is a real test name, else `gate(game)` whole; `still = new ∩ failing2`, and if the re-run did not pass and `failing2` is empty then `still = new` (copy the logic at `goal_agent.py:1764`). `flaky = new - still`. Undo (`restore`) only if `still`. Board: keep the existing PASS/FAIL line shapes, add `Flaky: ...` per AC2 and the `and failed again on a re-run` wording per AC3. Edit lines only. | parallel with T2 |
| T2 | `_tools/test_generate.py` (`StyleLoop`) | Change the two `sl.gate` fakes to accept `only=None`. In `test_a_round_that_fails_the_gate_is_undone` assert the re-run happened (3 gate calls; the third was asked for exactly `["t_layout_objects_on_cells"]`) and the new board wording. Add `test_a_flaky_gate_failure_does_not_undo_a_turn` (fake gate fails `t_x` on call 2, passes call 3: the turn stays, the board has `Flaky:`), `test_a_gate_that_did_not_run_is_rerun_whole` (placeholder name: third call has `only=None`), and assert a baseline-only failure triggers no re-run (gate call count 2). | parallel with T1 |

Check CP1: `python -I _tools/test_generate.py StyleLoop` all pass; the whole file passes.

**Checkpoint 2: script rows first (b)** (after CP1: same two files)

| Task | Files | Change | Runs |
|---|---|---|---|
| T3 | `_tools/style_loop.py` (`main` round loop 515-591, docstring l.8-14 and l.1-6 usage unchanged) | After `style_check.run`: if `blocking`, write `Vera not called: N blocking script row(s); they go to Bob or Patricia first` under the round, set `block = None`, `v = "FAIL"`, skip the Vera call (lines 535-549) and fall through to the existing `open_rows`/`choose`/designer-stop/token-cap code (555-586), which already handles a `None` block. Keep `previous_block` unless `block`; do not reset `choices` or the note when Vera was skipped; accumulate `changes`. Else (no blocking rows) Vera runs exactly as today. Docstring: the round order becomes render, style_check, then Vera only if the script rows are clear. | parallel with T4 |
| T4 | `_tools/test_generate.py` (`StyleLoop`) | Rewrite `test_script_fail_then_bob_fixes_then_pass`: calls `[BUILDER, CRITIC]`, Bob's prompt is `prompts[0]`, the board has `Vera not called`, Vera's prompt is the first and has no "Your round" verdict. Add: `test_script_rows_stop_before_vera_at_max_rounds` (`--max-rounds 2`, `fixes=False`: calls `[BUILDER]`, `needs-review`, rows listed, zero Vera calls); `test_loop_choice_survives_a_skipped_vera_round` (a script `(designer)` row with option A in round 1 reaches Bob, and Vera's later prompt contains `chose A`); `test_resume_before_the_first_vera_call` (script-only designer stop, then `--resume` works with no Critic block on the board; Vera first called after). Fix `test_max_rounds`, `test_sandbox...`, `test_a_round_that_fails_the_gate_is_undone`, `test_designer_stop_then_resume` expectations only where their call lists change (`verdicts` queues shrink by the skipped Vera calls). | parallel with T3 |

Check CP2: `python -I _tools/test_generate.py StyleLoop` and the whole file; `python -I _tools/test_shot_tools.py`; `python -I _tools/test_goal_agent.py`.

**Checkpoint 3: docs and record** (after CP2; all different files, all parallel; general-purpose cheap-model subagents)

| Task | File | Change |
|---|---|---|
| T5 | `STYLE_LOOP.md` | Diagram/flow (l.24 and the round description) and the cost paragraph (l.190): script rows first, Vera on clear shots. Run 5's limit (l.78, 88): add "closed 0.4: the gate re-runs a new failure once (L76)". Do not rewrite the run's history. |
| T6 | `_tools/CONTEXT.md` (l.17 row) | One clause: script rows go to Bob/Patricia and are re-measured before Vera; the gate re-runs a new failure once. |
| T7 | `MILESTONES.md:57-59`, `_meta/memory/future-tbd.md` item 9b | Mark both steps built (with the commit ids), not the grader's feedback line itself. |
| T8 | `_meta/learnings/L76-style-gate-undid-a-good-fix-on-a-flaky-check.md`, `_meta/learnings/_index.md`, `_meta/learnings/L43-...md` | New L76 (what broke: run 5 undid Patricia's colours for `t_camera_pan_seconds`; noticed by the grader; cause: the gate does not judge cause; fix: re-run once; prevention: the StyleLoop tests above). In L43 replace its "Still open" sentence with a pointer to L76. Add the index row in the index's format. |

Check CP3: `python -I _tools/links.py` and `python -I _tools/consistency.py` pass.

## Checkpoints

1. **CP1 (T1, T2)**: `python -I _tools/test_generate.py` passes and `python -I _tools/consistency.py` passes. Commit "style_loop: the gate re-runs a new failure once before undoing a turn".
2. **CP2 (T3, T4)**: `python -I _tools/test_generate.py`, `test_shot_tools.py`, `test_goal_agent.py` pass. Commit "style_loop: blocking script rows go to Bob/Patricia and are re-measured before Vera".
3. **CP3 (T5-T8)**: `links.py` and `consistency.py` pass; the pre-commit gate passes. Commit "style_loop A6 steps: docs, L76".

Each: run the check, commit, write result and evidence (command, counts, commit id) into Progress, then the next.

## How to run it

- The lead (main session) reads this whole plan and writes no code.
- At each checkpoint, launch every parallel task as a subagent in one message (general-purpose, cheap model per [[model-routing]]; T1/T2 and T3/T4 are code, so a general-purpose agent with Edit, not a roster agent). Each brief names its task, its files only (the task row above, nothing else), the quality bar ([[edit-lines-only]]: change only the needed lines), a reply of at most 150 words with the files changed and the command result, and forbids git.
- Only the lead runs the check, commits and updates Progress. Commits go on `main` ([[one-folder-rule]]) through the pre-commit gate, never `--no-verify`; stage by path (the working tree already has unrelated changes, stage only this plan's files).
- No Godot run is needed: the StyleLoop tests fake the renderer and the gate. Tooling tests are run by the lead by path with `python -I` ([[no-inline-python]]). The real gate (`godot_run.py unit --only`) is proved once at the end by hand through Rex ([[rex-runs-scripts]]) with `--time-scale 6`.
- Anything unplanned is written into this plan before anyone builds it. Something that broke gets an L-number record (L76 is already planned for the run-5 break).
- If the context is half full after a checkpoint, write the next checkpoint into Progress and stop for a fresh session.
- After the last checkpoint, before the final report: the lead rewrites `_meta/memory/session-handoff.md` (NEXT and Still open) itself, commits it, and ends the report by telling the designer to `/clear`.

## Proof

| AC | Test | Breaking edit (one line; must make that test fail) |
|---|---|---|
| AC1 | `test_generate.py` StyleLoop: a case that calls the real `gate` with `subprocess.run` mocked and asserts `--only t_a,t_b` is in the command, and absent with `only=None` | in `gate`, replace `cmd += ["--only", ...]` condition with `if False` |
| AC2 | `test_a_flaky_gate_failure_does_not_undo_a_turn` | in `refine`, set `still = new` (ignore the re-run result) |
| AC3 | `test_a_round_that_fails_the_gate_is_undone` (3 gate calls, new wording) | in `refine`, skip the re-run (`still = new` before calling `gate`) so the call count is 2 |
| AC4 | `test_a_gate_that_did_not_run_is_rerun_whole` and the baseline case (2 calls) | pass `names` unfiltered to `only=` so the placeholder is sent by name |
| AC5 | rewritten `test_script_fail_then_bob_fixes_then_pass` (calls `[BUILDER, CRITIC]`, `Vera not called`) | remove the `if blocking:` skip so Vera is called every round |
| AC6 | `test_loop_choice_survives_a_skipped_vera_round` | move `choices = None` back above the skip |
| AC7 | `test_script_rows_stop_before_vera_at_max_rounds` | make the skipped round not `continue` to the round cap check (do not count the round) |
| AC8 | `test_resume_before_the_first_vera_call` | make `previous_block = block` unconditional so a `None` block breaks the resume prompt |
| AC9 | `consistency.py` and `links.py`, and Grep that `STYLE_LOOP.md` no longer says the gate undoes a turn on a flaky test as an open limit | none needed; check by reading the files |

Whole-build commands: `python -I _tools/test_generate.py`, `python -I _tools/test_shot_tools.py`, `python -I _tools/test_goal_agent.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`.

At the end: apply each breaking edit, confirm the named test fails, then revert with the exact inverse Edit (never `git checkout` or a reset). Before each commit, check the actual files, not the subagents' reports (Read the changed hunks in `style_loop.py`); send mismatches back. Commit only when every check passes ([[fix-needs-commit]]).

Finally, use it through the real entry point: `python -I _tools/style_loop.py --help` (flags unchanged, docstring first line shown), then one cheap real check by hand: `python -I _tools/style_check.py` on the current game to see whether it has blocking rows (it decides whether a real run would call Vera), and a Rex run of `godot_run.py unit --only t_camera_pan_seconds --time-scale 6 --skip-x1 --root game` to prove the `--only` path works against real Godot. Do not start a paid style run unless the designer asks.

## Open questions for the designer

1. **Do script passes count toward `--max-rounds` (default 3)?** The plan says yes (AC7): simplest, resume numbering unchanged, and the run-5 pattern (one script round, then Vera) still fits. Risk: a scene with several stubborn script rows can use all 3 rounds with Vera never called, ending `needs-review`. Alternative: a separate `--max-script-passes` that does not use up Vera's rounds. Default if no answer: count them.
2. **When a gate re-run is still failing, should the loop also say so on the Design Votes page?** The plan says no: same undo as today, only the board wording changes.
3. **(from review R1) goal_agent's one-round style step.** `goal_agent.py:1453-1457` runs `style_loop.py --max-rounds 1` ("render, style_check, Vera; no Bob"). With script rows first, a blocking script row in that round skips Vera, so the goal's FAIL carries no visual rows (board read at `goal_agent.py:2303`). Options: (A) `--max-rounds 1` keeps today's order (Vera always runs in a one-round call); (B) script-first there too and goal_agent reads a script-only FAIL. Lead's lean: A, plus a test_goal_agent case. Decide before CP2.

## Review (planner step 7, 12/13 ~04:10, Sonnet subagent; fold in before building)

- R1 **should**, T3/Read first: see open question 3; whichever is picked becomes a CP2 task with a `test_goal_agent.py` case.
- R2 **should**, T2: three `sl.gate` fakes need the new return shape, not two: `test_generate.py:1325`, `:1422` (`def gate(game)`), `:1432`.
- R3 **should**, Proof AC8: the breaking edit "`previous_block = block` unconditional" would not fail `test_resume_before_the_first_vera_call` (no Critic block, so `resumed_block` is already None, `style_loop.py:476`). Make the test resume after a Vera round plus a skipped round and assert the old verdict reaches Vera's prompt.
- R4 **should**, Proof AC7: the edit "skipped round not `continue`" names code T3 never writes (the skip falls through). Use a real edit: drop the `n` increment or the `max_rounds` break.
- R5 **should**, T3: `changes` is overwritten at `style_loop.py:519` and `choices` cleared at `:537`; "accumulate" needs the mechanism: `changes = merge(changes, new)`, and clear `choices` only in the Vera branch.
- R6 nit, CP2/CP3: docstring changes in CP2 but `STYLE_LOOP.md` in CP3; accept the drift or move T5-T6 into CP2.
- R7 nit, Read first: `test_shot_tools.py:105-117` only checks a bad slug; drop it from the risk list.
- R8 nit, T1: write `passed2, _, failing2 = gate(...)` so the "`still = new`" rule has `passed`.
- Pre-commit: unaffected; staging by path is fine; no file owned by two tasks within a checkpoint.

## Progress

(empty)
