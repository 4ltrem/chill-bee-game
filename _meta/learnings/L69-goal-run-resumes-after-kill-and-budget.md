---
id: L69
title: "L69 · 12/4 0.3.5 run: three killed-run goals held for hand accepts, one run paused on mutation budget"
description: "Killed runs held goals and mutation budget paused clean work"
date: 2026-12-04
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: designer
prevention: code
status: "Code: goal_agent.py mutate retry and pending-work.json resume; mutate.py budget counts from after setup; tests test_budget_skipped_mutations_rerun_in_the_same_step_until_none_left, test_unchanged_work_left_by_a_killed_run_is_committed_not_held, test_budget_starts_after_setup_and_first_mutation_always_runs"
---

# L69 · 2026-12-04 · 12/4 0.3.5 run: three killed-run goals held for hand accepts, one run paused on mutation budget

- **What broke:** Two things stopped the 0.3.5 run for no decision of the designer's. First, C11, C6 and C10 were held after Claude Code killed the background run under low memory. Each killed step's edits stayed on disk. On the rerun the agents found the work done and changed nothing, so `tree_state() == before` held each goal, and each needed a hand `--accept`. Second, T1.1 and T1.2 went green, but `mutate.py --budget 300` left 3 mutations `SKIPPED (budget)`. The run paused with `PENDING`. T11.1 started 0 of 6 mutations, because setup (the game copy and the baseline) took 139 s and used up the budget first.
- **How noticed:** the designer, on the 12/4 run: three holds in one night and one paused run that only needed a rerun of the same command.
- **Cause:** `goal_agent.py` held any step that changed nothing, and it did not know the work was already on disk from a killed run. `mutate.py` set `run_start` before the game copy and the baseline, so setup counted against the budget.
- **How fixed:** The mutation check reruns only the skipped names in the same step, with a fresh budget, up to `MUTATE_TRIES = 3`, while each try skips fewer. `mutate.py --budget` counts from after the copy and the baseline, and the first mutation of a call always starts. After each agent call the run saves the changed build files with their sha1 in `<run folder>/pending-work.json`. A rerun that would hold a goal only because nothing moved commits it (`- Resumed:` on the board) when every saved file still has its hash and no other build file is uncommitted. The entry is cleared on green, hold, `--accept` and designer stops. Mutation budget fix: commit c0d95c1.
- **Prevention:** code. Tests: `test_budget_skipped_mutations_rerun_in_the_same_step_until_none_left`, `test_skipped_mutations_leave_the_goal_pending_then_the_next_step_runs_only_them`, `test_budget_retries_stop_at_three_tries`, `test_a_mutation_missed_on_a_retry_gets_a_fix_round`, `test_unchanged_work_left_by_a_killed_run_is_committed_not_held`, `test_left_work_that_changed_since_is_still_held`, `test_left_work_with_other_uncommitted_files_is_still_held`, `test_pending_work_is_saved_after_agents_and_cleared_on_green`, `test_a_designer_stop_clears_pending_work` (in `_tools/test_goal_agent.py`), and `test_budget_starts_after_setup_and_first_mutation_always_runs` (in `_tools/test_mutate.py`). Related: L41, L67.
