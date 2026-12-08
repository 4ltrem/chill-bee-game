---
author: orchestrator
type: plan
status: draft
description: "Scan fixes from learnings L63 (marks scoped by spec version, --accept note counts done, --requeue), L57 (a spec **Stop:** holds its change) and L66 (spec_lint flags a change item with no Patricia/Bob line); L67 was closed by the trace-fixes plan"
---

# Plan: goal-agent scan fixes (L63, L57, L66, L67)

Supersedes the unbuilt parts of `_meta/drafts/0.3.5/plan-goal-agent-learnings.md` that touch the scan (its L61 watchdog and L68 `--close` parts are not in this job).

## Open questions for the designer

1. **L66: make an ownerless change item a FAIL?** Today it is a WARN (`spec_lint.ownerless_changes()`), printed by `spec_lint.py`, `--plan` and every build run. As a FAIL it would also stop a build run and the pre-commit gate (`--staged`). But the live 0.3.6 spec (`game/specs/0.3.6-after-final-polish.md`) has four such items. C3 and C4 are test-only, and C8 and C9 were done before the run (the Contract's "Main session" line). A FAIL would refuse that run's resume until those items are marked `(test-only)` (or the rule learns to read the "done before the run" line). Older specs FAIL too (0.1.1, 0.1.2, 0.1.4, 0.3.3 C22, 0.3.4 C1, 0.3.5 C10, flower-patch-b), but only a staged spec is linted at commit. Choose: (a) keep the WARN; (b) make it a FAIL now and mark 0.3.6 items 3, 4, 8, 9 `(test-only)` in the same commit; (c) make it a FAIL from 0.4 on (specs whose version is 0.4 or later).
2. **L63: should the scan re-queue on its own?** This plan does not re-queue on its own. A ledger-built test goal with no marked test stays "built, waits on tests", and its `--plan` line says `--accept <id> --note` or `--requeue <id>`. An automatic re-queue could loop: when Quinn's step writes no marked test, the goal is built, re-queued and built again, spending tokens each time. Say if you want it automatic, with a once-only flag in the ledger.

**Answered (designer via the coordinator, 2026-12-08):** 1: WARN for specs before 0.4, FAIL for spec version 0.4 and later (`spec_lint.strict_owners()`). 2: re-queue automatically, at most once per goal per run (`requeued.json` in the run folder), then wait with the existing message; `--requeue` stays for manual use. Built in the follow-up commit; tests `test_spec_lint_warns_on_a_change_item_no_owner_line_names` (both sides), `test_a_built_goal_with_no_mark_is_requeued_once_per_run`.

Choices this plan makes without asking (overrule them here):
- **L57, how a Stop is answered:** in the spec item itself, `(answered: ...)`, `(picked: ...)`, `(decided ...)` or `(done ...)` after the `**Stop:**` text. A Stop only holds a goal the ledger does not have yet; a built one is not held again.
- **L63, `accepted`:** any accepted goal (change or test) counts as done from its ledger note, whatever its other evidence. A spec edit does not lift that.

## Goal and done

As the designer, I want the goal scan to read marks by spec version, to count my hand accepts as done, to stop before a change whose spec says **Stop:**, and to warn me about a change no one owns, so that a run neither waits forever (L63), builds past my decision (L57), nor briefs only Quinn (L66).

1. `scan()` returns bare `# goal <id>` marks in `marks` and `# goal <version> <id>` marks in `vmarks` (`{version: {id: [tests]}}`).
2. In `gaps()`, a mark for this spec's version counts wherever its test is registered. Another version's mark never counts, and bare marks keep the group-comment rule.
3. `--accept GOAL --note N` writes `accepted: N` into the ledger entry; `gaps()` counts such a goal done, with an `accepted` evidence row.
4. A ledger-built test goal with no marked test (once this spec uses marks) gets an evidence row naming `--accept` and `--requeue`, and `--plan` prints `(built, no marked test: --accept <id> --note, or --requeue <id>)`.
5. `--requeue GOAL` removes the goal's ledger entry, writes `### Re-queued` on the board, commits the run state and exits 0; it refuses (exit 2) a goal the ledger does not hold.
6. An unbuilt change goal whose item says `**Stop:** <text>` (not answered in place) is ambiguous, with the Stop as its question.
7. `spec_lint.py` prints a WARN for each `## Changes` item that no Patricia or Bob line names (and no config key gives to Patricia), unless the item says `(test-only)` or `No game change is asked.`.
8. L67 (a full unit run before `--accept`): built in `_meta/drafts/0.4/plan-goal-agent-trace-fixes.md` (criterion 6), not here.

## Read first

- `_meta/learnings/L57-*.md`, `L63-*.md`, `L66-*.md`, `L67-*.md`, `L70-*.md` (the bare-mark base rule this keeps).
- `_tools/goal_agent.py`: `scan()` (the marks loop), `gaps()` (the `by_marks` block, the status block, the report row), `parse_spec()` (the change goals), `checkpoint()`, `main()` (the `--accept` branch), `print_plan()`.
- `_tools/spec_lint.py`: `check_lines()`, `lint()`.
- Tests to copy: `_tools/test_goal_agent.py` `Gaps.test_marked_tests_are_a_lines_only_evidence`, `Loop.test_accept_records_a_manual_fix_and_commits`; `_tools/test_generate.py` `test_spec_lint_catches_the_item_13_contradiction_and_multi_item_lines`.

## Tasks

- T1 `_tools/goal_agent.py`: criteria 1-6 (`vmarks`, the `marked` merge, `accepted`, the no-mark row and plan line, `--requeue`, `spec_stop()` and the Stop question).
- T2 `_tools/spec_lint.py`: `ownerless_changes()` and its WARN (criterion 7).
- T3 tests: `_tools/test_goal_agent.py`, `_tools/test_generate.py`.
- T4 docs: `_tools/CONTEXT.md` rows for `goal_agent.py` and `spec_lint.py`; learnings L57, L63, L66 status lines; `python -I _tools/index.py _meta/learnings`.

T1 and T2 run in parallel; T3 after both; T4 last.

## Checkpoints

Single commit: `python -I _tools/py_tests.py` all green; `goal_agent.py 0.3.6-after-final-polish.md --plan` prints the same goal list as before the change (it did, 2026-12-08), and `gaps.json` is restored afterwards.

## How to run it

The lead builds and never runs a goal build run, Godot or the Godot scripts. `--plan` is safe (no agents, no game change) but rewrites the run's tracked `gaps.json`: restore that file after.

## Proof

- Criteria 1-2: `test_scan_keeps_versioned_marks_apart_from_bare_ones`, `test_marks_are_scoped_by_spec_version`. Breaking edit: drop the `vmarks` merge in `gaps()`, and T1.1 loses `t_cost`.
- Criteria 3-4: `test_an_accepted_goal_is_done_and_a_built_one_with_no_mark_says_how_to_close_it`, and the `accepted` assert in `test_accept_records_a_manual_fix_and_commits`. Breaking edit: `accepted=a.note` dropped from the accept's `checkpoint()` call.
- Criterion 5: `test_requeue_removes_a_built_goal_from_the_ledger`. Breaking edit: skip the `pop`.
- Criterion 6: `test_a_spec_stop_holds_an_unbuilt_change_until_answered`. Breaking edit: `spec_stop` returns "".
- Criterion 7: `test_spec_lint_warns_on_a_change_item_no_owner_line_names`. Breaking edit: drop the `TEST_ONLY` check, and C3/C4 appear.
- Whole build: `python -I _tools/py_tests.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`.

## Progress

- 2026-12-08: T1-T4 built (worktree branch). `py_tests.py --only goal_agent,generate`: 115 + 108 OK. The 0.3.6 `--plan` goal list was unchanged and `gaps.json` was restored. Full `py_tests.py` green before the commit. Open questions 1 and 2 are waiting on the designer.
