---
author: orchestrator
type: plan
status: draft
description: "Goal-run gates from the 0.3.5 trace analysis (items 1-3) and the open learnings L57, L63, L66, L67, L70: a parse gate and a mutation-find lint agents can run, an --accept that needs the whole unit suite green, and the spec and scan fixes. Item 2 and parts of L63/L70 are already built."
---

Planned 2026-12-13 (AFK queue item (d); the designer asleep, no questions asked: unresolved points are under "Open questions for the designer" at the end of **Goal and done**). Tooling only: `_tools/`, `.githooks/`. Run it in a fresh session when no goal run is live (`_meta/usage/goal-run.lock`; one long run at a time).

## Goal and done

As the designer, I want a goal run to catch a test that does not parse, a mutation whose `find` text is wrong, a hand-accept that breaks other tests, a change item nobody owns and a spec Stop that is read past, at the step where it happens, so that the 0.3.5-style stops (about 150-250k tokens per parse-error fix round, 10 of 12 stops being two failed fix rounds) and L57/L63/L66/L67/L70 do not come back.

### Already built (checked against the code 2026-12-13; plan only what is left)

| Item | Status | Evidence |
|---|---|---|
| Trace item 2: each step runs the tests that touch the files it changed | **Done** (L42 change impact; the trace was written against 0.3.5 and this is older than it) | `change_impact()` `_tools/goal_agent.py:1291-1349` maps a changed script, scene, config or test file to the unit tests that read its names (directly or through helpers) and to windowed suites; `step()` takes `step_changes(start_snap)` each round and builds `focus` from own + impacted + last failures (`goal_agent.py:2001-2003`), adds the impacted suites to the `tests` command (`:2008-2014`) and writes the "Tests this round" line (`tests_line` `:1352`). Test: `test_change_impact_maps_each_changed_file_to_the_tests_that_read_it` (`_tools/test_goal_agent.py:1368`). The C7 -> C8 shape (a scene change reaching a hint test) is the "impacted by" row. No work left here; CP2's regression check only reads it. |
| Trace item 1, lint half: a lint gate in the step | **Partly done**: `gd_lint.py` (Godot 4.2.1 crash patterns L71/L73, not a parse check) is a step check on the step's changed `.gd` files | `goal_agent.py:1461`, `changed_gd()` `:1469`, `run_check()` `:1476-1487`; pre-commit on staged scripts `.githooks/pre-commit:26-33`; tests `test_goal_agent.py:863-882`. It is the model to copy for the new checks, not a substitute: it never asks Godot to parse. |
| Trace item 1, parse half | **Not built**: no `check` mode in `godot_run.py` (`main` `:609-648` accepts only suite names), no `--lint` in `mutate.py` (`main` `:115-127`) | The only parse evidence today is the `start` suite inside the `tests` check (`godot_run.py:129 parse_broken`, `:674-677`), which runs after a `--refresh` import. Quinn's brief tells him "`--check-only` is fine" (`goal_agent.py:927`) but `godot` is not on his PATH and `guard_shell.py` rule 7 (`:25-29`) bars `godot_run.py` to every agent except Quinn's `--only` probes. |
| `mutate.py` flags a bad `find` | **Late only**: `BROKEN "find occurs N times"` is printed (`mutate.py:173-179`) after the temp copy and the sharded baseline (several minutes) | A pure pre-check does not exist. |
| Run lock, approval gate, label gate | Done (workflow-fixes 12/13, df514d1, b06c0cb) | `LOCK` `goal_agent.py:126`, lock write `:2748-2754`, `approval_gate` `:2640`, gate call `:2694-2698`, `run_lock.py` |
| L70 first half | Done: a bare mark whose commit subject names another version, and the run's first `<v> goal` commit as base | `other_version()` `:1593`, `bare_mark_is_new()` `:1572-1590`, versioned `# goal <v> <id>` marks win `:1556-1560`; test `test_other_version_subject_hides_an_old_specs_bare_mark` (`test_goal_agent.py:188`) |
| L63 first half: a built change goal with no tests of its own closes when every test goal is done | Done | `gaps()` `goal_agent.py:663-672`; test `:96` |
| End-of-run full suite, reusing a fresh green one | Done | `final_suite()` `:2254-2296`, `fresh_green_full()` `:1713-1736` (the helper CP2 reuses) |
| L67 `_tap_receivers()` test helper | Done (`test_helpers_4.gd`, per the record) | `_meta/learnings/L67-...md` line 17 |

### Left to build (user story, numbered acceptance criteria)

Parse and lint gate (trace item 1)

1. `python -I _tools/godot_run.py check <files>` runs Godot's `--check-only` once per `.gd` file (`--headless --path <root> --check-only -s res://<rel>`), prints one `PASS <file>` or `FAIL <file>: <first parse error line>` per file, exits 1 on any FAIL, 0 when all pass, and exits 2 with a message for a path that is not a `.gd` file under the game folder. It starts no suite, writes no log folder and takes seconds per file. It exits 0 for every `game/scripts/*.gd` and `game/tests/*.gd` of the current tree.
2. `python -I _tools/mutate.py --lint` reads `game/tests/mutations.json` (or `--file`) and, with no Godot and no temp copy, FAILs (exit 1) naming each mutation whose `find` does not occur exactly once in its `file` under `--root`, or whose `file` is missing, or whose `name` repeats; exit 0 on the current file. It honours `--since` and the name list like a normal run, and it runs before `run_lock.refuse_if_live` (read-only).
3. `.githooks/pre-commit` runs `mutate.py --lint` when `game/tests/mutations.json` or a `game/scripts/*.gd` file is staged (a script change can make a `find` stale), with a one-line message naming L-number of the new record.
4. `goal_agent.py` step checks run, in this order before `tests`: `contract`, `parse` (`godot_run.py check` on the `.gd` files under `game/scripts` and `game/tests` the step changed, same changed-file rule as `gd_lint`), and for a test goal `mutation lint` (`mutate.py --lint`). A FAIL in `parse` or `mutation lint` stops that round's checks (like `contract`/`tests`) and goes back, as a short fix round, to the agent that owns the file (`game/tests` and `mutations.json` -> Quinn, `game/scripts` -> Patricia, `game/scenes` -> Bob) with only the parse or lint lines in the brief. That round does not count against `MAX_FIX_ROUNDS` (the `extra` mechanism of L54, `goal_agent.py:1995`) and is capped at 2 per step; a third failure counts as a normal fix round.
5. Quinn's and Patricia's briefs name both commands (replacing the "`--check-only` is fine" sentence at `goal_agent.py:927` and the same place in Patricia's brief) and `guard_shell.py` lets any agent run exactly `godot_run.py check ...` and `mutate.py --lint ...` (no suite, no `--root` outside the repo).

`--accept` (trace item 3, L67)

6. `goal_agent.py <spec> --accept <ID> --note ...` runs the whole unit suite sharded (`godot_run.py --refresh unit start --time-scale 6 --skip-x1 --shards 4`, the `FULL_SUITE` flags minus the windowed suites) before it records the goal or commits. Green: it proceeds as today. Red or a timeout: nothing is written to `ledger.json`, nothing is committed, the board says `Accept refused: <summary>` with the failing test names, and the exit code is 1. A fresh green unit run newer than every build file (the `fresh_green_full()` rule, restricted to `unit` and `start` logs) is reused instead of rerun, and the board says so.

Scan and spec fixes (L57, L63, L66, L70)

7. (L66) `python -I _tools/spec_lint.py <spec>` prints `FAIL` and exits 1 for each `## Changes` item that no Patricia or Bob `## Contract` line names, unless the item's text carries the marker `(test-only)`. goal_agent already refuses a build on a spec_lint FAIL (`goal_agent.py:2700`) and the pre-commit gate runs it on staged specs, so one rule covers both. Every spec under `game/specs/` that fails today is listed in the report, and each is either fixed with `(test-only)` or put on a grandfather list by file name (the `approval_gate` pattern, `:2640`), never by a version compare.
8. (L57) A `## Changes` item whose text holds `**Stop:**` is not built: `gaps()` marks its change goal `ambiguous` with the Stop sentence as the question (as an open question does, `goal_agent.py:661`), `--plan` prints it, and a run with only such goals left ends `waiting-designer`. The designer answers by writing `(answered: ...)` in the item (the handoff-question convention, `:678`), which lifts it. Test on a fixture spec.
9. (L63) A test goal whose ledger entry was written by `--accept` counts as done without a marked test (the ledger entry gets `"accepted": true` and the note); a `# goal <ID>` mark counts for this spec wherever its test is registered (`gaps()` no longer limits marks to tests under a group comment naming this spec, `goal_agent.py:623-626`); `goal_agent.py <spec> --requeue <ID>` removes a ledger-built or held goal's entry so the next run builds it again, and refuses a goal that is not in the ledger.
10. (L70, scoping by version) `found["marks"]` (`goal_agent.py:561-566`, which today drops the version of `# goal 0.3 T6.1`) keeps `{goal id: tests}` only for marks whose version equals the spec's, plus bare marks that `bare_mark_is_new()` accepts; Quinn's brief asks for `# goal <version> <ID>`; a staged bare `# goal <ID>` mark is a FAIL in `test_registry.py` or `spec_lint`-style pre-commit check (one place, named in the task) unless it sits in a file already holding only bare marks. Test: two specs with the same goal id, each spec sees only its own marked tests, in a fixture with committed history.
11. The docs name the new commands and rules: `_tools/CONTEXT.md` rows (`godot_run.py check`, `mutate.py --lint`, `spec_lint.py` owner rule, `goal_agent.py` `--accept`/`--requeue`), `GOAL_AGENT.md` (the checks list and the accept rule), `game/CONTEXT.md` spec checklist (`(test-only)`, `**Stop:**`), and the L57, L63, L66, L67, L70 records and `_meta/learnings/_index.md` lines move from Open to the code that now prevents each, with its test name.

### Open questions for the designer (the plan proceeds on the stated default)

- **Q1, accept scope.** L67 says only a structural `--accept` needs the whole unit suite; the trace says every `--accept`. Default built here: always, with the fresh-green reuse making an accept right after Rex's green run free. Say if small fixes should keep the named-tests rule (`--accept ... --quick` would then skip the suite; not built).
- **Q2, guard rule 7.** Criterion 5 loosens `guard_shell.py` for `godot_run.py check` and `mutate.py --lint`. Both start no game and write nothing, but it is the hook that enforces "Godot runs go to Rex" (L21). Default: loosen for exactly those two commands. If the designer refuses, agents keep the sentence-only brief and the goal_agent check (criterion 4) is the only gate: the plan still works, with one extra check round per parse error.
- **Q3, `--requeue` reading.** L63's text, "`--accept` lifts or re-queues a ledger-built test goal that has no marked test", is read here as a separate `--requeue` flag. The other reading is an automatic re-queue by `--accept`; it contradicts accepting a set-aside goal (T3.6/T8.1 in 0.3.2), so it was not chosen.
- **Q4, `(test-only)` marker and grandfather list** (criterion 7): wording and the old specs' handling are the implementer's default; the designer may prefer a different marker.
- **Q5, Godot `--check-only` on 4.2.1.** Whether a script that uses `class_name` types of other scripts parses in a bare `--check-only` run (without the import cache) is unverified. CP1's proof settles it on the current tree; if it gives false FAILs, the fallback is to run `--check-only` after the same `--refresh` the `tests` check does, or to use the `start` suite's parse output only. The designer is not needed unless neither works.

## Read first

Build in a fresh session. Read these, in this order. Line numbers are as of commit 29b87ff.

1. `AGENTS.md` (the one rule; session flow) and `.claude/skills/planner/SKILL.md` sections 4-6 (this plan's way of running).
2. `_tools/CONTEXT.md` rows `godot_run.py`, `mutate.py`, `goal_agent.py`, `spec_lint.py`, `gd_lint.py`, `checkpoint.py`, `test_goal_agent.py`; `GOAL_AGENT.md` (the checks list and the `--accept` paragraph, grep `--accept`).
3. `_meta/drafts/0.3.5/trace-analysis-0.3.5-run.md` lines 25-50 (the failure table and ranked suggestions 1-3, 8).
4. Learnings: `_meta/learnings/_index.md` lines 60-73, then L57, L63, L66, L67, L70, L71 (what gd_lint guards, so the new `parse` check does not duplicate it), L54 (the `extra` round), L41/L42 (timeouts, change impact), L69 (pending-work) in `_meta/learnings/`.
5. Code to copy:
   - `gd_lint` as a step check: `goal_agent.py:1461` (entry in `checks()`), `:1469-1487` (`changed_gd`, `run_check`), test `test_goal_agent.py:863-882`.
   - Check ordering and the failure break: `goal_agent.py:1445-1462` (`checks`), `:2007-2089` (the loop: `failed`, `if label in ("contract", "tests"): break` at `:2088`), the `extra` round `:1995`, fix-round routing after `:2092` (grep `failed` to find how a label picks its owner; `LABELS_RULE` `:1465` shows a per-label brief hint).
   - Suite command building and the `start`-parse failure: `godot_run.py:144-170` (`command`), `:129-131` (`parse_broken`, `PARSE_BROKEN` regex), `:609-660` (`main`), `:56` (`GODOT` path: only this script knows it).
   - `mutate.py:17` (file format: `find` exactly once), `:115-138` (`main`), `:173-179` (the runtime count check to mirror), `test_mutate.py:27-76` (fake-clock fixture; `python -I _tools/test_mutate.py`).
   - `--accept`: `goal_agent.py:2713-2738`; `checkpoint()` `:1889-1914`; `final_suite()` `:2254-2296` and `fresh_green_full()` `:1713-1736`; `run_tests_once_more()` `:1638-1653`; `FULL_SUITE` `:136`; test `test_goal_agent.py:751-757`.
   - Scan: `gaps()` `:594-673`, marks collection `:561-566`, `marked_tests()` `:1548-1566`, `parse_spec` owners `:390-480` (empty `owners` at `:404`, Contract fill `:457`), `open_questions()` `:676-688`, `ambiguous` `:661`.
   - `spec_lint.py:133-183` (`check_lines`, `lint`), `:186-200` (`--staged`); `.githooks/pre-commit:22-33`.
   - `approval_gate()` `goal_agent.py:2640-2655` and its grandfather list: the pattern for a file-name list.
   - `guard_shell.py:25-29` and `:140-180` (rule 7 and the Quinn exception function at `:162`) and its test file (find with Grep `guard_shell` in `_tools/test_*.py`).

## Tasks

One owner per file per checkpoint. Owner `GP` = general-purpose subagent on a cheap model; the lead writes no code. Each task ends with its proof command.

**CP1: the parse gate (criteria 1-5)**

- **T1 (GP) `godot_run.py`: `check` mode.** In `main` (`:609`), before the suite argparse, handle `argv[0] == "check"`: per file, run `[GODOT, "--headless", "--path", root, "--check-only", "-s", "res://<rel>"]` with a 60 s timeout (copy the subprocess and timeout handling of `run_suite`, `:464`), take the first line matching Godot's `Parse Error` / `SCRIPT ERROR` from the output (reuse `PARSE_BROKEN`), print `PASS`/`FAIL` rows, exit as criterion 1. Honour `CHILLBEE_HEADLESS` like the other modes (`run_lock.refuse_if_live`). Pitfall (Q5): a bare check of a script that names another script's `class_name` may need the class cache: if the first run shows false FAILs on the current tree, add `--refresh` once per call (`refresh()` `:532`). Tests: pure helpers (row building, path validation) in `_tools/test_generate.py` next to the other godot_run helper tests. Proof: `python -I _tools/test_generate.py`; then Rex: `python -I _tools/godot_run.py check game/scripts/main.gd game/tests/run_tests.gd` exits 0, and the same on a temp copy of a script with an indent error exits 1 naming the file.
- **T2 (GP) `mutate.py` + `test_mutate.py` + `.githooks/pre-commit`: `--lint`.** Add `--lint` to `main`; implement a pure `lint_rows(mutations, root)` returning the BROKEN rows (count != 1, file missing, duplicate name), reused by the runtime check at `:175-179` so there is one count rule. Pre-commit: a block after the `gd_lint` block, only when `game/tests/mutations.json` or a `game/scripts/*.gd` is staged (`git diff --cached --name-only`). Pitfall: the pre-commit `python -I -c` compile line at `:6` already covers syntax; do not duplicate. Proof: `python -I _tools/test_mutate.py` (add: a 0-count find, a 2-count find, a missing file, a clean file, and that `--lint` never calls `godot_run`).
- **T3 (GP) `goal_agent.py` + `test_goal_agent.py`: the checks and briefs.** In `checks()` add `("parse", py + ["_tools/godot_run.py", "check"], None)` after `contract` (a change/test goal, not handoff) and `("mutation lint", py + ["_tools/mutate.py", "--lint"], None)` for `goal["kind"] == "test"`; extend `changed_gd(base)` with a `roots` argument so `parse` also takes `game/tests/*.gd`; extend `run_check()` for the `parse` label like `gd_lint` (no changed files -> PASS, missing script -> named failure). In the step loop, a `parse` or `mutation lint` failure breaks the round's checks (`:2088`) and routes to the file's owner with a short brief; count these rounds with the `extra` mechanism, cap 2. Replace the `--check-only` sentence in both briefs (`:927` and Patricia's brief built in the `for owner in goal["owners"]` loop `:939`) with the two commands. Pitfall: the `tests` check includes `--refresh`; `parse` must not (it is the cheap one). Do not touch spec parsing here (T7 owns `gaps`/`parse_spec` in CP3). Proof: `python -I _tools/test_goal_agent.py` with new tests: `checks()` lists `parse` before `tests`; a fake `parse` failure on a Quinn-owned file runs one short Quinn round and the next check passes without using a `MAX_FIX_ROUNDS` slot; a `mutation lint` failure names the mutation.
- **T4 (GP) `guard_shell.py` + its test: rule 7 exception.** Allow any agent `godot_run.py check` and `mutate.py --lint` (exact command shapes only; no other suite name, no `--root`/`--file` pointing outside the repo). Wait for Q2 only if the lead says so; default proceed. Proof: the guard's test file (find it with Grep) plus a case per allowed and still-refused command.

T1, T2, T3, T4 own different files and run in parallel (T3 relies on the command names fixed above, not on T1/T2's code).

CP1 check (lead, then Rex): `python -I _tools/test_generate.py`, `python -I _tools/test_mutate.py`, `python -I _tools/test_goal_agent.py`, the guard test, `python -I _tools/mutate.py --lint` (exit 0 on the real file; if it lists real stale finds, those are known: handoff 12/12 says 68 of 453 finds are stale; then the pre-commit block and the goal_agent check must treat `--lint` output as the stale-find report's superset: decide in Progress whether the lint warns or fails on files in `STALE_FIND`'s accepted list, default fail), Rex: `godot_run.py check` on every `game/scripts/*.gd` and `game/tests/*.gd` exits 0. Commit.

**CP2: `--accept` needs the suite (criterion 6)**

- **T5 (GP) `goal_agent.py` + `test_goal_agent.py`.** In the `if a.accept:` branch (`:2729`) before `checkpoint()`: reuse a fresh green unit run (generalise `fresh_green_full()` to take the log list, `FULL_LOGS` default, `("unit", "start")` for accept; the rule of "no build file changed since it began" stays) else run `[sys.executable, "-I", "_tools/godot_run.py", "--refresh", "unit", "start", "--time-scale", "6", "--skip-x1", "--shards", "4"]` through `run_tests_once_more()`. Red/timeout: write `Accept refused:` and the failing names (use `failing_tests(out)`) to the board, `g.finish_board(...)` stopped, return 1, no ledger write. Pitfall: `--accept` is also used for a note-only record where nothing changed since a green run (the `fresh_green` path covers it); the existing test `:751` uses a fake `run_cmd`: extend `fake_cmd` to return a green unit summary. Proof: `python -I _tools/test_goal_agent.py` with: accept with a fake red unit run -> exit 1, no ledger entry, no commit; fake green -> as before; a fresh green log -> no run.

CP2 check: `python -I _tools/test_goal_agent.py`; a dry real use is not possible without a spec stop: run `python -I _tools/goal_agent.py <a done spec> --accept <ID> --note x` is NOT allowed (it would write a ledger): instead call it on a fixture spec via the test only. Commit.

**CP3: spec and scan fixes (criteria 7-10)**

- **T6 (GP) `spec_lint.py` + its test (and the grandfather list).** Criterion 7: in `check_lines()` (`:133`) add the owner FAIL using `ga.parse_spec(...)["goals"]` (`kind == "change"`, empty `owners`, no `(test-only)` in `text`); first run it over every `game/specs/*.md` (not handoffs) and put the result in Progress; failing old specs get `(test-only)` edits only when the item truly is test-only, otherwise the file name goes in a `GRANDFATHERED` set (never edit a shipped spec's approved text to pass a lint: that is a designer spec edit, so list it as open instead). Pitfall: `parse_spec` fills `Patricia` for any item with config keys (`:460`), which is correct and must stay. Proof: `python -I _tools/spec_lint.py game/specs/<each>.md`; fixture specs with and without a Contract line; `python -I _tools/spec_lint.py --staged` on a staged spec.
- **T7 (GP) `goal_agent.py` + `test_goal_agent.py`: criteria 8, 9, 10 (one task: all three edit `gaps()` and the marks code).** (a) L57: detect `**Stop:**` in a change item's text in `parse_spec` (`goal["stop"]`), feed it to the `ambiguous`/`questions` computation in `gaps()` (`:657-662`) unless the text contains `(answered`. (b) L63: `checkpoint()` takes an `accepted=note` argument written to the ledger entry on `--accept` (`:2732`); `gaps()` treats a test goal with `accepted` as done; marks no longer limited to group-commented tests (`:623-626`); `--requeue ID` flag in `main` (argparse block `:2655-2670`, handler beside `--accept`). (c) L70: marks collection `:561-566` keeps the version, `found["marks"]` is filtered per spec version (the spec's version, plus bare marks passing `bare_mark_is_new`), Quinn's brief text `:928` asks for `# goal <version> <ID>`. Also the staged-bare-mark FAIL: put it in `test_registry.py` only if that tool already reads `# goal` lines (grep first); otherwise in `spec_lint.py`'s `--staged` is the wrong place (it reads specs): then add it as a `goal_agent.py --check-marks` mode run by pre-commit, and say so in Progress. Pitfall: the existing fixtures use bare marks (`test_goal_agent.py:466, 487, 998, 1433`); they stay valid through the bare-mark rule, new tests use versioned marks. Proof: `python -I _tools/test_goal_agent.py`.

T6 and T7 run in parallel (different files). CP3 check (lead): `python -I _tools/test_goal_agent.py`, the spec_lint test, `python -I _tools/spec_lint.py game/specs/0.4-full-automation.md` (no new FAIL), `python -I _tools/goal_agent.py 0.4-full-automation.md --plan` (read-only; same goal statuses as before the change except those the new rules justify; list the differences in Progress). Commit.

**CP4: docs and records (criterion 11)** One GP task per file group, run in parallel: (a) `_tools/CONTEXT.md` rows and `GOAL_AGENT.md`; (b) `game/CONTEXT.md` spec checklist lines; (c) `_meta/learnings/` L57, L63, L66, L67, L70 status lines and `_index.md` (each `prevention: code`, naming the test), plus one new record only if something broke while building. Check: `python -I _tools/consistency.py`, `python -I _tools/links.py`. Commit.

## Checkpoints

| CP | Tasks | Named check (command and expected result) |
|---|---|---|
| CP1 | T1-T4 | `python -I _tools/test_generate.py`, `test_mutate.py`, `test_goal_agent.py` and the guard test all OK; `python -I _tools/mutate.py --lint` exits 0 (or its listed rows are decided in Progress); Rex: `godot_run.py check` over all scripts and tests exits 0, and a script with a planted indent error exits 1 naming it |
| CP2 | T5 | `python -I _tools/test_goal_agent.py` OK, with the red-suite accept refused and writing nothing |
| CP3 | T6, T7 | `test_goal_agent.py` and the spec_lint test OK; `spec_lint.py` over `game/specs/*.md` lists no unexplained FAIL; `goal_agent.py 0.4-full-automation.md --plan` unchanged apart from justified rows |
| CP4 | docs | `consistency.py` and `links.py` pass |

Each checkpoint: run the check, commit, write the result and evidence into **Progress**, then the next.

## How to run it

- The lead (main session) reads the whole plan and writes no code.
- At each checkpoint, launch every parallel task as a subagent in one message. Each brief names its task, its files only, the quality bar (`edit-lines-only`: change only the needed lines), a reply of at most 150 words with the files changed and the command result, and forbids git. Brief only that task's rows (sliced briefs).
- Only the lead runs the check, commits and updates **Progress**. Commits go on `main`, through the pre-commit gate, never `--no-verify`; stage by path or glob.
- Godot runs (the `godot_run.py check` proof, the `start`/unit confirmations) go to Rex with `--time-scale 6` where a suite runs; tooling tests (`test_goal_agent.py`, `test_mutate.py`, `test_generate.py`, `links.py`, `consistency.py`) the lead runs by path with `python -I`, never inline Python. No test run may start while a goal run holds `_meta/usage/goal-run.lock`.
- Anything unplanned is written into the plan before anyone builds it. Something that broke gets an L-number record in `_meta/learnings/`.
- If the context is half full after a checkpoint, write the next checkpoint into **Progress** and stop for a fresh session.
- Before CP1: the lead gives this plan to a fresh general-purpose subagent for the review (does it serve the goal, is it complete, is it safe, can it be built right the first time) and writes the findings into the plan.
- After the last checkpoint, before the final report: the lead rewrites `_meta/memory/session-handoff.md` (NEXT and Still open: remove the two planner jobs this plan covers) itself, commits it, and ends the report by telling the designer to `/clear`.

## Proof

Each criterion, its test and a one-line breaking edit that must make it fail (apply, see the failure, revert with the exact inverse Edit; never `git checkout`):

| # | Test | Breaking edit |
|---|---|---|
| 1 | Rex `godot_run.py check` on a planted-error temp copy exits 1; `test_generate.py` helper tests | in `godot_run.py`, make the check mode return 0 whatever Godot printed |
| 2 | `test_mutate.py` lint cases (0, 2 matches, missing file, clean) | change the `!= 1` count rule in `lint_rows` to `== 0` |
| 3 | stage a `mutations.json` with a bad `find` and run `.githooks/pre-commit`: refused | delete the new pre-commit block |
| 4 | `test_goal_agent.py`: `parse` before `tests`; short round not using a fix slot; lint failure named | remove `parse` from `checks()` |
| 5 | `test_goal_agent.py` brief text names both commands; guard test allows only the two shapes | restore the `--check-only` sentence; allow `godot_run.py unit` in the guard |
| 6 | `test_goal_agent.py` accept cases (red refused and writes no ledger, green proceeds, fresh log reused) | skip the suite call in the accept branch |
| 7 | spec_lint fixtures | drop the owner FAIL |
| 8 | fixture spec with `**Stop:**`: goal ambiguous; with `(answered`: ready | ignore `goal["stop"]` in `gaps()` |
| 9 | tests: accepted ledger entry makes a test goal done; mark outside a group comment counts; `--requeue` removes the entry and refuses a goal not in the ledger | make `gaps()` ignore `accepted` |
| 10 | fixture: two specs, same goal id, each sees only its own versioned mark | revert the version filter on `found["marks"]` |
| 11 | `consistency.py`, `links.py`; the learnings index lines name their tests | n/a (docs) |

Whole-build commands: `python -I _tools/test_goal_agent.py`, `test_mutate.py`, `test_generate.py`, the guard test, `python -I _tools/spec_lint.py` over the specs, `python -I _tools/links.py`, `python -I _tools/consistency.py`, `python -I _tools/py_tests.py` if present.

Before each commit, check the actual files (`git diff --stat`, read the changed hunks), not the subagents' reports; send mismatches back. Commit only when every check passes.

Finally use it through its real entry points: Rex runs `python -I _tools/godot_run.py check game/scripts/main.gd` and `python -I _tools/mutate.py --lint`; the lead runs `python -I _tools/goal_agent.py <a done spec> --plan` and `python -I _tools/spec_lint.py game/specs/0.4-full-automation.md`. At the next real goal run, read the board: a `parse` row appears before `tests`.

## Review (planner step 7, 12/13 ~04:15, Sonnet subagent; fold in before building)

- R1 **BLOCKER**, criteria 2-4 / T2 / CP1 check: 68 of 453 mutation finds are stale (option B, 0.3.6), so a hard `mutate.py --lint` would refuse every commit staging a script or mutations.json and fail every test-goal round; the "default fail" contradicts criterion 2. Lead's lean (designer question): lint FAILs only on count > 1, a missing file or a duplicate name; count 0 WARNs like STALE_FIND (`goal_agent.py:180`), or a stale-find allowlist.
- R2 should, T1/Q5: `game/project.godot:19-21` has an autoload (`Economy`); bare `--check-only -s` may not know autoloads, so false FAILs. Name it in Q5; CP1's "exit 0 over all scripts" is a go/no-go before T3-T5 build on `parse`.
- R3 should, T1: `godot_run.main` calls `run_lock.refuse_if_live` first (`godot_run.py:610`); keep it first for `check`, show it passes under CHILLBEE_HEADLESS (goal_agent's `parse` check has env None, `goal_agent.py:1451`); add a test that `check` is refused with a live lock when not headless.
- R4 should, T3: the short owner fix round (cap 2, outside MAX_FIX_ROUNDS) is one sentence; `if label in ("contract","tests"): break` (`:2088`) has no `parse`/`mutation lint` routing. Split T3 into checks+briefs and the round mechanism, citing the routing code after `:2092`.
- R5 should, T7(c)/criterion 10: `marked_tests()` already filters by version (L51, `goal_agent.py:1548-1566`); only the `found["marks"]` regex (`:561-566`) is left.
- R6 should, T4: the exception goes in `rex_only`/`quinn_probe` (`guard_shell.py:~162`), rule 7 text `:25-29`, tests in `_tools/test_guard_shell.py`; the regex must reject `;`/`&&` chains and `--root` outside the repo.
- R7 nit, CP2: `fresh_green_full()` handles full logs only; the `("unit","start")` generalisation needs its own test.
- R8 nit, Proof #5: name the guard regex line the breaking edit changes.

## Progress

(empty)
