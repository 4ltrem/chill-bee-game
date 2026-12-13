---
author: orchestrator
type: plan
status: draft
description: "Upgrade the project, runners and web export from Godot 4.2.1 to 4.7.2, at test and look parity, with Web Sample audio for play-test row 19 (iOS Safari silent)"
---

# Plan: Godot 4.2.1 -> 4.7.2 upgrade

Planned 2026-12-12 (designer picked it via /next: "Godot 4.7.2 plan now"). Backlog item: `_meta/memory/future-tbd.md` item 10 (assessment and procedure, 2026-11-17). Run it in a fresh session after the weekly reset (Sat 08:59 Toronto, `_tools/budget_guard.py:34`).

## Goal and done

As the designer, I want the game, its test/build/shot runners and the web export on Godot 4.7.2, with nothing that worked on 4.2.1 lost, so that iOS Safari plays sound (play-test row 19) and later work is no longer bound by 4.2.1's crashes (L58, L71).

Acceptance criteria:

1. `python -I _tools/godot_path.py --version` prints `4.7.2.stable...`; the `GODOT` env override still wins; the 4.2.1 folder is a fallback only.
2. The format-only rewrite (project.godot `config/features` "4.7", `.uid` sidecars, `.tscn/.tres/.import` format lines) is one commit with no `.gd` logic change in it.
3. Test parity: `godot_run.py all --time-scale 6 --shards 4` on 4.7.2 has the same pass count as the 4.2.1 baseline (checkpoint 0), and the former X1 names pass at x1; any new red is explained in **Progress** and owned.
4. Mutation parity: `mutate.py` caught count on 4.7.2 >= the 4.2.1 baseline (the 68 known stale finds stay as they are; not this plan's job).
5. Look parity: `ui_shots.py` gives 14/14 on 4.7.2, and each shot is compared with its 4.2.1 baseline by eye ([[look-before-done]]); every visible difference goes to the designer.
6. Web: `build.py <v> --targets web --smoke` passes on 4.7.2 templates; the project sets Web audio to Sample playback; the designer hears sound on the iPhone (row 19 closed, silent switch ruled out).
7. The 4.2.1 workarounds in the runners (start exit-1 rule `godot_run.py:205,554`, NOISE filter `:80-86`, exit-leak race `:87-93`, build exit-139 retry `build.py:9`) are each kept or removed on evidence from a real 4.7.2 run, cited in **Progress**.
8. No doc names 4.2.1 as current: `PIPELINE.md:31`, `game/CONTEXT.md:3`, `game/tests/render.gd:4`, `_tools/build.py:9`, `_tools/godot_path.py:4`, `_tools/model_snap.py:13`; L71's rule is re-stated for 4.7.2 or retired on evidence; future-tbd item 10 removed. `links.py`, `consistency.py`, `test_generate.py` pass.

Out of scope: Android export (SDK/JDK needs unverified; note what 4.7.2 asks for, change nothing), the Dev panel revamp, the 68 stale mutation finds, any gameplay change.

## Read first

- `_meta/memory/future-tbd.md:49-59`: the assessment, one-way warning (4.2.1 cannot reopen the rewritten project) and the 6-step procedure this plan follows.
- `_meta/drafts/0.3.5/playtest-notes.md:32`: row 19 diagnosis (AudioWorklet on threads silent on iOS; 4.3+ `audio/general/default_playback_type.web`; `export_presets.cfg:64` head_include empty).
- `_tools/godot_path.py` (all 20 lines): the single place every script resolves the binary (L37 fix). Order: `GODOT` env, `LOCAL` (repo folder, gitignored `.gitignore:21`), `DESKTOP`.
- `_tools/godot_run.py:80-93` (NOISE, EXIT_LEAK), `:195-210` (summarise; start exit-1 rule), `:554` (same rule in the report).
- `_tools/build.py:1-20` (docstring: exit-139 retry, `--smoke` COOP/COEP server), `:54` `export()`, `:93` `smoke()`.
- `_tools/model_snap.py:13` and L58 (`_meta/learnings/L58-...md`): 4.2.1 had no `--import`; 4.7.2 does. Check every flag against `godot --help` (L58 rule).
- L71 (`_meta/learnings/L71-godot-421-dictionary-default-arg-crash.md`): Dictionary default arg + `merged()` crash; comments at `game/scripts/juice.gd:74`, `honeycomb.gd:370` are history, leave them.
- L37, L45: the binary path and the worktree junction that emptied the Godot folder (no junctions, no worktree for this plan).
- `_tools/test_generate.py:862` (summarise test feeding "Godot Engine v4.2.1"), `:1153-1191` (godot exe fixtures).
- `game/project.godot:9,17,47-48` (config_version 5, features "4.2", gl_compatibility); `game/export_presets.cfg:45-64` (Web preset).
- `_meta/memory/test-speed-fixes.md`, `rex-runs-scripts.md`, `one-folder-rule.md`, `itch-upload-rule.md`, `look-before-done.md`.

## Tasks

Owners: **D** = designer, **Rex** = script-runner, **GP** = general-purpose subagent (cheap model), **Pat** = Patricia (`game/` files), **Lead** = main session (checks, commits, Progress; no code).

### Checkpoint 0: install and baseline (no code)

- 0a (D): download Godot 4.7.2-stable win64 (console build included) and its export templates from godotengine.org or the godotengine GitHub releases; confirm 4.7.2-stable is the current stable (the assessment was never re-checked). Unpack to `<repo>/Godot_v4.7.2-stable_win64.exe/`. Install templates to `%APPDATA%\Godot\export_templates\4.7.2.stable\` (outside the repo: the designer does it, [[repo-only]]). Keep the 4.2.1 folder.
- 0b (Lead): add `Godot_v4.7.2-stable_win64.exe/` to `.gitignore` under line 21.
- 0c (Rex, on 4.2.1, parallel with 0a): `godot_run.py all --time-scale 6 --shards 4`, the former X1 names at x1 (list in `test-speed-fixes.md`), `mutate.py` full run, `ui_shots.py` into `builds/godot421-baseline/ui/`, `build.py 0.3.6 --targets web --smoke`. Report counts and run folders only.
- 0d (Lead): `git tag pre-godot-4.7` at HEAD (rollback point; tags mark shipped states).
- Check: counts and run folders written into **Progress**; `ls Godot_v4.7.2-stable_win64.exe/` shows the console exe.

### Checkpoint 1: binary resolution (parallel: 1a only)

- 1a (GP): `_tools/godot_path.py`: add a pure `resolve(env, local_list, desktop, isfile)` function that `GODOT` is computed from (review R4: today `GODOT` is fixed at import from constants, so the order test has nothing to call); `LOCAL` prefers `Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe`, then the 4.2.1 local folder; `DESKTOP` unchanged; docstring names 4.7.2. Add a test class in `_tools/test_generate.py` (copy the fixture style at `:1153-1170`) proving the order: env > 4.7.2 > 4.2.1 > desktop. Pitfall: keep `GODOT` as the first choice (Rex and agents rely on it); do not touch `.claude/settings.json` (no path there since L37).
- Check: `python -I _tools/godot_path.py --version` prints 4.7.2; `python -I _tools/test_generate.py` passes.

### Checkpoint 2: format-only rewrite (sequential)

- 2a (Rex): `python -I _tools/godot_path.py --headless --path game --import` (4.7.2 has `--import`; confirm in `--help` first, L58), then once with `--editor --quit-after 1500` so the editor rewrites project.godot.
- 2b (Lead): read `git status` / `git diff --stat`: expect project.godot, `.uid` sidecars, `.tscn/.tres` headers, `.import` files only. Any `.gd` body change = stop and ask. `*.translation` files are regenerated by the import and ignored (`game/.gitignore:4`), never committed (review R5). Commit alone: "Godot 4.7.2 format-only rewrite". `.godot/` stays ignored; `.uid` files are committed.
- Check: Rex `godot_run.py start` PASS or an exit-code finding recorded for CP3.

### Checkpoint 3: runners and test parity (3a then 3b/3c parallel)

- 3a (Rex): on 4.7.2, `godot_run.py start --verbose` three times (exit code of a clean start, which NOISE/leak lines still print); `godot_run.py all --time-scale 6 --shards 4`; former X1 names at x1; `mutate.py` full.
- 3b (GP): `_tools/godot_run.py` only the lines the evidence demands: drop or keep the exit-1 rule (`:205`, `:554`), the NOISE patterns (`:80-86`), the exit-leak race (`:87-93`); comments become version-neutral or name 4.7.2. Update `test_generate.py:862`'s banner. Pitfall: removing a rule with no 4.7.2 evidence (each change cites its run folder).
- 3c (Pat, only if 3a has reds that are engine behaviour): fix in `game/scripts/` with the smallest change; Quinn's tests are not edited to pass ([[no-hand-marked-done]]). More than 5 reds or any crash at start = designer stop before fixing (bisect per L71 first).
- Check: Rex reruns `start` + `unit --only <the changed tests> --time-scale 6`, then the full sharded run once: pass count = baseline; mutate caught >= baseline; `test_generate.py` passes.

### Checkpoint 4: web export and audio (4a and 4b parallel)

- 4a (Pat): `game/project.godot` has no `[audio]` section today: add `[audio]` with `general/default_playback_type.web=1` (Sample), then confirm the key/value in the 4.7.2 editor's Project Settings and write it into Progress (review R1). `game/export_presets.cfg` Web preset (`:45-75`): add `variant/thread_support=false` if CP2 did not (only `variant/extensions_support` exists today); no `html/` key needs renaming. Leave Android untouched.
- 4b (GP): `_tools/build.py`: the exit-139 retry kept or removed on 0c/4c evidence; the `--smoke` COOP/COEP headers stay (harmless single-threaded) unless the smoke shows a problem; docstring version. Add a `test_generate.py` check that `project.godot` has the Web Sample playback key (breaking-edit target for criterion 6).
- 4c (Rex): `build.py 0.3.7 --targets web --smoke` on 4.7.2.
- Check: smoke PASS; `test_generate.py` passes. **Designer stop:** row 19 needs an iPhone, which needs a hosted build. The itch rule ([[itch-upload-rule]]) allows itch only at a new milestone number or an assignment demo: ask in AskUserQuestion whether this is 0.4.0 (upload), or the designer tests another way (local network serve). The designer reports sound on/off with the silent switch off.

### Checkpoint 5: look parity (sequential)

- 5a (Rex): `ui_shots.py` into `builds/godot472/ui/` (shot flags as in [[ui-vote-shots]] only if the baseline used them; match 0c's command exactly).
- 5b (Lead): open each 4.7.2 shot next to its baseline; list differences (lighting, font hinting, `scripts/ui_bounds_overlay.gd` lines). None = done. Any = AskUserQuestion with the two paths per pair; not a Design Votes round (it is not an A/B choice).
- Check: 14/14 shots and the comparison list in Progress.

### Checkpoint 6: docs and close (6a, 6b parallel)

- 6a (GP): version lines in `PIPELINE.md:31`, `game/CONTEXT.md:3`, `game/tests/render.gd:4`, `_tools/model_snap.py:13` (now `--import` exists; change the import pass to it only if Rex confirms it, else just the comment), `_tools/CONTEXT.md` if it names a version.
- 6b (Lead): L71 status line re-stated from CP3 evidence (keep the rule unless a 4.7.2 run proves `merged()` + Dictionary default safe); remove future-tbd item 10 and its MEMORY.md mention; a new L-record for anything that broke during the run.
- Check: `python -I _tools/links.py`, `python -I _tools/consistency.py`, `python -I _tools/test_generate.py` all pass; Grep `4\.2\.1` outside history (`_meta/sessions`, `_meta/learnings`, `gdd-review*`, `reports/`, `_meta/drafts`) finds only the fallback in `godot_path.py`, `.gitignore:21` and the L71/juice/honeycomb history comments.

## Checkpoints

| # | Done when | Check |
|---|---|---|
| 0 | 4.7.2 unpacked, templates in, 4.2.1 baseline recorded, tag set | Progress has counts + run folders |
| 1 | binary resolves to 4.7.2 | `godot_path.py --version`; `test_generate.py` |
| 2 | format rewrite committed alone | diff review; Rex `start` |
| 3 | runners re-tuned, test + mutation parity | Rex full sharded run + mutate vs baseline |
| 4 | web export on 4.7.2 with Sample audio | Rex `build.py --smoke`; designer iPhone stop |
| 5 | look parity | 14/14 shots, pairwise comparison |
| 6 | docs and records current | links, consistency, test_generate, version grep |

Built one at a time: check, commit, write result and evidence into **Progress**, then the next.

## How to run it

- Step 0 of the fresh session: give this file's path to a fresh general-purpose subagent to answer: does it serve the goal, is it complete, is it safe, can it be built right the first time. Write its findings into this plan before CP0 (the planning session skipped this: week usage was 96%, agents blocked by `budget_guard.py`).
- Review done 12/12 (Sonnet subagent), findings folded in as R1-R8: R1 exact `[audio]` edit (4a); R2 the 4.2.1 folder stays until CP6 closes; after a `git revert` of CP2, delete `game/.godot/` so the 4.2.1 import cache rebuilds; R3 0b was already done (7acc6f2); R4 `resolve()` in godot_path (1a); `DESKTOP` stays a 4.2.1 fallback on the other machine (the desktop gets its own 4.7.2 via `GODOT`); R5 `.translation` (2b); R6 3a also checks on 4.7.2: `--headless --quit-after`, `--fixed-fps`/time-scale timing (`godot_run.py:150-168`), `--import` vs `--editor --quit-after 1500` (L58, `godot_run.py:532`), the Web template path and `--export-release` (`build.py:60`), new GDScript warnings that turn into reds; R7 the tag was set before the baseline (7acc6f2); `build.py` writes `config/version` itself (`build.py:42`), so 0.3.7 needs no hand bump; R8 6a also greps `_tools/CONTEXT.md` and `.claude/agents/builder.md`.
- The lead reads the whole plan and writes no code (CP0b `.gitignore` and CP6b records are the lead's admin edits).
- At each checkpoint, launch every parallel task as a subagent in one message. Each brief names its task, its files only, the quality bar ([[edit-lines-only]]: change only the needed lines), a reply of at most 150 words with the files changed and the command result, and forbids git.
- Only the lead runs the check, commits and updates **Progress**. Commits go on `main` ([[one-folder-rule]]; rollback = the `pre-godot-4.7` tag and `git revert`, never a reset), through the pre-commit gate, never `--no-verify`; stage by path or glob.
- Godot test, build, mutation and shot runs go to Rex ([[rex-runs-scripts]]) with `--time-scale 6` ([[test-speed-fixes]]); tooling tests (`test_generate.py`, `test_goal_agent.py`, `links.py`, `consistency.py`) the lead runs by path with `python -I`, never inline Python ([[no-inline-python]]).
- Designer stops (download/templates CP0, iPhone CP4, any shot difference CP5, >5 reds CP3) go in AskUserQuestion.
- Anything unplanned is written into the plan before anyone builds it. Something that broke gets an L-number record in `_meta/learnings/` (see its `CONTEXT.md`).
- If the context is half full after a checkpoint, write the next checkpoint into **Progress** and stop for a fresh session.
- After the last checkpoint, before the final report: the lead rewrites `_meta/memory/session-handoff.md` (NEXT and Still open) itself, commits it, and ends the report by telling the designer to `/clear`.

## Proof

| Criterion | Test | Breaking edit (must make it fail) |
|---|---|---|
| 1 | `test_generate.py` order test; `godot_path.py --version` | swap the 4.7.2 and 4.2.1 entries in `LOCAL` |
| 2 | CP2 diff review: no `.gd` body lines | (manual check; no breaking edit) |
| 3 | Rex full sharded run vs baseline | in `godot_run.py`, restore a removed workaround's opposite (e.g. treat exit 1 as FAIL if it was kept): `start` must FAIL |
| 4 | Rex mutate vs baseline | (the mutation suite is its own proof) |
| 5 | 14/14 shots + pairwise list | (manual) |
| 6 | `test_generate.py` Web Sample check; smoke | delete the `default_playback_type.web` line in project.godot: the check fails |
| 7 | each workaround decision cites a run folder | (evidence review) |
| 8 | links, consistency, version Grep | put "Godot 4.2.1" back in `game/CONTEXT.md:3`: the Grep lists it |

- Whole build: `python -I _tools/test_generate.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`; Rex `godot_run.py all --time-scale 6 --shards 4`, `mutate.py`, `ui_shots.py`, `build.py 0.3.7 --targets web --smoke`.
- At the end: apply each breaking edit, confirm the failure, then revert it with the exact inverse Edit (never `git checkout` or a reset).
- Before each commit, check the actual files, not the subagents' reports ([[fix-needs-commit]]).
- Finally, use it through the real entry points: Rex runs `godot_run.py start` and `unit` the normal way, Bob's render command `python -I _tools/godot_path.py --path game --script res://tests/render.gd -- ...` produces one shot, and the designer opens the game in the 4.7.2 editor once.

## Progress

- 12/12 ~02:00, CP0 (partial; plan run started by the designer): 0b and 0d done in 7acc6f2 (`.gitignore:22`, tag `pre-godot-4.7`). Review R1-R8 folded in (6486e01). Rex 0c on 4.2.1: `all --time-scale 6 --shards 4` unit 427/428 (`t_crate_fulls_fly_to_truck_on_return` "expected 3 got 0", the known x6 flake; `_runs/20261212-014155`), play 252, measure 19, snapshot 12, ui 13, touch 4 all PASS; x1 names 11/11 (`_runs/20261212-015219`). `mutate.py` full run stopped at 40/454 by the lead: its baseline unit run timed out at 15 min with 279 failing and every mutation printed BROKEN (mutate's full-run baseline needs a look before it is a usable parity number); ui_shots and build not taken. **Baseline is stale once 0.4 (`game/specs/0.4-full-automation.md`, designer /goal 12/12) is built: re-run 0c after the 0.4 run.** 0a waits on the designer's download.
- 12/13 (AFK run), 0c re-run on 0.4 code, 4.2.1: `all --time-scale 6 --shards 4` = the 0.4 final run `_runs/20261213-012939` (unit 442, play 252, measure 19, snapshot 12, ui 13, touch 4, all PASS); x1 names 11/11 PASS (`_runs/20261213-024354`); `ui_shots.py godot421-baseline=.` 14 shots in `game/reports/builds/godot421-baseline/ui/`; `build.py 0.4.0 --targets web --smoke` 4/4 OK (`game/builds/chill-bee-game-0.4.0-web.zip`, `_runs/smoke-0.4.0.png`; `config/version` reverted to 0.3.5 after). `mutate.py`: first fix 29b87ff (sharded baseline) still timed out (292/292 red, shard timeouts sized for x6) and crashed at 285/472 on the deleted `scripts/quick_buy.gd`; second fix 65829f6 (baseline at x6, exact red list from merge_shards' TIMEOUT lines, missing file = BROKEN; tests in `test_mutate.py`, breaking edit confirmed). Full mutate re-run (Rex, ~2 h 20 min): baseline 292 expected, 1 already failing (`t_gear_hidden_under_every_sheet_and_panel_twice`, step Shop; it passed in the 0.4 final suite, so likely an x6 flake to watch); **`mutate: 373 of 472 caught`**: CAUGHT 373, MISSED 29, BROKEN 70 (68 `find` stale = the known option-B finds, 1 file not found `scripts/quick_buy.gd`, 1 already failing). Non-caught list: `_meta/drafts/0.3.6/mutate-baseline-421-noncaught.txt`. **CP0c done; this is the parity number for criterion 4 (4.7.2 caught >= 373).** Next: 0a (the designer's 4.7.2 download).

