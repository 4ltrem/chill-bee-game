---
author: orchestrator
type: plan
status: done
description: "Workflow fixes from the 12/12 0.4 goal run: a label gate, content/ staged by accepts, a test-table and layout-budget report for specs, a lint for the 4.2.1 crash patterns (L71, L73), designer-only spec approval, and one long run at a time"
---

# Plan: workflow fixes from the 0.4 run

Planned 2026-12-12 (designer: "write the workflow fixes as a planner plan", after the session retrospective). Tooling only: `_tools/`, `.githooks/`, `game/CONTEXT.md`'s spec checklist. Run it in a fresh session **after the 0.4 goal run has ended** (rule: one long run at a time; `goal_agent.py` and `guard_shell.py` rule 6 own `game/` while `_meta/usage/goal-run.lock` exists).

## Goal and done

As the designer, I want the goal runs to stop only on real design questions, not on labels, staging, stale test tables, layout budgets, silent engine crashes or my missing approval, so that a spec like 0.4 runs through without the main session hand-fixing the same class of failure again and again.

What broke in the 0.4 run (evidence: `game/reports/goal/0.4/blackboard.md`, commits `aa01eb0`..`ae93e91`):
- Labels: C13, C7 and C9 stopped on `t_journal_csv_equals_script_output`: agents hand-edited `game/translations/journal.csv`; the spec's main-session step (labels into `content/ui-labels.md` before the run, spec Contract) was skipped. C12 added 6 duplicate keys.
- Staging: the C13 `--accept` checkpoint left `content/ui-labels.md` uncommitted (`BUILD_PATHS`, `_tools/goal_agent.py:1499`, has no `content/`).
- Test tables: `QB_IDS` (`game/tests/test_helpers_8.gd:7`), `RD_CFG` (`test_helpers_12.gd:10`), `_SHOP_IDS` (`test_shop.gd:20`), the wall-clock allowlist (`test_speed.gd:275`) and the shop row index broke as each new upgrade landed (C1, C2, C9, C11).
- Layout budgets: the Hive tab overflowed (C5, designer stop) and two QuickBuy notes pushed the bar off screen (C9, C1).
- Engine: C1 crashed Godot 4.2.1 with no log line (L73, same family as L71).
- Approval: the main session set the 0.4 spec `status: approved` itself under the designer's /goal.
- Parallel runs: the Godot-upgrade baseline (Rex) ran in `game/` just before the 0.4 run, and was stale at once.

Acceptance criteria:

1. `python -I _tools/label_check.py` exits 1 and names the key when (a) `journal.csv` differs from `journal_csv.py`'s output, or (b) a `tr("<literal>")` / `TranslationServer.translate("<literal>")` key in `game/scripts/*.gd`, or a scene Label `text` equal to a `snake_case` key, has no row in the generated CSV; exit 0 on the current tree.
2. `goal_agent.py` runs `label_check.py` as a step check (beside `contract`, `scope`) and its fix-round brief for a `labels` FAIL says "add the row to `content/ui-labels.md` (EN table, FR table, CSV block), run `python -I _tools/journal_csv.py`, never edit `journal.csv`". Patricia's `SCOPE` (`goal_agent.py:2420`) includes `content/ui-labels.md` and `game/translations/`.
3. `goal_agent.py` `BUILD_PATHS` (:1499) and `checkpoint.py` `DEFAULT_PATHS` (:17) include `content/ui-labels.md`, so a goal checkpoint or `--accept` commits it.
4. `python -I _tools/upgrade_tables.py` prints (a) every test file and line holding a literal list or dict with 3 or more ids from `Economy.UPGRADE_IDS` (`game/scripts/economy.gd:61`), (b) rows per Shop tab from `shop_ui.gd` `TAB_OF` against the 5-row budget (`shop_ui.gd:13`), (c) the longest EN and FR `quick_note_*` text that passes today, as the note budget. `goal_agent.py --plan` prints its output under "Tables a new upgrade must join".
5. `game/CONTEXT.md` gains a "Spec checklist for a new upgrade" (5 lines: tab and row budget, note budget, the tables from criterion 4 named in the Quinn contract, labels added before the run, no wall-clock read without the allowlist).
6. `python -I _tools/gd_lint.py [files]` FAILs on (a) a `Dictionary` default argument (`: Dictionary = {`), (b) `.merged(`, (c) `as Array[` applied to a Dictionary index (`\w+\["[^"]+"\] as Array\[`), (d) `[] as Array[` inside a Dictionary literal; exit 0 on the current `game/scripts/`. `.githooks/pre-commit` runs it on staged `game/scripts/*.gd`; `goal_agent.py` runs it as a step check. The rule header names L71/L73 and "Godot 4.2.1: recheck after the 4.7.2 upgrade".
7. `goal_agent.py` builds only a spec whose frontmatter has `approved:` with a date and a `designer:` quote, written by `python -I _tools/approve_spec.py <spec> --designer-said "<quote>"` (which sets `status: approved` and the line). `guard_shell.py` blocks a main-session Edit/Write that adds `status: approved` to `game/specs/*.md` and names the command. The rule text says the quote comes from the designer's own AskUserQuestion answer, never from a /goal line.
8. `godot_run.py`, `mutate.py`, `build.py` and `ui_shots.py` refuse to start while `_meta/usage/goal-run.lock` is live (not stale, 12 h rule as `guard_shell.py`), unless `CHILLBEE_GOAL_RUN=1` is set; `goal_agent.py` sets it for every command it runs.
9. `python -I _tools/py_tests.py`, `test_goal_agent.py`, `links.py`, `consistency.py` all pass.

Out of scope: rewriting the existing test tables (that is the next spec's Quinn work, using criterion 4's report), the mutation baseline (`mutate.py` full run timing out at x1, plan `_meta/drafts/0.3.6/plan-godot-4-7-upgrade.md` Progress), the Godot upgrade itself.

## Read first

- This session's evidence: `game/reports/goal/0.4/blackboard.md` (the "Waiting for the designer" and "Resumed" sections), `_meta/learnings/L72-goal-run-rest-tests-outgrew-unit-cap.md`, `L73-typed-array-in-dictionary-crash.md`, `L71-godot-421-dictionary-default-arg-crash.md`.
- `_tools/CONTEXT.md` rows for `goal_agent.py`, `spec_lint.py`, `spec_factcheck.py`, `checkpoint.py`, `journal_csv.py`, `guard_shell.py`.
- `_tools/journal_csv.py:17` (`UI_TEXT` sources), `:51-56` (`ui_rows`, reads the CSV block in ```` ``` ````); `game/tests/` test `t_journal_csv_equals_script_output` (grep it) for the byte-compare to copy.
- `_tools/goal_agent.py`: `checks()` :1440-1450 (where step checks are listed: copy the `contract` entry), `BUILD_PATHS` :1499, `commit_goal` ~:1795-1815, `SCOPE` :2420, `out_of_scope` :2434, the approval gate :2548, `LOCK` :122 and its write ~:2600, `run_cmd` (grep) for where child env is set.
- `_tools/checkpoint.py:17` (`DEFAULT_PATHS`), `:70` (lock refusal to copy for criterion 8).
- `_tools/guard_shell.py:19-31` (rules 6 and 7: the lock rule and how a rule is written and tested).
- `_tools/spec_lint.py:163` (`lint()`), `.githooks/pre-commit:6-30` (how a check is wired and its message style).
- `game/scripts/economy.gd:61` (`UPGRADE_IDS`), `game/scripts/shop_ui.gd:13` (5-row budget), `:92-99` (`TAB_IDS`, `TAB_OF`); `content/ui-labels.md` (three places per key: EN table, FR table, CSV block).
- `_meta/memory/edit-lines-only.md`, `no-hand-marked-done.md`, `rex-runs-scripts.md`, `source-before-spec-item.md`.

## Tasks

Owners: **GP** = general-purpose subagent (cheap model), **Lead** = main session (checks, commits, docs admin; no code). One owner per file per checkpoint.

### Checkpoint 1 (all parallel)

- **T1 (GP) label check.** New `_tools/label_check.py` and `_tools/test_label_check.py` (fixtures in a temp dir: a CSV mismatch, a missing `tr()` key, a scene key, a clean tree). Import `journal_csv` to build the expected CSV in memory (no file write). Pitfall: dynamic keys (`tr(KEYS[id])`, `"shop_desc_" + id`) are not literals; skip them, and also check the `NAME_KEYS` dict values in `shop_ui.gd` (the C2 errors). Proof: `python -I _tools/test_label_check.py`; `python -I _tools/label_check.py` exits 0.
- **T2 (GP) goal_agent wiring.** `_tools/goal_agent.py` only: add `labels` (T1's script) and `gd_lint` (T3's script, on the step's changed `.gd`) to `checks()`; the `labels` FAIL brief text of criterion 2; `content/ui-labels.md` in `BUILD_PATHS`; `content/ui-labels.md` and `game/translations/` in Patricia's `SCOPE`; the `approved:` + `designer:` gate (criterion 7) next to :2548; `CHILLBEE_GOAL_RUN=1` in the env of every child command; `--plan` prints `upgrade_tables.py` output (T5). Tests in `_tools/test_goal_agent.py` (copy its fake-agent fixtures). Pitfall: the scripts from T1/T3/T5 land in the same checkpoint: call them by path with a clear "missing script" message so T2's tests can stub them. Proof: `python -I _tools/test_goal_agent.py`.
- **T3 (GP) gd_lint.** New `_tools/gd_lint.py` and `_tools/test_gd_lint.py` (one fixture per pattern of criterion 6 plus the fixed `uncap_fork.gd` shape from L73, which must pass). `.githooks/pre-commit`: one block after `spec_lint --staged`, on staged `game/scripts/*.gd`. Pitfall: comments and strings (strip `#` tails as `test_speed.gd` `_wall_clock_hits` does, :278-295). Proof: `python -I _tools/test_gd_lint.py`; `python -I _tools/gd_lint.py game/scripts/*.gd` exits 0.
- **T4 (GP) approval and lock.** New `_tools/approve_spec.py` + `_tools/test_approve_spec.py`; `_tools/guard_shell.py` new rule 8 (block adding `status: approved` to `game/specs/*.md` by Edit/Write; message names `approve_spec.py` and AskUserQuestion) with its test where guard rules are tested (grep `guard_shell` in `_tools/test_*.py`); `_tools/checkpoint.py` `DEFAULT_PATHS` + `content/ui-labels.md`. Pitfall: existing approved specs keep working: the gate (T2) applies only to specs with `version` >= 0.4.1 (state it in the rule), so 0.4 can finish. Proof: the two test files.
- **T5 (GP) lock in the runners + upgrade tables.** `_tools/godot_run.py`, `_tools/mutate.py`, `_tools/build.py`, `_tools/ui_shots.py`: refuse while the lock is live unless `CHILLBEE_GOAL_RUN=1` (copy `checkpoint.py:70` and the 12 h stale rule from `guard_shell.py`); new `_tools/upgrade_tables.py` (criterion 4) with `_tools/test_upgrade_tables.py`. Pitfall: Rex's own verification runs between goal-run stops happen with no lock (the run has exited), so they are not blocked; say so in the refusal text. Proof: `python -I _tools/test_upgrade_tables.py`; `python -I _tools/test_generate.py` (it tests `godot_run`).

Check (lead): `python -I _tools/py_tests.py`, `python -I _tools/test_goal_agent.py`, `python -I _tools/label_check.py`, `python -I _tools/gd_lint.py game/scripts/*.gd`, `python -I _tools/upgrade_tables.py`; commit.

### Checkpoint 2 (lead, docs and records)

- `_tools/CONTEXT.md`: rows for `label_check.py`, `gd_lint.py`, `approve_spec.py`, `upgrade_tables.py`; the lock line under `godot_run.py`.
- `game/CONTEXT.md`: the "Spec checklist for a new upgrade" (criterion 5).
- `_meta/learnings/`: L74 (labels skipped → 3 stops; the label gate), L75 (spec self-approved under /goal; approve_spec), each with its index line; L71 and L73 status lines name `gd_lint.py`.
- `_meta/memory/`: a feedback memory "spec approval is the designer's own answer, never a /goal" with a MEMORY.md line.
- Check: `python -I _tools/links.py`, `python -I _tools/consistency.py`; commit.

## Checkpoints

| # | Done when | Check |
|---|---|---|
| 1 | five tools built and wired | `py_tests.py`, `test_goal_agent.py`, the four new scripts exit 0 on today's tree |
| 2 | docs, records, memory | `links.py`, `consistency.py` |

Built one at a time: check, commit, write result and evidence into **Progress**, then the next.

## How to run it

- Step 0 done 12/12 (Sonnet review). Findings, binding on the tasks above where they differ:
  - R1 (T3): rule (a) matches only func signatures, `^\s*(static\s+)?func\b.*\(.*:\s*Dictionary\s*=\s*\{`; variable and const Dictionary literals (about 55 legal lines, e.g. `shop_ui.gd:14`) are not flagged. Add a fixture for `main.gd:943`'s `[..] as Array[Rect2]` (must pass).
  - R2 (T2, T5): set `os.environ["CHILLBEE_GOAL_RUN"] = "1"` once in `goal_agent.py` main next to the lock write (~:2600), so Patricia's and Quinn's own shells inherit it (`run_cmd` :1409-1417 merges env per call; :1997 passes its own env). Better still: reuse the existing `CHILLBEE_HEADLESS` bypass (`guard_shell.py:114`) instead of a second variable. T5 imports one shared lock-age helper (move `LOCK`/`STALE` from `guard_shell.py:47` into it), never four copies.
  - R3 (T2, T4): the approval gate exempts specs by a grandfather list (every spec `status: approved` before this plan lands), not a version compare (`0.4` vs `0.4.1` string compares break). Test both a listed and an unlisted spec.
  - R4 (T2): `checks()` (:1441) has no file list; the `gd_lint` step check gets its `.gd` files from `git diff --name-only <base>` with the existing `base` argument.
  - R5 (T1): first extract `build_csv() -> str` from `journal_csv.py` `main()` (:35), with `main()` calling it; T1 is that file's single owner.
  - R6 (T2): `BUILD_PATHS` is also used at :1692, :1801 and :2118 (the "Held: no file changed" check); adding `content/ui-labels.md` changes held-detection too: test that a labels-only change is not "held".
  - R7 (T4, T5): no shared test file: T4's guard test goes in `_tools/test_guard_shell.py` (new) and T5's lock test in `_tools/test_run_lock.py` (new); neither edits `test_generate.py`.
  - R8 (T1): scene Labels count only when their `text` is a key-shaped string (`^[a-z][a-z0-9]*(_[a-z0-9]+)+$`) that is not plain English; gate T1 on a clean exit over today's tree before T2 wires it.
- Start only when no goal run is live (`_meta/usage/goal-run.lock` absent) and the 0.4 run has ended.
- The lead reads the whole plan and writes no code.
- At each checkpoint, launch every parallel task as a subagent in one message. Each brief names its task, its files only, the quality bar ([[edit-lines-only]]: change only the needed lines), a reply of at most 150 words with the files changed and the command result, and forbids git.
- Only the lead runs the check, commits and updates **Progress**. Commits go on `main` ([[one-folder-rule]]), through the pre-commit gate, never `--no-verify`; stage by path or glob.
- Godot runs go to Rex ([[rex-runs-scripts]]) with `--time-scale 6` ([[test-speed-fixes]]); tooling tests the lead runs by path with `python -I`, never inline Python ([[no-inline-python]]).
- Anything unplanned is written into the plan before anyone builds it. Something that broke gets an L-number record in `_meta/learnings/`.
- If the context is half full after a checkpoint, write the next checkpoint into **Progress** and stop for a fresh session.
- After the last checkpoint: the lead rewrites `_meta/memory/session-handoff.md` (NEXT and Still open), commits it, and tells the designer to `/clear`.

## Proof

| Criterion | Test | Breaking edit (must make it fail) |
|---|---|---|
| 1 | `test_label_check.py`; `label_check.py` on the tree | append a row to `game/translations/journal.csv` by hand: `label_check.py` exits 1 naming it |
| 2 | `test_goal_agent.py` (labels check listed; FAIL brief text; SCOPE) | remove `content/ui-labels.md` from Patricia's SCOPE: the scope test fails |
| 3 | `test_goal_agent.py` / a `checkpoint.py` test that `content/ui-labels.md` is staged | drop it from `BUILD_PATHS` |
| 4 | `test_upgrade_tables.py` (fixture test file with a 3-id list; a 6-row tab) | change the 3-id threshold to 30: the fixture list is missed |
| 5 | `consistency.py` / `links.py`; Grep the checklist heading | (doc; no breaking edit) |
| 6 | `test_gd_lint.py`; `gd_lint.py game/scripts/*.gd` | add `func f(d: Dictionary = {}) -> void:` to a scratch copy: FAIL |
| 7 | `test_approve_spec.py`, guard test, `test_goal_agent.py` gate | delete the `designer:` line from a fixture spec: goal_agent refuses |
| 8 | `test_generate.py` lock test; a fake fresh lock + `godot_run.py start` refuses | set the stale limit to 0 h: the refusal test fails |
| 9 | the whole-build commands | - |

- Whole build: `python -I _tools/py_tests.py`, `python -I _tools/test_goal_agent.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`; Rex: `godot_run.py start` with no lock (normal use still runs).
- At the end: apply each breaking edit, confirm the failure, then revert it with the exact inverse Edit (never `git checkout` or a reset).
- Before each commit, check the actual files, not the subagents' reports ([[fix-needs-commit]]).
- Finally, through the real entry points: `goal_agent.py <spec> --plan` shows the tables section; a pre-commit with a staged `.gd` runs `gd_lint`; `approve_spec.py` on a scratch spec copy writes the two lines.

## Progress

- 12/12 ~16:40, CP1 partial while the 0.4 run was live (designer: start the new scripts while away; nothing wired): `label_check.py` + test (6 OK), `gd_lint.py` + test (9 OK, `game/scripts/*.gd` exit 0), `upgrade_tables.py` + test, `approve_spec.py` + test (both "all passed", checked by the lead). Not yet committed (pre-commit `consistency.py` may want their `_tools/CONTEXT.md` rows: add them in CP2). `label_check.py` caught a live gap at once: C3's `shop_needs_longfork` was hand-added to journal.csv; the lead renamed the pre-added `shop_needs_long_fork` row in `content/ui-labels.md` to it and regenerated (label_check OK). Deferred until the run ends: T1's `build_csv()` extraction (R5; label_check copies `journal_csv.main()` logic for now), all of T2, the guard rule 8 and `checkpoint.py` path in T4, the runner locks in T5, the pre-commit line in T3.
- 12/13 ~02:30, CP1 DONE (df514d1): three parallel subagents. `journal_csv.build_csv()` used by label_check; pre-commit runs gd_lint on staged `game/scripts/*.gd`; goal_agent: `labels` + `gd_lint` step checks, labels fix-round rule, `content/ui-labels.md` in BUILD_PATHS and Patricia's SCOPE, approval gate (17 specs grandfathered by name, R3), `CHILLBEE_HEADLESS=1` for children (R2), `--plan` prints the upgrade tables; new `run_lock.py` (LOCK/STALE moved from guard_shell, R2) used by guard_shell, checkpoint and the four runners; guard rule numbered **9** (8 was already link-delete). Check: py_tests 11/11, test_goal_agent 113 OK, test_run_lock 5, test_guard_shell 7, test_generate 107, label_check/gd_lint/upgrade_tables exit 0, consistency, links; `goal_agent.py 0.4-full-automation.md --plan` prints the tables section. Breaking edits: SCOPE (agent B), STALE=0 (agent C), a hand-added journal.csv row (label_check exit 1 naming it), a Dictionary default arg in `auto_scraper.gd` (gd_lint exit 1); each reverted by the inverse Edit.
- 12/13, CP2 DONE: `_tools/CONTEXT.md` rows (run_lock, label_check, gd_lint, approve_spec, upgrade_tables; guard rule 9), `game/CONTEXT.md` spec checklist, L74, L75, L71/L73 status now Code, memory `spec-approval-designer-only`. Not run through a real entry point: a commit with a staged `.gd` (pre-commit gd_lint block), `approve_spec.py` on a scratch spec copy; Rex's `godot_run.py start` with no lock (refusal path is unit-tested).

