---
author: orchestrator
type: plan
status: draft
description: Quinn's one-off pass moving the copied test flows (second stop, shop open, CRANKING waits, screen-size literals) onto shared helpers and game/tests/flow.gd, with no test renamed and the same counts green, plus a lint for literal sizes (future-tbd item 12, L39)
---

# Plan: shared test helpers (L39 follow-up)

Written overnight 12/8 from `_meta/memory/future-tbd.md` item 12 and `_meta/learnings/L39-tests-break-whenever-a-feature-changes-or.md:16-18`. It changes only test code (`game/tests/`) and one new `_tools/` lint, with no game behaviour change. That is why it is a plan, not a spec for `goal_agent.py` (see open question 3).

## Goal and done

As the designer, I want each flow step that many tests take to live in one shared helper, so that the next feature change to that step (the second stop, the shop, the crank) turns one helper red instead of 6-11 copied tests, as items 9 and 14 of 0.2.1 did (L39).

The L39 rules have bound new tests since 11/21: `_tools/goal_agent.py:230-236` (`TEST_RULES`) and `.claude/agents/qa-build-engineer.md:21`. The copies written before that are still there (counts from a grep of `game/tests/` at a10f85f):
- **Second stop:**
  - `test_camera.gd:230` `_go_second_stop` (called from 6 files);
  - `test_second_stop.gd:25` `_second_stop_with_capped`;
  - `round6_shots.gd:373` `_second_stop`;
  - "second_stop" appears in 36 files.
- **Shop open/close:**
  - two helpers: unit `test_shop.gd:43` `_shop_open`, and windowed `flow.gd:20` `shop_open` / `:41` `shop_close`;
  - inline `set_sheet_open` copies in `test_habitat.gd:86-94,153`, `test_confetti.gd:32,39`, `test_victory.gd:88,93`, `test_shop_zoom.gd:248,314`, `test_ui_press.gd:308-399` (6) and `ui_compare_shots.gd` (6).
- **CRANKING:**
  - `test_helpers_1.gd:20-30` `_land_lid` / `_to_cranking` (callers in 19 files), and `flow.gd:33` `wait_lid_on`;
  - inline CRANKING waits in `play_loop.gd` (13), `test_centrifuge.gd` (14), `test_zoom2.gd` (10) and `test_zoom.gd` (8).
- **Waits:** the `_until` copies: `test_base.gd:328`, `play_loop.gd:85`, `lid_shots.gd:36`, `ui_compare_shots.gd:70`.
- **Screen size:** 74 lines with `720` or `1280` in 27 files. Many are comments, or deliberate sizes such as `test_ui_press.gd:198` `RS_SIZES` (the resize test). The real literals include `test_camera.gd:287,567`, `r4_measure.gd:203` and `test_shop.gd:350`.

Acceptance criteria:
1. **Inventory first.** `_meta/drafts/0.4/test-flows.md` lists every copy of each flow (second stop, shop open/close, lid on + CRANKING, `_until`, screen size, literal cell index): file:line, the helper it moves to, and "keep" with a reason for each deliberate one. The designer's scope answer (open question 1) is applied to it before any migration.
2. **One helper per flow, where every caller sees it.** Each unit helper sits in the earliest chain file that comes after everything it calls and before every caller. The chain is one line of inheritance and not in file-number order. Example: `_go_second_stop` (`test_camera.gd:230`) calls `_zoom_open_main` (`test_helpers_3.gd:93`), `_press_speed` (`test_speed.gd:25`) and `_frames_n` (`test_base.gd:361`), and test_camera's `_root_size_saved` / `_cleanup` override. So it can't simply move to `test_helpers_1.gd`. Either its dependencies move with it, or it stays where it is if every caller already comes later. The inventory (criterion 1) lists each helper's dependencies and callers in chain order, and the target file follows from that. Signatures stay the same. Windowed helpers are static funcs in `flow.gd`: `until`, plus any second-stop or crank step a windowed suite copies.
3. **Callers migrated.** Every copy in the inventory not marked "keep" calls the helper. After the pass, `grep -c 'set_sheet_open' game/tests/*.gd` is non-zero only in `flow.gd`, `test_helpers_1.gd` and tests that check the sheet itself (listed "keep").
4. **Nothing renamed, nothing lost.** The `func t_` names and the `run_tests.gd` list are identical before and after: `python -I _tools/test_registry.py` passes, and the sorted name list diffs empty against the pre-pass list saved in task A1. Every check a test made before it still makes: no `ck`/`eq` is dropped, only setup is replaced.
5. **Same results.** The full checkpoint passes the same counts as the pre-pass baseline: `godot_run.py all --time-scale 6 --shards 4` plus the x1 list. Every mutation whose `expect` names a touched test keeps its verdict (`mutate.py --tests <touched names>`): no CAUGHT turns MISSED.
6. **Shared means shared.** Breaking each helper in one line turns every migrated caller red (Proof). This is the test that L39's cause is fixed.
7. **Lint.** `python -I _tools/test_lint.py` FAILs on a non-comment line in `game/tests/*.gd` with a screen-size literal (`720`, `1280`, `1175` as a size) or an indexed cell literal (`cells[17]`, `cell_at(17)`). Exceptions are the allow-list in the script, each entry with its reason: shot scripts that set the window by design, `RS_SIZES`, and `render.gd` usage text. Whether it joins `.githooks/pre-commit` is open question 2.
8. **Recorded.** L39's status line and `_index.md` say the one-off pass is done (commit hashes), future-tbd item 12 is marked BUILT, and `game/tests/` docs (the `flow.gd:1-3` header, `test_base.gd` rules block `:6-21`) name the helpers.

### Open questions (for the designer, in AskUserQuestion, before the run)

1. **Biggest: how wide is the pass?**
   - (a) Only the four flows future-tbd names (second stop, shop open, CRANKING waits, the screen-size literals). This is smaller and done in one or two sessions.
   - (b) Every duplicate flow the inventory finds (also `_until`, hive fill, bucket fill, zoom open). This is wider: more of the suite survives the next feature change, but more test files are churned, and each file touched is a chance to change what a test checks.
   The inventory (A1) gives counts for both before the answer.
2. Does `test_lint.py` join the pre-commit gate (it blocks any commit adding a literal), or stay a check Quinn and `goal_agent.py` run? The gate is the stronger guard (L59 put `test_registry.py` there for the same reason).
3. Plan or spec? This touches only `game/tests/` (Quinn's files) and adds no game behaviour, so it is planned here. A spec would make `goal_agent.py` brief Quinn and run the mutation checks per goal, but its items would be "no behaviour change", which the spec lint and the test-impact list aren't built for.
4. Should `flow.gd:33` `wait_lid_on` and the windowed `_until` copies move from `Time.get_ticks_msec` to game time (the rule in `qa-build-engineer.md:18`)? That speeds them up under `--time-scale 6`, but can change timing in the windowed suites. This plan keeps the timing as it is, and lists the switch as a follow-up.

## Read first

- `_meta/learnings/L39-tests-break-whenever-a-feature-changes-or.md:14-18`: what broke and what was already built.
- `_tools/goal_agent.py:230-236`: `TEST_RULES`, the rule the new helpers must satisfy.
- `.claude/agents/qa-build-engineer.md:17-21`: Quinn's rules (game time, `run_tests.gd` registration, mutations).
- `game/tests/test_base.gd:1-21` (the file's rules: values from `_cfg()`, `has_method`/`call`, silent-PASS guards) and `:328` `_until`, `:342` the window scale.
- `game/tests/test_helpers_1.gd:1-30`: the first helper file, and where unit helpers go.
- `game/tests/flow.gd:1-47`: the windowed helpers, static, preloaded by 9 scripts (`lid_shots`, `make_recording_fixture`, `play_loop`, `r4_measure`, `replay_core`, `snapshot_pop`, `style_shots`, `touch_windowed`, `ui_bounds_pixels`).
- The unit chain order. One linear chain ends at `run_tests.gd <- test_confetti.gd <- test_helpers_18.gd <- ...`, and it is NOT in file-number order. A helper defined in file X is visible only to files after X in the chain. Print the chain with `grep -m1 '^extends' game/tests/*.gd` before moving anything.
- Existing helpers to move, not rewrite: `test_shop.gd:42-70` (`_shop_open`, layout-aware), `test_camera.gd:226-260` (`_go_second_stop`), `test_camera.gd:25` and `:62` (`_portrait`, `_vp`), `test_second_stop.gd:25`.
- `game/tests/mutations.json`: 436 mutations, each `expect` listing test names, which is why no test may be renamed. `_tools/mutate.py:114-121` (`--tests` keeps the mutations naming a touched test; `--budget`).
- `_tools/test_registry.py` (pre-commit, L59) and `.githooks/pre-commit:18-21`.
- `_tools/godot_run.py:612-630`: flags (`--only` comma list, `--shards`, `--time-scale`, `--skip-x1`).
- Learnings:
  - L15: raw tabs in mutations.json crashed mutate, so leave mutations.json untouched.
  - L16: a mutation passed because placement depended on layout.
  - L47: the bugs were in the new tests, so diagnose before a fix round.
  - L59: unregistered tests never ran.
  - L61: an endless wait hung the unit run. A moved `_until` must keep its timeout.
- [[test-speed-fixes]], [[rex-runs-scripts]], [[edit-lines-only]], [[no-hand-marked-done]], [[diagnose-before-third-round]].

## Tasks

| Task | File(s) | Change | Owner | Proves it |
|---|---|---|---|---|
| A1 | `_meta/drafts/0.4/test-flows.md` (new), `_meta/drafts/0.4/test-names-before.txt` (new) | Criterion 1. Grep-based inventory, one table per flow, with "move to" and "keep + reason". Also the sorted `func t_` names of every `game/tests/*.gd` (`grep -ho "^func t_[a-z0-9_]*"`). Read only; change no test. | Quinn (`qa-build-engineer`) | the lead reads it; the designer answers question 1 on its counts |
| A2 | none (runs only) | Baseline: `godot_run.py start --refresh`, `all --time-scale 6 --shards 4`, and the x1 list if non-empty. Note the counts. | Rex | counts in **Progress** |
| B1 | the chain files A1's inventory names as targets and sources (expected: `test_helpers_1.gd`, `test_helpers_3.gd`, `test_shop.gd`, `test_camera.gd`, `test_second_stop.gd`, `test_speed.gd`) | Criterion 2, unit side. Move `_shop_open` (and `_shop_close` if added), `_go_second_stop` with `_portrait` (`test_camera.gd:25`) and `_vp` (`:62`), and a `_wait_cranking(c)` beside `_to_cranking`, each to the target file the inventory gives (after its dependencies, before its callers). Delete them from their old files, with identical signatures so callers don't change. Add a `_screen_size()` helper reading `ProjectSettings` `display/window/size/viewport_width`/`_height` (the `TEST_RULES` wording). | Quinn | Rex: `unit --only <every test calling a moved helper> --time-scale 6` |
| B2 | `game/tests/flow.gd` | Criterion 2, windowed side. Add `static func until(tree, cond, timeout)` (copy `play_loop.gd:85`, keeping its timeout: L61), plus any windowed second-stop or crank step the inventory lists. Header `:1-3` names them. | Quinn | Rex: `start --refresh` (parse), then `play --time-scale 6` |
| C1-C4 | caller files, split into 4 disjoint groups by A1's inventory. Every file with any inventoried copy (size literals included) is in exactly one group, listed by name. Suggested: C1 shop callers `test_habitat`, `test_confetti`, `test_victory`, `test_shop_zoom`, `test_ui_press`; C2 second-stop callers (the inventory names them, e.g. `test_carried_c`, `test_dev`, `test_fork_return`, `test_helpers_4`); C3 CRANKING callers `test_centrifuge`, `test_zoom`, `test_zoom2`, `test_crank_pause`; C4 windowed scripts `play_loop`, `lid_shots`, `r4_measure`, `round6_shots`. `ui_compare_shots.gd` is "keep": `ui_shots.py` copies it into older checkouts, whose `flow.gd` lacks any new helper. | Criterion 3. Replace each inventoried copy with the helper call. Size literals become `_screen_size()` / ProjectSettings. Keep every `ck`/`eq` line. A file with copies of several flows goes to one group, which migrates all of them. | 4 Quinn subagents, in parallel | Rex: `unit --only <the group's tests> --time-scale 6` (C4: its suites by name) |
| D1 | `_tools/test_lint.py` (new) | Criterion 7. Skips `#`/`##` comment text and string literals in `ck`/`eq` messages. Allow-list as a dict `{path: reason}`. Exit 1 with `file:line` per hit. Stdlib, `python -I`. | general-purpose subagent | `python -I _tools/test_test_lint.py` |
| D2 | `_tools/test_test_lint.py` (new) | Tests for D1 (see Proof). Copy the shape of `_tools/test_test_registry.py`. | general-purpose subagent | same |
| E1 | `_meta/learnings/L39-*.md` (status + one line), `_meta/learnings/_index.md` (L39 line), `_meta/memory/future-tbd.md` item 12, `game/tests/test_base.gd:6-21` (one rule line), `_tools/CONTEXT.md` (one row), `.githooks/pre-commit` (only if question 2 = gate) | Criterion 8, and 7's gate. Edit only these lines. | general-purpose subagent (Haiku) for docs; the lead for the hook | `python -I _tools/links.py`, `python -I _tools/consistency.py` |

Pitfalls:
- **Chain order, both ways.** Moving a helper earlier than something it calls breaks the parse. Moving it later than a caller breaks the parse too. Either way the whole unit run prints nothing (test_base header: "a compile error ... prints nothing"). B1 follows the inventory's dependency column, and Rex runs `start --refresh` right after B1, before any unit run.
- **Duplicate names.** GDScript refuses a func that a parent already defines with a different signature. B1 deletes the old definition in the same edit as the move.
- **Layout-dependent shop.** `test_shop.gd:42` handles both `shop_layout` values. The moved helper keeps that, because L16's mutation passed on exactly this kind of difference.
- **Windowed vs unit.** The windowed suites extend `SceneTree`, not the chain, so they can't call `_shop_open`. They use `flow.gd` only.
- Quinn writes; Rex runs ([[rex-runs-scripts]]). Quinn's brief forbids running Godot himself.

## Checkpoints

1. **Inventory and baseline** (A1 and A2 in parallel). Check: the inventory exists, the names file is saved, and A2's counts are noted. Then ask the designer open questions 1, 2 and 4 with the inventory's counts. Commit the two draft files.
2. **Helpers in place** (B1 and B2 in parallel; D1 and D2 in parallel with them, on disjoint files). Check:
   - Rex `start --refresh`, then `unit --shards 4 --time-scale 6` and `play --time-scale 6`, with the same counts as A2.
   - `python -I _tools/test_registry.py` and `python -I _tools/test_test_lint.py` pass.
   Commit `tests: shared flow helpers in test_helpers_1.gd and flow.gd (L39)`.
3. **Callers migrated** (C1-C4 in parallel; each owns its group's files only). Check:
   - Rex `all --time-scale 6 --shards 4` and the x1 list, with the same counts as A2.
   - The names diff against `test-names-before.txt` is empty.
   - Rex `mutate.py --tests <every touched test name> --budget 600`: same verdicts as the last recorded run of those mutations.
   - `python -I _tools/test_lint.py` passes with the allow-list.
   Commit (one commit per group is fine if checked together).
4. **Docs and gate** (E1). Check: `links.py`, `consistency.py`, and the pre-commit gate run on a staged no-op. Commit.

## How to run it

- **Before anything:** no goal run is live (`_meta/usage/goal-run.lock` absent, or its pid dead), and no spec run is in progress. Goal runs brief Quinn to edit `game/tests/`, and two writers on the test files is the L12 failure. `git status` is clean.
- The lead (main session) reads the whole plan and writes no code.
- At each checkpoint, launch every parallel task as a subagent in one message. Each brief names its task, its files only (C-group briefs paste only that group's inventory rows), the quality bar ([[edit-lines-only]]: change only the needed lines, never a whole-file rewrite), a reply of at most 150 words with the files changed and the command to prove it, and forbids git and running Godot.
- Every Godot, test and mutation run goes to Rex, one command per call, with `--time-scale 6`, and `--shards 4` on full unit runs ([[test-speed-fixes]]). After a hand fix, Rex runs only `start` + `unit --only <names> --time-scale 6`.
- A group that comes back red: diagnose first (is it the helper, the caller, or a test that copied a stale flow?), and give one cause per brief. No third blind round ([[diagnose-before-third-round]]).
- Only the lead runs the checks, commits and updates **Progress**. Commits go on `main` ([[one-folder-rule]]), through the pre-commit gate, never `--no-verify`. Stage by path.
- Anything unplanned is written into this plan before anyone builds it. Something that breaks gets an L-number record.
- If the context is half full after a checkpoint, write the next one into **Progress** and stop for a fresh session (2 and 3 are the likely split).
- After the last checkpoint: the lead rewrites `_meta/memory/session-handoff.md` (NEXT and Still open), commits it, and tells the designer to `/clear`.

## Proof

| # | Test | Breaking edit that must make it fail |
|---|---|---|
| 2, 6 | Rex `unit --only <all callers of _shop_open>` | in `_shop_open` (its new file), return before opening: every migrated shop caller fails (count = the inventory's caller count; fewer means a copy was missed) |
| 2, 6 | Rex `unit --only <all callers of _go_second_stop>` | `_go_second_stop` returns `{}` at once: every caller fails |
| 2, 6 | Rex `unit --only <all callers of _wait_cranking/_to_cranking>` | skip `_land_lid` in `_to_cranking`: the CRANKING callers fail |
| 2, 6 | Rex `play --time-scale 6` | `flow.until` returns false at once: the play suite fails |
| 4 | names diff + `test_registry.py` | delete one name from `run_tests.gd`'s list: `test_registry.py` fails |
| 5 | Rex `mutate.py --tests <touched>` | (evidence: verdicts equal the last run) |
| 7 | `test_test_lint.py`: `test_literal_size_in_code_fails`, `test_size_in_a_comment_passes`, `test_allow_listed_file_passes`, `test_cell_index_literal_fails` | drop the comment skip: the comment test fails; empty the allow-list: the allow-list test fails |

- **Whole build:** Rex `all --time-scale 6 --shards 4` plus the x1 list. `python -I _tools/py_tests.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`.
- **At the end:** apply each breaking edit (one per Rex run), confirm the failures and their count, then revert it with the exact inverse Edit (never `git checkout` or a reset).
- Before each commit, read the actual diffs. Check that no `ck`/`eq` line was removed: `git diff -U0 game/tests | grep '^-.*\b\(ck\|eq\)('` must list only lines re-added unchanged. Never accept a group on Quinn's report ([[fix-needs-commit]], [[no-hand-marked-done]]).
- **Real entry point:** the next goal run's `--impact GOAL` (`_tools/goal_agent.py`) lists fewer, helper-level tests for a second-stop or shop item. Check with `python -I _tools/goal_agent.py 0.2-first-automation.md --impact C9` before and after (the L39 example), and note both lists in **Progress**.

## Plan review (12/8, fresh subagent)

Five findings, all written into the plan above:
- `_go_second_stop` depends on helpers later in the chain, so targets come from the inventory's dependency column (criterion 2, B1, Pitfalls).
- `ui_compare_shots.gd` is kept, because older checkouts need it unchanged.
- Every file belongs to exactly one C group.
- Line refs fixed: `:25`, `:41`, `pre-commit:18-21`.
- The `flow.until` breaking edit now returns false.

## Progress

