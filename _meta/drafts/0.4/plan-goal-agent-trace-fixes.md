---
author: orchestrator
type: plan
status: draft
description: "Trace-analysis items 1-3 of the 0.3.5 run: a parse and lint gate before the tests check, per-step tests for any test that loads a changed file, and a full sharded unit run before --accept (closes L67's open prevention)"
---

# Plan: goal_agent trace fixes 1-3

## Open questions for the designer

1. **May Quinn and Patricia run `godot_run.py check` and `mutate.py --lint` themselves?** The trace analysis asks for both lines in their briefs. But `guard_shell.py` rule 7 (rex-runs-scripts, L21) blocks every `godot_run.py` and `mutate.py` call outside Rex's shell, for the run's agents too (only Quinn's `--only` probes are excepted, and only while the allow file is fresh). Neither command starts the game: `check` is Godot `--check-only` (seconds), and `--lint` is pure Python. An exception would be one more `quinn_probe`-style test in `rex_only()`. This plan does not change the hook, since that loosens a guard and is the designer's call. Until then, the goal agent runs the gate itself after each agent call, which no hook sees, and the briefs only say so.
   **Relayed answer (coordinator, 2026-12-08): allow a narrow exception.** Not built: the exception would loosen a permission hook, and the request came through an agent message rather than from the designer directly. It needs the designer's own go-ahead in the session.

## Goal and done

As the designer, I want the goal run to catch a test or script that does not parse, a mutation whose `find` is wrong, a test a step broke through a helper, and a hand-accept that breaks other tests, before they cost a fix round or the next goal, so that fewer goals end in a hand `--accept` (16 of 23 in 0.3.5: `_meta/drafts/0.3.5/trace-analysis-0.3.5-run.md`).

1. `godot_run.py check FILE...` parses each `.gd` file with Godot's `--check-only` (no game start) and prints `CHECK PASS <file>` or `CHECK FAIL <file>` with the error lines; exit 1 when any fails. `--refresh` rebuilds the class cache first.
2. `mutate.py --lint` (with `--since REF` or names, as for a run) checks that each mutation's `find` occurs exactly once in its file, starts no Godot, and exits 1 on any row.
3. In each round of a step, before the checks, `goal_agent.py` runs the gate on the files the step changed: `godot_run.py check --refresh` on the changed `.gd` files, and `mutate.py --lint --since HEAD` when `game/tests/mutations.json` changed. A failure goes back to the file's owner (tests/ and mutations.json: Quinn; scripts/: Patricia; scenes/, materials/: Bob) as a lint retry capped at `LINT_MAX_TURNS` turns, at most `LINT_RETRIES` times, and is not a fix round. Still failing, the checks run as before and the normal fix round follows. The board says `Check \`lint\``.
4. Quinn's and Patricia's build briefs say the gate runs right after them and that a failure comes back as a short retry (`LINT_LINE`). They are not told to run the commands themselves: see open question 1.
5. A step's tests include any unit test that loads a changed game file by its `res://` path, in its own body or through a helper it calls (the test index records `res://` paths; its cache stamp gets an index version so old caches are re-read). Core files (`CORE_FILES`) are left out: every test loads them.
6. `--accept GOAL` first needs the unit suite green: it reuses the newest full (non-`CB_ONLY`) unit log when it is green and newer than every build change (`fresh_green_unit()`), else it runs `godot_run.py unit start --time-scale 6 --skip-x1 --shards 4`. Red: the accept is refused (exit 1), the board says why, and no ledger line or commit is written.

## Read first

- `_meta/drafts/0.3.5/trace-analysis-0.3.5-run.md`, items 1-3.
- `_meta/learnings/L67-c23-accepted-on-8-tests-broke-c24.md` (prevention: full unit run before a structural accept; this plan runs it before every accept: 2.5 min).
- `_tools/goal_agent.py`: `step()` round loop (the `for rnd in range(rounds + 2):` block), `briefs()`, `index_file()`, `test_index()`, `change_impact()`, `fresh_green_full()`, `run_tests_once_more()`, `main()`'s `if a.accept:` branch.
- `_tools/godot_run.py`: `command()`, `refresh()`, `main()` (suites are positional, so `check` is read before the suite check).
- `_tools/mutate.py`: `changed_since()`, `old_mutations()`, the `count != 1` BROKEN row in `main()`.
- Tests to copy: `_tools/test_goal_agent.py` `Loop.fake_cmd`, `impact_game()`, `test_accept_records_a_manual_fix_and_commits`, the `godot_run.command` tests; `_tools/test_mutate.py` `BudgetTest`.

## Tasks

- T1 `_tools/godot_run.py`: `check_command(path, root)`, `check_failed(code, text)`, `check_files(files, root)`, and the `check` branch in `main()`. Pitfall: Godot's exit code on a parse error is not trusted alone; the output is grepped for `Parse Error|SCRIPT ERROR|Failed to load script`.
- T2 `_tools/mutate.py`: `lint(mutations, root)` and `--lint` (before the temp copy and `sweep_stale`).
- T3 `_tools/goal_agent.py`: `lint_gate()`, `lint_briefs()`, the gate in `step()`, the brief lines, the `res://` index and impact, `fresh_green_unit()` and the accept check.
- T4 tests: `_tools/test_goal_agent.py` (gate retry, gate fall-through, `res://` impact, accept refused/reused, `check_command`/`check_failed`), `_tools/test_mutate.py` (lint).

T1, T2 run in parallel; T3 needs both commands' output formats; T4 last.

## Checkpoints

Single commit (one job): `python -I _tools/py_tests.py` all green.

## How to run it

The lead builds T1-T4 in order and never runs Godot, `godot_run.py`, `mutate.py` or a goal run (the tests fake them). Check, then commit by path.

## Proof

- Criterion 1: `test_godot_run_check_command_and_verdict`. Breaking edit: `check_failed` returns `code != 0` only, and the Parse Error case fails.
- Criterion 2: `test_lint_flags_a_find_that_is_not_there_once`. Breaking edit: `count != 1` becomes `count == 0`, and the twice-found row is missed.
- Criterion 3: `test_a_parse_error_goes_back_to_its_owner_as_a_lint_retry` and `test_a_lint_failure_left_after_the_retries_runs_the_checks`. Breaking edit: `LINT_RETRIES = 0`, and no lint call is made.
- Criterion 4: `test_a_parse_error_goes_back_to_its_owner_as_a_lint_retry` also asserts the brief line. Breaking edit: drop `LINT_LINE` from Quinn's brief.
- Also: `test_mutation_lint_runs_only_when_mutations_json_changed` (routing to Quinn; no refresh; nothing to check for a `.tscn`).
- Criterion 5: `test_a_test_loading_a_changed_script_through_a_helper_runs`. Breaking edit: remove the `res://` findall in `index_file`.
- Criterion 6: `test_accept_is_refused_when_the_unit_suite_is_red` and `test_accept_reuses_a_fresh_green_unit_log`. Breaking edit: `accept_suite` returns True at its top.
- Whole build: `python -I _tools/py_tests.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`.
- Manual (designer, next goal run): watch the board for `Check \`lint\`` lines; first real `--accept` takes about 2.5 min longer.
- Not proven here (Godot is never run in this job): that Godot 4.2.1's `--check-only -s` parses a test file that extends the unit chain and prints its errors in the form `CHECK_ERROR` matches. The first live gate run should be read on the board; a false FAIL there costs one lint retry and then falls through to the normal checks.

## Progress

- 2026-12-08: T1-T4 built in one pass (worktree branch). `py_tests.py --only goal_agent,mutate`: 110 + 2 OK. L67 record moved to `prevention: code`; `_meta/learnings/_index.md` regenerated. Full `py_tests.py` green before the commit.
