---
author: orchestrator
type: plan
status: draft
description: "A6 grader's two style-loop steps (future-tbd 9b, MILESTONES.md Open): the test gate re-runs a new failure once before undoing a turn, and style_check's blocking rows go to Bob/Patricia and are re-measured before Vera"
---

# Plan: style loop, A6 grader's next steps

## Goal and done

As the designer, I want the style loop to stop undoing good fixes over a flaky test, and to clear the script-measured rows before it pays Vera, so that a style run spends the costly judge only on calls only judgement can make (A6 feedback 2026-11-30; `STYLE_LOOP.md` run 5: a flaky real-time check undid a good colour fix).

1. In `refine()`, a gate failure the baseline did not have is re-run once, alone by name (`gate(game, only=[...])`; the whole gate when a failure has no test name). Only a failure that repeats undoes the turn. The board's `### Test gate` line names the tests re-run and which passed (flaky) or failed again.
2. Each round, after `style_check.py` measures, its blocking rows (not held for the designer) go to Bob or Patricia (`refine_all`, the same guard and gate), then the shots are rendered and measured again, up to `SCRIPT_PASSES` (2) times. A pass stops early when no edit survives, and rows the refiners already got this round with nothing surviving are not sent again before Vera. Vera is called once, on the last table.
3. `--judge-only` turns that path off. goal_agent's one-round style check passes it, since its game is live and a sandbox fix would never reach it; that check's fix round stays Bob's.

## Read first

- `MILESTONES.md` Open, "Assignment 6 grader's next steps"; `_meta/memory/future-tbd.md` item 9b.
- `_tools/style_loop.py`: `gate()`, `refine()`, `refine_all()`, `open_rows()`, `main()`'s round loop.
- `_tools/goal_agent.py` `checks()` (the `style` command); `_tools/test_generate.py` `StyleLoop` (fakes: `fake_render`, `fake`, `sl.gate`).

## Tasks

- T1 `_tools/style_loop.py`: `gate(game, only=None)`, `recheck()`, the re-run in `refine()`, `SCRIPT_PASSES` and the cheap path in `main()`, `--judge-only`, docstring.
- T2 `_tools/goal_agent.py`: `--judge-only` on the style check command.
- T3 `_tools/test_generate.py` StyleLoop cases (updated: script-fail flow, sandbox, gate fakes take `only`; the resume test pins `SCRIPT_PASSES = 0` to keep its meanwhile path); `_tools/test_goal_agent.py` asserts the flag.
- T4 `_tools/CONTEXT.md` style_loop row.

## Checkpoints

Single commit: `python -I _tools/py_tests.py` all green.

## How to run it

The lead builds T1-T4; the tests fake the renderer, the gate and the agents. No style run and no Godot.

## Proof

- Criterion 1: `test_a_new_gate_failure_that_passes_on_its_rerun_keeps_the_turn` and the re-run asserts in `test_a_round_that_fails_the_gate_is_undone`. Breaking edit: `recheck` returns `(list(new), "")` at its top, and the flaky test's fix is undone.
- Criterion 2: `test_script_rows_go_to_bob_and_are_measured_again_before_vera`, `test_script_rows_reach_vera_when_no_edit_survives`. Breaking edit: `SCRIPT_PASSES = 0`.
- Criterion 3: `test_judge_only_sends_no_row_to_the_refiners`; the goal_agent style assert. Breaking edit: drop `--judge-only` from `checks()`.
- Whole build: `python -I _tools/py_tests.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`.
- Manual: the next real `style_loop.py` run; read the board for `Script rows first` and `Re-ran` lines.

## Progress

- 2026-12-08: T1-T4 built (worktree branch); StyleLoop 21 cases OK; full `py_tests.py` green before the commit. Still to do (main session): mark future-tbd 9b and the MILESTONES.md Open line built, and add a line to `STYLE_LOOP.md`.
