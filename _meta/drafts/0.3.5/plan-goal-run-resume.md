---
author: orchestrator
type: plan
status: done
description: goal_agent.py keeps going on its own after two stops that need no designer - a mutation check cut by its time budget, and work a killed run left on disk
---

# Plan: goal run resumes by itself

## Goal and done

As the designer, I want the goal run to keep building when I'm away or asleep, so that a run doesn't sit idle on a stop that needs no decision from me.

Seen 2026-12-04 in the 0.3.5 run:
- **Mutation budget.** T1.1/T1.2 went green, but `mutate.py --budget 300` started only some mutations. The run printed `Check mutations: PENDING (3 SKIPPED (budget))` and exited `paused` (`_tools/goal_agent.py:1864-1871`). Nothing had failed, and the only fix was to rerun the same command.
- **Held after a kill.** Claude Code killed the background run under low memory three times. Each killed step's edits stayed on disk. On the rerun, the agents found the work already done and changed nothing. `tree_state() == before`, so the goal was held for the designer (`_tools/goal_agent.py:2013-2019`). This happened to C11, C6 and C10, and each needed a hand `--accept`.

- **Budget eaten by setup (12/4 16:14, Rex).** T11.1's check started 0 of 6 mutations in 300 s. Run by hand with no budget: start 16:14:44, then `mutate baseline:` at 16:17:03, so copying `game/` plus the baseline took 139 s. The 6 mutations then took about 150 s (5 CAUGHT, 1 MISSED). `run_start` is set at `_tools/mutate.py:122`, before the copy (`:135`) and the baseline (`:150-155`). On a loaded machine, setup alone used up the budget, and a retry of the same call would make no progress either.

Out of scope: test-timeout pauses. They already retry once (`run_tests_once_more`, `_tools/goal_agent.py:1542`, L41), and a second timeout is a real limit to raise.

Acceptance criteria:
1. When the mutation check leaves some mutations `SKIPPED (budget)`, the same step reruns `mutate.py` on only the skipped names, in the same process, with a fresh budget. It does not rerun the agents or the tests.
2. It keeps rerunning while each try leaves fewer skipped names than the try before, up to `MUTATE_TRIES = 3` tries in all. With none left and every row CAUGHT, the step goes on to green as today.
3. A try that leaves as many skipped names as the one before, or the third try still leaving some, pauses as today: the PENDING line, the skipped names saved, `paused`. The board says how many tries ran.
4. A MISSED or BROKEN row from any try is not lost. It leads to the same handling as today: a fix round, or the stale-`find` warning.
5. After each agent call in a step (first round and every fix round), the run saves the build files that step changed so far, with their content hashes, under the goal's id in `<run folder>/pending-work.json`. A green checkpoint, a hold and `--accept` remove that goal's entry.
6. A step that would be held only because nothing moved (`tree_state() == before and not resumed`) is committed as green instead when:
   - (a) `pending-work.json` has an entry for this goal;
   - (b) every file in it still has the saved hash;
   - (c) no other build file is uncommitted (`set(file_states())` equals the entry's paths).

   The board says `- Resumed: …`, naming the files. Otherwise it is held as today, and the hold question adds a sentence when an entry existed but (b) or (c) failed.
6d. `mutate.py --budget` counts from after the copy and the baseline. Move `run_start` to just before the mutation loop (`_tools/mutate.py:156`), and update the docstring at `:25` and the `--budget` help at `:120`. The first mutation of a call always starts, whatever the budget, so every try makes progress.
7. The bug hold (`needs_red`, `_tools/goal_agent.py:2020-2027`), the assumption stop and every other stop are unchanged.
8. `GOAL_AGENT.md` step 5 and the `goal_agent.py` row of `_tools/CONTEXT.md` describe both behaviours. Learnings record L69 says how this was noticed (12/4: three held goals, one paused run) and names the tests that now prevent it.

## Read first

- `_tools/goal_agent.py`
  - `:135`: `MUTATE_BUDGET_S = 300`. Put `MUTATE_TRIES = 3` beside it, with a comment citing L69.
  - `:1428-1442`: `mutate_skipped()` and `skipped_store()`. Copy this shape for `pending_store()`.
  - `:1459-1462`: `tree_state()`.
  - `:1720-1727`: `hold()`.
  - `:1730-1754`: `checkpoint()`. It stages all of `BUILD_PATHS`, which is why criterion 6(c) matters: a resumed commit must not sweep in another goal's files.
  - `:1783-1818`: start of `step()`. Note `start_files = file_states()`, `resumed = skipped_store(...)`, and the first `call_agents` at `:1817`.
  - `:1843-1885`: the check loop's mutation branch. The skipped-names rerun at `:1844-1849` (cmd built from `left` plus `--tests own`) is the command to reuse. The PENDING pause is at `:1864-1871`, and the stale-`find` handling follows.
  - `:1965`: the fix-round `call_agents`. The pending entry is saved after it too.
  - `:2013-2019`: the hold to change.
  - `:2480-2489`: the `--accept` path. Clear the entry here.
  - `:2322-2332`: `file_states()` (`{path: sha1}` of uncommitted `game/` files outside reports).
- `_tools/mutate.py:20-28`: the exit code is 0 only when every mutation that ran was caught. SKIPPED alone never makes it non-zero. Summary line: `mutate: C of R caught, S SKIPPED (budget)`.
- `_tools/test_goal_agent.py`
  - `:209-253`: the fixture. `fake_cmd` gives `-uall` status from `self.scope_rows`, other status and diff from `self.idle`, and mutate output from `self.mut_outs` with codes from `self.check_codes`.
  - `:500-512`: `test_green_with_no_change_is_held_not_committed`. It must still pass, since it has no pending entry.
  - `:942-956`: the mutation command shape.
  - `:958-982`: `test_skipped_mutations_leave_the_goal_pending_then_the_next_step_runs_only_them`. Its first half must change: with retries, a single SKIPPED output followed by a CAUGHT one now goes green in one invocation. Keep its intent by making the first invocation no-progress (two identical SKIPPED outputs) and keep the rerun half.
- `GOAL_AGENT.md:57-62`: "The code-writing step" bullets. Add one bullet per behaviour.
- `_tools/CONTEXT.md:41`: the goal agent row. Append one clause each.
- `_meta/learnings/CONTEXT.md` and `_templates/learning.md` for record L69. L68 is the newest, and `_index.md` gets one line. Related: L41 (timeout retry), L67 (hand-accept skipped the full suite; this plan removes hand accepts after kills).

## Tasks

| Task | File(s) | Change | Owner | Proves it |
|---|---|---|---|---|
| A1 | `_tools/goal_agent.py` | Criteria 1-4. In the mutation branch, after a run whose `mutate_skipped(out)` is not empty, loop: `tries` from 1; while `left` and `tries < MUTATE_TRIES`, write `- Check \`mutations\`: {n} SKIPPED (budget); running only those again (try {tries+1} of {MUTATE_TRIES})`, run the same command as `:1846-1849` on `left`, and add its output to `out` (`out += "\n" + out2`) and its code (`code = code or code2`). Then `new = mutate_skipped(out2)`; stop when `len(new) >= len(left)`; `left = new`. Then store `left` with `skipped_store` (empty clears it) and go on to the existing PENDING check, which then uses the final `left` and every try's rows. Add the try count to the PENDING line: `after {tries} tries of {MUTATE_BUDGET_S} s`. | general-purpose subagent | `python -I _tools/test_goal_agent.py` |
| A2 | `_tools/test_goal_agent.py` | Tests for criteria 1-4 (see Proof). Edit the existing test at `:958` as described in Read first. | general-purpose subagent | same |
| B1 | `_tools/goal_agent.py` | Criteria 5-7. Add `pending_store(folder, goal_id, states=None)`: read with `states=None`; write the dict, where `{}` removes the key. Same file handling as `skipped_store`, file `pending-work.json`. In `step()`, after the first `call_agents` and after each fix-round `call_agents`, save `{p: h for p, h in file_states().items() if start_files.get(p) != h}` merged over the existing entry. Clear the entry in `checkpoint()` callers' green path, in `hold()`, and in `--accept`. At `:2013`, before holding, run the 6(a-c) test. If it passes, write the Resumed line and fall through to the checkpoint. If an entry existed but failed, add to the question: "A stopped run left work for {ids}, but {reason}; check it, then `--accept {id}`." | general-purpose subagent | `python -I _tools/test_goal_agent.py` |
| B2 | `_tools/test_goal_agent.py` | Tests for criteria 5-7 (see Proof). | general-purpose subagent | same |
| A3 | `_tools/mutate.py` | Criterion 6d. Runs in checkpoint 1, in parallel with A1 and A2 (its own file). | general-purpose subagent | the mutate tests in `_tools/` (grep `test_mutate`; if there are none, add `test_budget_starts_after_setup_and_first_mutation_always_runs` to the file that tests `mutate.py`, stubbing `godot_run.run_suite`). Breaking edit: move `run_start` back above the copy. |
| D1 | `GOAL_AGENT.md`, `_tools/CONTEXT.md`, `_meta/learnings/L69-*.md`, `_meta/learnings/_index.md` | Criterion 8. One bullet each in GOAL_AGENT.md step 5, one clause each in the CONTEXT row, and the L69 record and index line. Edit only these lines. | general-purpose subagent (Haiku is enough) | `python -I _tools/links.py` |

**Plan review (12/4) changed A1 and B1 as follows. These points override the table above:**
- **A1:** replace `:1865`'s `left = skipped_store(folder, goal["id"], mutate_skipped(out))` with the loop's final `left`. Reading the joined `out` would re-list names a later try caught, and the goal would pause forever. Stop retrying when a try's code is non-zero (a MISSED or BROKEN row): that goes straight to today's fix-round handling.
- **B1, save points:** also save the entry before the `return "paused"` paths at `:1818` and `:1966`, where a partial edit is likely. A kill during an agent call saves nothing, so that step is held as today. That is safe.
- **B1, clearing:** clear the entry inside `checkpoint()` (`:1730`), which covers green, `--accept` (`:2483`) and the no-agent path (`:1799`). Also clear it at the two `hold()` callers (`:2017`, `:2025`), since `hold()` takes no folder. Also clear it on every `waiting-designer` and `failed` return of `step()`. Otherwise a rerun after a designer stop (vote, question, assumption, scope) would commit through 6(a-c) and skip that stop.
- **6(c) is conservative on purpose.** A build file that was already uncommitted at step start, or a `game/` file outside `BUILD_PATHS`, makes the step hold. A hold is the safe side.
- **Run folder:** a rerun reuses `game/reports/goal/<spec version>/`, since `--run` defaults to the spec's version (`:2420`). So `pending-work.json` is found, as `skipped_store` already relies on.

Interface pinned for parallel work: `MUTATE_TRIES = 3`; `pending_store(folder, goal_id, states=None)`; board strings `running only those again (try 2 of 3)`, `after N tries`, and `- Resumed:`. The test tasks assert these strings exactly.

Pitfalls:
- `fake_cmd` returns `self.mut_outs.pop(0)` for every mutate call. A retry test must give one output per try, and `check_codes` must cover each try in order: contract, tests, then one code per mutate call.
- `file_states()` reads the real file under the fixture root to hash it. B2 must write `game/scripts/x.gd` in the fixture and give the matching `-uall` row via `scope_rows`, which is popped once per `file_states()` call. Count the calls: step start, after each agent call, and the check at the hold.
- Review additions:
  - Test 4's MISSED try starts a fix round, and the next round reruns the full mutate command. Give it one more `mut_outs` entry and one more `check_codes` entry, or `fake_cmd` (`:252`) falls back to "FAIL t_x broken" with code 0.
  - `file_states()` is also called at `:1964`, `:1968` and `:1972`, plus B1's new saves and the hold check. Give test 6 enough identical `-uall` rows: at least three, and count them after B1.
  - Test 6 needs `idle=True`, because `tree_state` uses status without `-uall`.
  - Add a test for the waiting-designer clear: a step that stops `waiting-designer` leaves no entry. Breaking edit: drop that clear.
- Never compare `tree_state()` text for criterion 6. Use `file_states()` hashes, because `tree_state()` includes diff text that changes with unrelated hunks.
- [[edit-lines-only]]: no whole-file rewrites of `goal_agent.py` (2,600 lines).

## Checkpoints

1. **Mutation retry**: A1 and A2 in parallel, which works because the interface is pinned. Check: `python -I _tools/test_goal_agent.py` passes every test. Commit `goal_agent: rerun budget-skipped mutations in the same step (L69)`.
2. **Resumed work**: B1, B2 and D1 in parallel. B1 and A1 share a file, so checkpoint 2 starts only after checkpoint 1 is committed. Check: `python -I _tools/test_goal_agent.py`, `python -I _tools/links.py` and `python -I _tools/consistency.py` all pass. Commit `goal_agent: commit a killed run's unchanged work instead of holding it (L69)`.

## How to run it

- **Before anything:** make sure no goal run is live. `_meta/usage/goal-run.lock` must be absent, or its pid dead (`tasklist //FI "PID eq <pid>"`). The 0.3.5 run was started in the designer's terminal on 12/4. If it is live, stop and tell the designer.
- The lead (main session) reads the whole plan and writes no code.
- At each checkpoint, launch every task of that checkpoint as a subagent in one message. Each brief names its task, its files only, the pinned interface, the quality bar ([[edit-lines-only]]: change only the needed lines), a reply of at most 150 words with the files changed and the command result, and forbids git.
- Only the lead runs the check, commits and updates **Progress**. Commits go on `main` ([[one-folder-rule]]), through the pre-commit gate, never `--no-verify`. Stage by path.
- Tooling tests run by path with `python -I` ([[no-inline-python]]). No Godot run is needed: `test_goal_agent.py` fakes every command.
- Anything unplanned is written into this plan before anyone builds it. Something that breaks gets its own L-number record.
- If the context is half full after checkpoint 1, write checkpoint 2 into **Progress** and stop for a fresh session.
- After the last checkpoint, before the final report: the lead rewrites `_meta/memory/session-handoff.md` (NEXT and Still open) itself, commits it, and ends the report by telling the designer to `/clear` (AGENTS.md, Session flow).

## Proof

| # | Test (in `_tools/test_goal_agent.py`) | Breaking edit that must make it fail |
|---|---|---|
| 1, 2 | `test_budget_skipped_mutations_rerun_in_the_same_step_until_none_left`: mut_outs = [CAUGHT a, SKIPPED b, SKIPPED c] → [CAUGHT b, SKIPPED c] → [CAUGHT c]. Three mutate calls; the 2nd runs only `b`,`c` and the 3rd only `c`, each with `--budget 300` and `--tests`; no agent call after the first round; commit; `try 2 of 3` on the board; `skipped_store` empty. | `MUTATE_TRIES = 1` |
| 3a | `test_skipped_mutations_leave_the_goal_pending_then_the_next_step_runs_only_them` (edited): two identical SKIPPED-b outputs → paused after 2 tries (`after 2 tries`), no commit, `b` saved. Rerun half unchanged. | change `>=` to `>` in the progress stop |
| 3b | `test_budget_retries_stop_at_three_tries`: each try catches one and still skips some → 3 mutate calls, paused, PENDING line. | `MUTATE_TRIES = 4` |
| 4 | `test_a_mutation_missed_on_a_retry_gets_a_fix_round`: try 1 CAUGHT a + SKIPPED b (code 0), try 2 MISSED b (code 1) → a fix round prompt, no PENDING line. | drop `code = code or code2` |
| 5 | `test_pending_work_is_saved_after_agents_and_cleared_on_green`: after a green step, `pending-work.json` has no entry for the goal; with the checks stubbed to stop mid-step (`budget` deny before the fix round), the entry lists `game/scripts/x.gd` with its hash. | skip the save after the first `call_agents` |
| 6 | `test_unchanged_work_left_by_a_killed_run_is_committed_not_held`: pre-written entry with the hash of the fixture's `x.gd`, `idle`, matching `-uall` rows → commit, `- Resumed:` on the board, no `held` in the ledger. | make the 6(b) hash check always False |
| 6b | `test_left_work_that_changed_since_is_still_held`: the entry's hash differs from the file → held, and the question names the stopped run. | drop the 6(b) check (accept any entry) |
| 6c | `test_left_work_with_other_uncommitted_files_is_still_held`: an extra `-uall` row `game/scripts/y.gd` → held. | drop the 6(c) set-equality check |
| 7 | existing `test_green_with_no_change_is_held_not_committed` and `test_a_bug_fixed_with_only_test_changes_is_held` still pass. | (covered by 6b, 6c) |

- **Whole build:** `python -I _tools/test_goal_agent.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`.
- **At the end:** apply each breaking edit in turn, run `test_goal_agent.py`, confirm the named test fails, then revert with the exact inverse Edit (never `git checkout` or a reset).
- Before each commit, read the actual diff, not the subagents' reports. Commit only when every check passes ([[fix-needs-commit]]).
- **Real entry point:** `python -I _tools/goal_agent.py 0.3.5-juice-pass.md --plan` runs and prints the order with no build. Then `--dry-run` prints the next step's briefs and checks. The live behaviour is confirmed the next time a run hits either stop. Note it in the handoff as an open check.

## Progress

- 12/4: no lock, run not live. No test file imports `mutate.py`, so A3 creates `_tools/test_mutate.py` (stubs `godot_run.run_suite` and the copy).
- 12/4: checkpoint 1 done, `c0d95c1`. 95 goal_agent tests + test_mutate + test_generate OK; breaking edits for proofs 1, 3a, 3b, 4 each failed their test, then reverted. A3's breaking edit was checked by its subagent. Checkpoint 2 started.
- 12/4: checkpoint 2 done, `7a2a7bb`. 100 tests OK, links/consistency/pre-commit green. Breaking edits 5, 6, 6b, 6c and the designer-stop clear each failed their test, then reverted. Unplanned: test 5's budget-deny stop passed through the fix-round save, not the first-round one, so it now pauses with a twice-failed network error in the first round. `--plan` and `--dry-run` run clean. Open: live behaviour, confirmed the next time a run hits either stop.

