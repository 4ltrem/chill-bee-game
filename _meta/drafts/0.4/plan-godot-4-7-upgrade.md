---
author: orchestrator
type: plan
status: draft
description: Move the game and every Godot-running script from Godot 4.2.1 to 4.7.2 on a branch, proving tests, shots and the web build match before main takes it (future-tbd item 10)
---

# Plan: Godot 4.2.1 -> 4.7.2 upgrade

Written overnight 12/8 from `_meta/memory/future-tbd.md` item 10 (the 11/17 assessment, which was never re-checked) without running Godot. Every engine behaviour below marked *(assessment)* is a claim to prove in the run, not a fact.

## Goal and done

As the designer, I want the game and the workspace scripts on Godot 4.7.2, so that 0.4 builds on a current engine (4.3+ flags such as `--import`, fixes for crashes like L71) without losing a green suite, the look of any screen, or the itch web build.

The upgrade is one-way *(assessment)*: 4.7.2 rewrites `project.godot`, every `.tscn`/`.tres`, and adds `.uid` sidecars, and 4.2.1 can't reopen the result. So main takes it only after every check below has passed on the branch.

Acceptance criteria:
1. **Installed side by side.** The designer has unpacked 4.7.2 (console exe plus the 4.7.2 export templates) and set the `GODOT` env var to it for the session, in the terminal that starts Claude Code (never a `VAR=` prefix on a command, L36). `python -I _tools/godot_path.py` then prints that path with `(found)`. 4.2.1 stays where it is, so the tag `0.3.5` can still be rebuilt.
2. **Baseline on 4.2.1 first, same commit.** Before any conversion, a full checkpoint on 4.2.1 at the branch point is on file: `godot_run.py all --time-scale 6 --shards 4` counts, `ui_shots.py` shots, `godot_run.py style` shots and a Windows + Web build. These are the "old" side of every comparison (the 0.3.5 shots are not in git, so they can't serve).
3. **Format-only commit.** The first commit on the branch holds only what the 4.7.2 editor rewrote, with no hand edit. A headless open may only add `.uid` files and leave the scenes unsaved, so the designer opens the project in the 4.7.2 editor once and runs its project-files upgrade command if the editor offers one (otherwise the scenes are rewritten as they are next saved, and the commit says so). Its message names the counts of what actually changed: `.tscn`, `.tres`, `.uid` added, `project.godot`.
4. **Same tests green.** On 4.7.2, `start` has 0 errors, and `unit`, `play`, `measure`, `snapshot`, `ui` and `touch` pass the same test counts as the baseline (12/6: unit 413, play 252, measure 19, snapshot 12, ui 13, touch 4; use criterion 2's numbers). Any test that fails is diagnosed as engine change, stale test or game bug before anything is edited, and each fix is its own commit.
5. **Same look.** `shot_diff.py` on the ui and style shots, old vs new, lists every frame above its limit, and the designer has looked at the contact sheets side by side. `scripts/ui_bounds_overlay.gd` lines are checked by eye, as the assessment warned.
6. **Builds.** `build.py <ver> --smoke` exports Windows and Web on 4.7.2, and the designer has loaded the web build through `build.py <ver> --serve 8060` in a real browser and played one harvest. The Web preset's thread setting is recorded (single-threaded *(assessment)*), and the itch "SharedArrayBuffer" option is set to match.
7. **Workarounds re-proven, one by one.** Each 4.2.1 workaround is kept, changed or removed on evidence from a real 4.7.2 run:
   - `_tools/godot_run.py:80-87` engine noise filter: the dummy-renderer lines only. The MusicPlayer warning line (`:86`, 0.3.4 item 6) is not engine noise and stays.
   - `_tools/godot_run.py:205` and `:554`: `start` accepting exit 1.
   - `_tools/build.py:9-10` and `:59-64`: the exit-139 export retry.
   - `_tools/model_snap.py:13` and `:186`: the `--editor --quit-after 1500` import pass. Use `--import` if `godot --help` lists it (L58 rule: check flags against `--help`).
   - `_tools/godot_run.py:532` `refresh()`: the same question.
   - L71's rule (no Dictionary default argument, no `merged()`), kept or retired on a probe run.
8. **Paths and docs.** `_tools/godot_path.py:4,14-15` finds 4.7.2 by default (the `GODOT` env var keeps working). `.gitignore:21` covers the new unpack folder. Docs naming 4.2.1 say 4.7.2: `game/CONTEXT.md:3`, `PIPELINE.md:31`, `game/tests/render.gd:4`, and the comments at `game/scripts/honeycomb.gd:370` and `game/scripts/juice.gd:74`. Old specs that name 4.2.1 (`game/specs/prototype-0.md:244`) are history and stay as they are. `python -I _tools/consistency.py` and `links.py` pass.
9. **Recorded.** A learnings record (L72 or the next free number) lists what changed and what was retired. future-tbd item 10 is marked BUILT with the merge commit, and the L71 and L58 records get one line each saying what 4.7.2 changed.

Note on the assessment's file list: since L37 (`8011388`), every script reaches Godot through `_tools/godot_path.py`. The exe path is no longer hard-coded in `godot_run.py`, `build.py`, `model_shots.py`, `pick_match.py`, `style_loop.py`, `.claude/settings.json` or `builder.md`; they all import `GODOT` from it or call it. Only `godot_path.py` and the doc lines in criterion 8 name 4.2.1.

### Open questions (for the designer, in AskUserQuestion, before the run)

1. **Biggest: where does the trial live, and does game work stop meanwhile?** The conversion rewrites all 155 scenes. Any `game/` commit on main during the trial must be converted again, or it conflicts with the format-only commit. Options:
   - (a) A branch in the main folder ([[one-folder-rule]]). No other game work until it merges or is dropped. Switching back to main needs a 4.2.1 `start --refresh`, since `game/.godot/` is shared and gitignored.
   - (b) A worktree, so 0.4 work goes on in main. The worktree reaches Godot through the `GODOT` env var, never a junction (L45). Its merge redoes step 2 on top of whatever main added.

   Before this was asked, the memory said "on a branch", and the one-folder rule says "worktree only for parallel work".
2. Is Android export in scope now? The preset exists (`game/export_presets.cfg:1-24`), but no build has used it. 4.7.2 needs its own SDK/JDK versions *(assessment: unverified)*. Leaving it out keeps this plan to Windows + Web.
3. Should the upgrade run before or after the 0.3.6 spec run (the handoff's NEXT)? This plan assumes after: no goal run live, everything committed.
4. Version label: does the merged upgrade ship as its own version (e.g. 0.4.0 with no feature), or ride with the next spec? Per [[itch-upload-rule]], itch gets it only at a milestone number.

## Read first

- `_meta/memory/future-tbd.md:49-60`: the assessment and the six-step procedure this plan follows.
- `_tools/godot_path.py:1-21`: the single source of the exe path. `LOCAL`/`DESKTOP` name 4.2.1.
- `_tools/godot_run.py`:
  - `:61-77`: the suites.
  - `:80-93`: `NOISE`, `EXIT_LEAK`, `AUDIO_LEAK`.
  - `:148`: the command.
  - `:205`: the start exit-1 rule.
  - `:531-533`: `refresh()`.
  - `:554`: the start render note.
- `_tools/build.py`: `:1-17` (steps), `:55-66` (export loop with the retry), `:93-110` (smoke, shell check). `game/export_presets.cfg:43-80` is the Web preset (custom shell `res://web/shell.html`, PWA off). It has no `variant/thread_support` key yet; 4.3+ adds one *(assessment)*.
- `_tools/model_snap.py:11-13,180-192`: the import pass and its `.import` check.
- `_tools/ui_shots.py:1-25`: LABEL=WORKTREE shooting. `_tools/shot_diff.py` (CONTEXT row 31): mean pixel difference per PNG, `--limit`.
- `_tools/goal_agent.py:1268,1692,2425` and `_tools/godot_run.py:364-370`: these already skip `.uid` and `.import` files. Confirm nothing else (status.py, contract_check.py, test_registry.py) trips over the new `.uid` files: Grep `_tools/` for `rglob(` / `glob(` on `game/`.
- `game/.gitignore` (`.godot/` ignored) and `.gitattributes` (`*.tscn`/`*.tres` eol=lf). The `.uid` files need no rule, but check that the format commit has no CRLF churn.
- Learnings:
  - L37: path per machine.
  - L38: a first render fails with no import cache, so run `start --refresh` first on each machine.
  - L45: never a junction to Godot in a worktree.
  - L48: stale class cache, so refresh.
  - L58: flags differ, so check `--help`.
  - L71: the 4.2.1 crash rule.
  - L17, [[test-speed-fixes]]: `--time-scale 6`, shards 4.
- `.claude/agents/script-runner.md:13-19`: what Rex may run. He never runs Godot directly, so the `--help` check in task B1 goes through `godot_path.py --help`, which forwards its arguments.
- [[itch-upload-rule]], [[one-folder-rule]], [[rex-runs-scripts]], [[look-before-done]].

## Tasks

| Task | File(s) | Change | Owner | Proves it |
|---|---|---|---|---|
| A0 | none (designer) | Unpack 4.7.2-stable win64 (console exe) beside 4.2.1, and install its export templates through the editor (Manager > Export Templates). Baseline (A1) runs first with `GODOT` unset (4.2.1); after A1, set `GODOT` to the 4.7.2 console exe in the terminal and restart Claude Code. | the designer | `python -I _tools/godot_path.py` prints the 4.7.2 path `(found)` |
| A1 | none (runs only) | Baseline on 4.2.1 at the branch point (criterion 2). In order: `godot_run.py start --refresh`, `all --time-scale 6 --shards 4`, `ui_shots.py base-421=.`, `godot_run.py style --time-scale 6`, `build.py 0.3.5 --no-zip`. `build.py` takes only `N.N.N` (`_tools/build.py:39`) and writes the version into `project.godot` (`:143`): use the version already there so the tree stays clean, and the lead checks `git status` is clean before A2. Note every count and folder in **Progress**. | Rex | counts in Rex's reply |
| A2 | `game/**` (editor rewrite only) | The designer opens `game/` in the 4.7.2 editor (criterion 3), lets it import, runs the upgrade command if offered, and closes it. Then Rex: `godot_run.py start --refresh`. The lead commits what changed, alone, with no edits: `godot 4.7.2: format-only rewrite (N tscn, M tres, K uid)`. Rex never runs this step: `godot_path.py` is not on his list (`script-runner.md:13`), and the step writes files. | the designer, then Rex; lead commits | `git diff --stat HEAD~1` shows only engine-written files. Read 3 `.tscn` diffs by eye: no node or value change beyond format/uid. |
| B1 | none (runs only) | 4.7.2 suites: `start`, `unit --shards 4 --time-scale 6`, then `all --time-scale 6 --shards 4`, plus the x1 list if non-empty. The designer runs `python -I _tools/godot_path.py --help` once and the lead saves its output to `_meta/drafts/0.4/godot-472-help.txt`. | Rex (suites), the designer (`--help`) | counts vs A1 |
| B2 | none (runs only) | Shots on 4.7.2: `ui_shots.py new-472=.` and `godot_run.py style --time-scale 6`, then `shot_diff.py <A1 folder> <B2 folder> --limit 2` for each pair, and `contact_sheet.py` for both. | Rex | the shot_diff table |
| B3 | none (runs only) | `build.py 0.3.5 --smoke`, then `build.py 0.3.5 --serve 8060` (same version as `project.godot`, so the tree stays clean) for the designer's real-browser check. | Rex, then the designer | build lines + the designer's word |
| C1 | test or game files named by B1's failures | Only if B1 is red. Diagnose each failure first ([[diagnose-before-third-round]]): engine change, stale test or game bug. The owner fixes it (Quinn: tests; Patricia: scripts; Bob: scenes). Brief one failure group per agent; no file is owned by two agents. | per failure | `godot_run.py unit --only <names> --time-scale 6` via Rex |
| D1 | `_tools/godot_run.py` | Criterion 7, noise and start-exit rows. Remove a `NOISE` line or the exit-1 rule only if B1's logs show it never fires on 4.7.2. Keep `AUDIO_LEAK` unless the leak is gone in 3 of 3 starts. Update the 4.2.1 comments at `:80`, `:205` and `:554`. | general-purpose subagent | `python -I _tools/test_generate.py` (holds the `summarise` tests, e.g. `:862`), then Rex `start` ×3 |
| D2 | `_tools/build.py` | Criterion 7, the retry: keep it (cheap) but reword `:9-10` to what 4.7.2 showed in B3. | general-purpose subagent | `python -I _tools/build.py --help` runs. B3's log decides the wording. |
| D3 | `_tools/model_snap.py` | Criterion 7, the import pass: switch to `--import` if `godot-472-help.txt` lists it, and keep the `.import` check at `:189-191`. Update `:13`. | general-purpose subagent | Rex: `model_snap.py` on one recipe row writes its PNG and `.import` |
| D4 | `_tools/godot_path.py`, `.gitignore` | Criterion 8: `LOCAL`/`DESKTOP` point at the 4.7.2 names. Keep a `GODOT_OLD` fallback? No: the `GODOT` env var already serves a 4.2.1 rebuild of 0.3.5. Docstring line 4. | general-purpose subagent | `python -I _tools/godot_path.py` prints the 4.7.2 path with no env var |
| D5 | `game/CONTEXT.md`, `PIPELINE.md`, `game/tests/render.gd`, `game/scripts/honeycomb.gd`, `game/scripts/juice.gd`, `_tools/CONTEXT.md` (row 35 only if wording names a version) | Criterion 8: version text and comments only. No code change in the two scripts. | general-purpose subagent (Haiku is enough) | `python -I _tools/consistency.py`, `python -I _tools/links.py` |
| D6 | `_meta/learnings/L72-*.md`, `_meta/learnings/_index.md`, `L58-*.md`, `L71-*.md` (one line each), `_meta/memory/future-tbd.md` item 10 | Criterion 9 | general-purpose subagent (Haiku) | `python -I _tools/links.py` |

Parallel: A0 → A1 → A2 are strictly in order (each needs the one before). B1, B2 and B3 are all Rex, so they run one after another (parallel Godot runs fight over the window, `script-runner.md:14`). C1 waits for B1. D1-D5 run in parallel (one file set each) once B1-B3 have given their evidence. D6 runs last.

## Checkpoints

1. **Installed and baselined** (A0, A1). Check: `godot_path.py` `(found)` under `GODOT`, and A1's counts noted. No commit, since nothing changed. Write the counts into **Progress**.
2. **Format-only rewrite** (A2). Check: `start` 0 errors on 4.7.2, and the diff holds only engine-written files. Commit on the branch.
3. **Green and same look** (B1, B2, C1 if needed). Check: B1 counts equal A1's, shot_diff lists every frame above its limit, and the designer has seen both contact sheets ([[look-before-done]]). One commit per fix group.
4. **Builds** (B3). Check: `build.py --smoke` passes, and the designer has played the web build in a browser. No commit (builds are gitignored); record it in **Progress**.
5. **Scripts and docs** (D1-D6). Check: `python -I _tools/py_tests.py`, `consistency.py` and `links.py` pass, and Rex `start` ×3 plus `unit --shards 4 --time-scale 6` stay green after D1. Commit. Then merge to main per the designer's answer to open question 1, and tag nothing until the designer names the version.

## How to run it

- **Before anything:** no goal run is live (`_meta/usage/goal-run.lock` absent, or its pid dead), and `git status` is clean. A0 is done and the designer has answered the open questions.
- The lead (main session) reads the whole plan and writes no code.
- Every Godot run goes to Rex ([[rex-runs-scripts]]), one command per call, with `--time-scale 6` and `--shards 4` as written ([[test-speed-fixes]]). Rex runs only `python -I` commands, so `GODOT` is never set per command: the designer sets it in the terminal before starting Claude Code (A0), and every run inherits it.
- At each checkpoint, launch every parallel task as a subagent in one message. Each brief names its task, its files only, the quality bar ([[edit-lines-only]]), a reply of at most 150 words with the files changed and the command result, and forbids git.
- Only the lead runs the checks, commits and updates **Progress**. Commits go through the pre-commit gate, never `--no-verify`. Stage by path or glob (`git add game/` for the format commit only).
- Anything unplanned is written into this plan before anyone builds it. An engine change that broke something gets its own L-number record.
- If the context is half full after a checkpoint, write the next checkpoint into **Progress** and stop for a fresh session. Checkpoints 1-2 and 3-5 are natural halves.
- After the last checkpoint, before the final report: the lead rewrites `_meta/memory/session-handoff.md` (NEXT and Still open) itself, commits it, and tells the designer to `/clear`.

## Proof

| # | Test | Breaking edit that must make it fail |
|---|---|---|
| 1 | `python -I _tools/godot_path.py` (with `GODOT` set in the terminal, then unset after D4) prints the 4.7.2 path `(found)` | point `LOCAL` at a missing folder: prints `(MISSING)` |
| 3 | `git show --stat` of the format commit lists only `.tscn`/`.tres`/`.uid`/`project.godot`/`.import` | (by review: a hand-edited value in the diff fails the check) |
| 4 | B1 counts equal A1's | (evidence, not a code test) |
| 5 | `shot_diff.py` old vs new | copy one old shot over its new one: that frame drops to 0 difference, proving the tool compares the right pairs |
| 7a | `test_generate.py` `summarise` tests | after D1, re-add a removed NOISE pattern and the test expecting it to count as an error fails (add that test in D1 if none exists) |
| 7b | `start` on 4.7.2 with exit-1 rule removed | if B1 showed exit 1 on a clean start, removing the rule turns `start` FAIL. That is why the rule is kept |
| 7c | model_snap one row writes PNG + `.import` | revert D3's flag to `--quit-after` without `--editor`: the import check at `:189` fails |
| 8 | `consistency.py`, `links.py` | leave `game/CONTEXT.md:3` at "4.2.1" while `godot_path.py` says 4.7.2 (consistency checks generated sections only; if it doesn't catch this, say so in L72 as an open gap) |

- **Whole build:** `python -I _tools/py_tests.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`, then Rex: `all --time-scale 6 --shards 4` and `build.py <ver> --smoke`.
- **At the end:** apply each code breaking edit (1, 7a, 7c), confirm the failure, then revert it with the exact inverse Edit (never `git checkout` or a reset).
- Before each commit, read the actual diff, not the reports ([[fix-needs-commit]]).
- **Real entry point:** the designer's own `python -I _tools/godot_run.py start` and `build.py <ver> --serve 8060` on both machines (desktop and laptop). L37 and L38 showed that the second machine breaks separately.

## Plan review (12/8, fresh subagent)

Six findings, all written into the plan above:
- `build.py` takes `N.N.N` only and writes `project.godot` (A1, B3).
- Rex can't run `godot_path.py`, so A2 and `--help` go to the designer.
- A headless open may not rewrite the scenes (criterion 3).
- The MusicPlayer NOISE line is not engine noise (criterion 7).
- `prototype-0.md` stays as history.
- `GODOT` is set in the terminal, never as a command prefix.

## Progress

