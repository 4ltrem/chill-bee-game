# Memory findings (read-only, 2026-12-03)

Scope: all 40 files in `_meta/memory/` (39 topic files plus MEMORY.md, 966 lines), checked on `main` (HEAD `76aa048`). Line refs are `file:line` as read today. MEMORY.md line numbers count the index entries in order (file is 40 lines, one entry each).

Repo facts used:
- `_tools/voice_check.py`, `godot_path.py`, `live.py`, `watch.py`, `source_cache.py`, `guard_shell.py` and `.claude/skills/dream` all exist now; `_tools/live-pane/` too. live/watch committed in `adc0cc0`; dream skill in `221e34c`.
- `_meta/learnings.md` is a 3-line stub; records are `_meta/learnings/L<nn>-*.md` (`learnings.md:3`).
- `git worktree list` shows no `.claude/worktrees/*` (icm-architect and flower-patch are gone). Local branches still present, all upstream `[gone]`: `milestone/0.1`, `0.1.3`, `0.1.4`, `0.2`, `m2`, plus `m2/flower-patch`, `ab/centrifuge-by-crate`.
- Tags: `a6-demo`, `v0.3.0`, `v0.3.1`, `archive/centrifuge-by-crate`; no A7 tag.
- Dead `[[links]]`: `[[quinn-split-pending]]` (`test-speed-fixes.md:20`); `[[audio/CONTEXT.md]]` (`session-handoff.md:13`, a path, not a memory; write it as a plain path). No orphans: every file has an index line.
- `GDD`-side: `content/onboarding-script.md:4` and `content/biome-intros.md:4` are `status: draft`; `content/guides.md:4` approved; `proposals/design/roadmap.md:4` `proposed`; `ONBOARDING.md` exists (draft); `PIPELINE.md` exists (`status: proposed`).

## 1. Status of the 2026-11-18 rows (`_meta/drafts/operator/memory-findings.md`)

| Old row | Now |
|---|---|
| flower-patch-followup stale, prune | OPEN. Body still says "not merged" (`:11`); merged in `88e65cd`, follow-up `3b6fdf1`; `t_flower_patch_b` registered (`game/tests/run_tests.gd:33`), patches at y 0 (`main.tscn:337`). Branch `m2/flower-patch` still local. |
| playtest-0-1-3 stale, prune | OPEN, unchanged. |
| session-handoff stale | OPEN and worse: 54 lines, 8 dated blocks, contradicts its own "Replace, don't append" (`:11`). See 2. |
| future-tbd too long, header wrong | PARTLY FIXED: items 4, 5, 9 now say BUILT. Header "not started" (`:11`) still wrong; now 104 lines. |
| gdd-review-decisions duplicates GDD | OPEN, unchanged (31 lines); worktree sentence stale (worktree gone). |
| test-speed-fixes: flags unmerged, dead link | PARTLY FIXED: flags exist in `godot_run.py` and the file documents them (`:26,:30`). Dead link and "start tomorrow" (`:33`) remain; history sections remain. |
| prefer-bash env prefix | FIXED (`prefer-bash.md:15` now says no VAR= prefixes). The merge into one shell-habits file was not done. |
| no-select-string / no-inline-python merge | OPEN, not merged. |
| repo-only / drafts-folder merge | OPEN, not merged. |
| rex-runs-scripts / model-routing merge | OPEN, not merged. |
| course-milestones / itch / demo-link | PARTLY FIXED: course-milestones updated to 12/6 (`:14`). A7 status still missing; submissions file lacks A7. |
| pending-approvals description vs body | OPEN: `:3` still names only onboarding-script, body `:19` adds biome-intros; struck lines `:23-25` still there. |
| guide-playtest four vs six guides | OPEN. |
| usage-calibration budget_guard/hook text | OPEN. |
| icm-run-phases duplicate | OPEN. |
| ab-comparison-page contact sheet fix unknown | OPEN/unclear: `:30-32` still says "fix before the next votes page"; `60e11bd` changed waveforms ("no click-to-zoom") but the contact-sheet note was not checked off. |
| MEMORY.md `session-handoff` line | STALE again (see 3). |
| MEMORY.md `future-tbd` 600-char line | OPEN, now longer. |
| dangling `[[quinn-split-pending]]` | OPEN. |
| Rex/main.py `CB_TIME_SCALE` prefix in prefer-bash | FIXED. |
| TBD: voice_check.py unmerged, godot flags unmerged | FIXED: both on main. |
| TBD: watch.py absent | FIXED: built. |
| TBD 7a TranslationServer | LIKELY BUILT: `game/translations/` exists and `settings_ui.gd`/`shop_ui.gd` use it; unverified for the Journal entry. |

## 2. session-handoff.md (54 lines): keep only the live state

Live top is the 12/3 00:05 C13 checkpoint-red block (`:24`). Everything below is superseded by commits or designer answers.

| Lines | Problem | Evidence | Action |
|---|---|---|---|
| `:3` description | "next: C13 fixes; demo 12/2; SFX picks copied ..." mixes done items and a past demo | demo was 12/2; designer said 12/3 that 0.3.2 was submitted | **Correct**: `Where work stands (2026-12-03): C13 checkpoint red (3 unit, 5 play), Patricia fixes next; 0.3.4 audio prep done (90cd025); final turn-in 12/6; read first` |
| `:13` "Newest 12/2 ~01:00" audio picks | History. "Open: crank base loop ... then copy picks, revise spec" is all done | crank r7 D in game `780f9c8`; picks in game, spec approved (`:25`, `:39`); fact-check #2 TRUE `90cd025` | **Prune**. Keep one line: SFX picks and r7D crank are in the game; honey pour is a placeholder (`cuts-r3` B). Keep the ffmpeg env prefix only if not already in `audio/CONTEXT.md` or a tool header. Fix `[[audio/CONTEXT.md]]`. |
| `:15` 11/30 evening block | History (0.3.2 play-test; items live in `0.3.3-playtest-fixes.md`) | Spec exists | **Prune**; keep the A6 grader pointer only in `future-tbd` 9b |
| `:17-20` 11/29 0.3.2 closed by hand | History; L62/L63 hold it | `learnings/`, `0d74c68` closed the board | **Prune**; keep the "set aside as `t_probe_`" list (`:19`) as one line under Still open |
| `:23` NEXT plan | Step "(2) 0.3.4 audio (approved; crank base pick from round 7 A-D first)": crank pick done. "(3) 0.3.5 juice (designer approves spec)": approved 12/2 (`:37`). | `780f9c8`; `:37` (a) | **Correct**: `Plan: (1) 0.3.3 rest = C13 + T13.1 (see 12/3 block); (2) 0.3.4 audio (approved, prep done); (3) 0.3.5 juice (approved; meant after C17, cut first if short); (4) C17 FPS profile by hand in a browser; (5) final itch build + leftovers. One step per session.` |
| `:25` 12/2 23:50 prep done | Mostly folded into `:24`'s "Next session" | `90cd025` | **Prune**; keep "0.3.4 run is ready after C13 + T13.1" as a clause in `:24` |
| `:26` 12/2 23:00 C13 built | Superseded by `:24` (the red checkpoint) | `_runs/20261202-234249` | **Prune**; keep the lessons `_bottle_out` and the "no uncap while the fork flies out" decision (one line) |
| `:27` 22:10 C13 parked; `:28` T12.1; `:29` T18.1; `:30` T19.1; `:31` C21; `:32` C20 | All done or accepted; each ends in an `--accept` command already run or superseded | `7c50e01`, `3a83c52`, `2dbd6d5`, `ce02421`, `b8edfa0`; C12/C22 accepted per `:27` | **Prune all**. Keep two lessons: "review a checkpoint's test edits before committing fix-round WIP" and "`_bottle_out` drains the lid window" (put in Lessons `:50`). |
| `:33` 14:05 C28 answered; `:34` UpgradeButton done; `:35` 04:15 overnight | Resolved: C28 option B `463a3f8`; UpgradeButton `9a4b942`; fact-check #2 `90cd025`; `approve-0.3.5` merged; crank swap `780f9c8` | commits cited | **Prune** all three |
| `:36` 03:10, `:37` 02:30 | 0.3.3 run started (long finished), C23/C24 accepted, `approve-0.3.5` merged (worktree gone), crank r7D done. Planner job (L66/L67) agreed: still open item | `git worktree list` | **Prune**; keep "planner job from L66+L67 (spec_lint change-item contract; `--accept` needs the full suite)" as one line in Still open next to L63 (`:44`). Keep "set 0.3.5 (profile) values / drop item 11 before it runs" (`:37`) in NEXT 3. |
| `:38` item 1 demo build pick | Done: designer 12/3: the 0.3.2 build was submitted for the 12/2 demo | designer | **Prune** |
| `:39` item 0 "demo day 12/2" (very long: the whole 12/1-12/2 SFX vote log, ~5 KB) | Demo past. All vote rounds, ffmpeg, `.gitignore` rule are history in `game/reports/votes/sfx-*/decisions.json`, Design Votes v33-v42, `audio/CONTEXT.md` | `:39` itself cites those files | **Prune the whole line** |
| `:40` item 2 (12/1 `--goal C23,C24,...`) | The command was run; the list is stale (C25..C13 queue) | `:24` | **Prune**; the live command is in the 12/3 block ("send to Patricia ... then `--accept C13`, then `--goal T13.1`") |
| `:41` 2a round 1 audio | Entire audio plan done through round 7 | `:39`, `0.3.4-audio.md` approved | **Prune** |
| `:42` 2b planner job A6 steps | Still open (MILESTONES Open; no `style_loop.py` change found in log) | `MILESTONES.md` A6 bullets | **Keep**, shorten to one line |
| `:43` 2c juice pass | Spec approved 12/2 (`:37`); "designer approves" stale | `:37` | **Correct**: `0.3.5 juice spec approved 12/2 (game/specs/0.3.5-juice-pass.md); runs after C17; set (profile) values first.` |
| `:44` 3 planner job L63+L57 | Live | | **Keep** (merge with `:36` planner line) |
| `:45` 4 Milo upgrade-preview vote | Not verified done; 0.3.3 item 19 added 19 per-level icons from models (`2dbd6d5`), which may have replaced it | `:30` | **Check, likely prune**; else keep as one line |
| `:46` 5 final leftovers | Live; placeholders "got no confirmations" (`:15`) | | **Keep** |
| `:48` Still open: "Design Votes ... (version 33)" | Design Votes is v42 now | `:13` itself cites v33-v42 | **Correct**: `(version 42)` |
| `:48` "first `/dream` pass" | This is it | | **Correct** on completion |
| `:48` "re-record replay drag fixture", "C17", "L65 gap", "L57", "L63", gear flake, "2 hint-walk mutation MISSes", "UI_DESIGN.md pill rule vs item 9", "[[pending-approvals]]", "roadmap.md proposed", "stale README TBD boxes" | Live as far as verified (`UI_DESIGN.md:29` pill rule exists; `roadmap.md:4` `proposed`) | | **Keep** |
| `:50` Lessons | Fine; add the two lessons above | | **Keep** |

Result target: about 20 lines (top = 12/3 C13 block, NEXT, Still open, Lessons, Rules, How to apply). Add to the 12/3 block the designer's swipe change ("zig-zag stroke", `farm_input.gd:181,229`), already there.

Also: `modified: 2026-12-03T04:57` in frontmatter is a tool stamp, ignore.

## 3. MEMORY.md index lines that no longer match their file

| Line | Problem | Proposed text |
|---|---|---|
| `:1` flower-patch-followup | "DONE ... except Bob's shots" is right, the file says "not merged" | delete the line with the file (see 4) |
| `:2` pending-approvals | "three content follow-ups" were struck out (`pending-approvals.md:23-25`); real open: onboarding-script, biome-intros, re-check against guides.md | `- [Pending approvals](../../../memory/pending-approvals.md) - onboarding-script and biome-intros still draft (T6 revise); both wait on a re-check against content/guides.md` |
| `:4` future-tbd | 650-char list; mentions "dream skill" (built), "built 11/21", "built 11/17 and 11/20", "after the 11/29 final" | `- [Future TBD](../../../memory/future-tbd.md) - tooling backlog: episodic memory, transcript sync, /goal wrapper, A6 grader steps (before the next style_loop run), Godot 4.7.2 upgrade (after the 12/6 final), UI agent, test helpers (L39)` |
| `:5` guide-playtest | "Melli, Pip, Lady Aura and Miel" is the old four; six guides since 11/7 (`guide-playtest.md:20`) | `- [Guide playtest](../../../memory/guide-playtest.md) - later: playtest the six guides in content/guides.md (approved); briefs drafted, not sent` |
| `:7` playtest-0-1-3 | "noted, not fixing yet" is false: 0.1.4 merged | remove with the file |
| `:8` session-handoff | "SFX picks ... 0.3.4 audio spec revised and approved (runs after 0.3.3); crank base loop open; demo 12/2" all stale | `- [Session handoff](../../../memory/session-handoff.md) - read first: C13 checkpoint red (Patricia fixes), then T13.1; 0.3.4 audio ready; final 12/6` |
| `:10` course-milestones | OK on dates; lacks A7 status | add `; A7 submitted? (see 5)` once the designer confirms |
| `:15` test-speed-fixes | OK | keep |
| `:16` one-folder-rule | OK; but 7 stale local branches contradict "delete the branch the same day" | no text change; clean branches (see 6) |
| `:36` placeholder-visuals-0-3 | Body justifies by "11/29 deadline" (`placeholder-visuals-0-3.md:11`); line itself OK | keep, correct body to 12/6 |
| `:20` demo-link-submissions | Does not list A7 = `PIPELINE.md` | add `A7 = PIPELINE.md` to body |

## 4. File findings

| File:line | Problem | Evidence | Action |
|---|---|---|---|
| `flower-patch-followup.md:11-21` | Whole body is a to-do that is done | merge `88e65cd`; y=0 `main.tscn:337`; test `run_tests.gd:33`; Bob's shots not found | **Prune** file and `MEMORY.md:1`; put "Bob's flower-patch shots not taken" in session-handoff Still open only if still wanted. Delete local branch `m2/flower-patch` (designer's yes). |
| `playtest-0-1-3.md:11-31` | 0.1.3 play-test notes, all folded into `game/specs/0.1.4-ui-placement.md` (item 7 cited at `:23`); recordings are history | `game/specs/0.1.4-ui-placement.md` exists | **Prune** file and `MEMORY.md:7`. The "tests write into the player's recordings folder" side issue (`:29`) is the only open thing: move to Still open if not fixed. |
| `future-tbd.md:11` | Header "not started" | items 4, 5, 9 built | **Correct**: `TBD items from the designer; status per item below.` |
| `future-tbd.md:16-18` item 2 | Dream skill built | `.claude/skills/dream/`, commit `221e34c`; this pass is its run | **Correct** to `BUILT 2026-11-18 as the dream skill; autoDreamEnabled not checked`; or prune item |
| `future-tbd.md:22` item 4 | Points at `_meta/learnings.md` | stub now (`learnings.md:3`) | **Correct**: `BUILT as _meta/learnings/ (one record per file, index _index.md)` |
| `future-tbd.md:26` item 5 | "uncommitted until the designer's yes" | committed `adc0cc0` | **Correct** to `committed adc0cc0`; also shorten the history text (`:26-35` is 10 lines for a built item) to one line |
| `future-tbd.md:41-47` item 7 | (a) wiring Journal entry to TranslationServer: `game/translations/` and TranslationServer calls exist; (b) cap-stop summary built `a468036` | `grep TranslationServer game` | **Correct** to BUILT after confirming the Journal entry is in the CSV (Quinn, one grep of `game/translations`) |
| `future-tbd.md:49-56` item 8 | Long story of one comparison; write-up already in `GOAL_AGENT.md` | | **Correct**: keep two lines (idea, pitfall "never put a human step in the condition"), prune the rest |
| `future-tbd.md:58-68` item 9 | Built 11/17 and 11/20, gate lifted; 8 lines | `voice_check.py`, `source_cache.py` exist | **Prune** (or one line `DONE`) |
| `future-tbd.md:75-76` item 10 | "NOT before the final deadline (11/29; moved from 11/24 on 11/22)" | final is 12/6 (`course-milestones.md:14`, MEMORY.md:4 index still says 11/29) | **Correct**: `NOT before the final turn-in (12/6); after it, on a branch.` Godot is still 4.2.1 (`godot_run.py:80`). |
| `future-tbd.md:87-91` item 11 | UI agent: Patricia still does UI; unchanged | | Keep |
| `future-tbd.md:93-99` item 12 | Fine, but "BUILT 2026-11-21" long; the open part is "one-off Quinn pass ... after C14 settles": C14 is long past | `0.3.3` goals reached C28 | **Correct**: reword "after C14 settles" to "after 0.3.3" |
| `future-tbd.md` overall | 104 lines for a backlog; items 4, 5, 9 and 7 are done | | **Prune** done items to one line each: target about 55 lines |
| `test-speed-fixes.md:15-24` | History of fixes 1-3 (done), the 11/5 evening plan, 11/6 `--skip-x1` standard run (flag gone, `:30`), parallel tests item (`:24`; `--shards 4` now exists at `:30`, so likely done) | `:30` says 267 unit tests in ~152 s with shards | **Correct**: rewrite to the live rule only: checkpoint, hand-fix, python tests, "never plain `unit`/`all`", test name lookup; drop `:11-24` history |
| `test-speed-fixes.md:20` | Dead link `[[quinn-split-pending]]` | not in `_meta/memory/` | **Prune** the sentence |
| `test-speed-fixes.md:33` | "start tomorrow with 1 and 2 (tool changes)" | `:15` says 1 and 2 DONE | **Prune**; replace with `How to apply: Rex briefs always carry the flags from the rules above.` |
| `test-speed-fixes.md:22` | `--skip-x1` command is wrong now (X1_TESTS empty, `:30`) | `:30` | folded in the rewrite above |
| `course-milestones.md:14` | "A7 ... due 2026-11-29 11:59 PM ET": no status. `MILESTONES.md:22,33` also still says 11/29 for A7 and "M5 ... to 11/29" | `MILESTONES.md:7,22,33`; `PIPELINE.md` `status: proposed`; no a7 tag | **Correct** after the designer confirms: add `A7 submitted <date> (PIPELINE.md); final turn-in 12/6`. Also fix `MILESTONES.md:33` ("to 11/29") in a separate doc pass. |
| `course-milestones.md:12-14` | Long chain of date changes (M3 11/15, M2 11/22 ...) | | **Correct**: shorten to the final list; MILESTONES.md has the detail |
| `demo-link-submissions.md:16-17` | Lists A5 and A6 write-up links, not A7 or the final | `PIPELINE.md` (A7 write-up) | **Correct**: add `A7 = PIPELINE.md` |
| `itch-upload-rule.md:11-19` | Exception covers 0.1.4 only; 12/2 demo used 0.3.2 as an assignment demo (designer 12/3) | designer message 12/3 | **Correct**: `Exception: a build that is an assignment's demo (0.1.4 = A5; 0.3.2 = the 12/2 demo)`. Merge with demo-link-submissions (see 5). |
| `pending-approvals.md:3` | Description says only onboarding-script awaits approval | body `:19` adds biome-intros; both `status: draft` (`content/onboarding-script.md:4`, `content/biome-intros.md:4`) | **Correct** description: `onboarding-script and biome-intros wait on re-approval after their guide revision (T6); content/guides.md is approved` |
| `pending-approvals.md:22-25` | Three struck-out follow-ups | `:23-25` | **Prune** the struck lines |
| `pending-approvals.md:11-12` | History of five decided files | | **Prune** (the files carry `decided:`) |
| `guide-playtest.md:11-14,23-28` | "Four" guides and shortlist superseded by six guides (`:20`) and `content/guides.md` (approved); last paragraph `:27-30` repeats the four-guide plan | `content/guides.md:4` | **Correct**: rewrite around the six guides and the unsent briefs (`_meta/drafts/onboarding/guide-playtest-briefs.md`); drop `:11-14,23-28` |
| `usage-calibration.md:11-34` | Mixes rule, calibration reading, budget_guard text, and "refine the ~2.0M/day budget" | `_meta/agent-runs.md:153-172` says the 2.0M figure is only an upper-bound comparison; README TBD `README.md:133` still says ~2.0M | **Correct**: keep the rule (log before/after), delete the budget_guard paragraph (`_tools/budget_guard.py` has its own header and `_tools/CONTEXT.md`), point to `agent-runs.md` Daily Budget |
| `icm-run-phases.md:11-14` | Duplicate of the Phase column rule in `_meta/agent-runs.md:5` | | **Prune** file and `MEMORY.md:40` |
| `gdd-review-decisions.md:11-31` | 14 dated decisions that are in GDD.md (single source of truth); stale lines: `:29` "Worktree itself still exists (locked)" (gone), `:24` "NEW PENDING for Terry" (also in README TBDs `README.md:94-103`) | `git worktree list` | **Correct then prune**: keep `GDD is a first draft: don't flag missing numbers` and the Terry pending item in about 6 lines; prune the rest |
| `rex-runs-scripts.md:15` | Says "send Rex the command (inline env, ...)": contradicts `prefer-bash.md:15` and `test-speed-fixes.md:26` (flags, not env prefixes) | | **Correct**: replace `inline env` with `flags (no VAR= prefixes)` |
| `one-folder-rule.md:11` | "delete the branch the same day" is not followed: 7 local branches linger, all `[gone]` | `git branch -vv` | **Act**: designer's yes, then delete `milestone/0.1`, `0.1.3`, `0.1.4`, `0.2`, `m2`, `m2/flower-patch`, `ab/centrifuge-by-crate` (the last has an `archive/` tag). Not a memory edit. |
| `placeholder-visuals-0-3.md:11` | "11/29 deadline" | final is 12/6 | **Correct** to "the 12/6 final" |
| `ab-comparison-page.md:30-32` | "Fix contact sheet ... before the next votes page": status unknown, 36 votes sections later | `compare_page.py` | **Check** `compare_page_head.html` for full-width/enlarge; if done **prune** the paragraph, else keep |
| `ab-comparison-page.md:3` description | Says "Zoom Framing Options layout"; body is about the one Design Votes artifact | `:11-13` | **Correct** description to `Every A/B or asset choice is a section on the one Design Votes artifact (built by compare_page.py)` |
| `session-handoff.md:13` | `[[audio/CONTEXT.md]]` is not a memory link | | **Correct** to `audio/CONTEXT.md` plain |

## 5. Duplicates and merges (unchanged proposals, still valid)

- `no-select-string`, `no-inline-python`, `prefer-bash` into one `shell-habits` (each is one rule, guard_shell enforces two); keep their three index lines as one.
- `repo-only` + `drafts-folder` into one (both cite guard_shell). Note: `drafts-folder.md:11` still says "not the scratchpad folder"; this session's system prompt names a scratchpad outside the repo: reconcile in the merge (scratchpad allowed only for throwaway files, drafts for hand-offs).
- `rex-runs-scripts` + `model-routing` into one.
- `itch-upload-rule` + `demo-link-submissions` into one `submission-rules` (both say what to upload and when; add A7 and the 12/2 demo).
- `icm-run-phases` prune (agent-runs.md:5 holds it).
- `ab-comparison-page` (43 lines, 4 rules): optional split; leave.
- `variant-shots`, `compose-variants`, `scripted-shots`, `ui-vote-shots`, `ui-design-prefs`: related shot/vote rules, each one fact and live: **Keep**.

## 6. Contradictions between memories

| A | B | Fix |
|---|---|---|
| `rex-runs-scripts.md:15` "inline env" | `prefer-bash.md:15`, `test-speed-fixes.md:26` (no VAR= prefixes) | correct rex-runs-scripts |
| `drafts-folder.md:11` "never the scratchpad" | the harness scratchpad (system prompt) and `no-inline-python.md:15` ("scratchpad is outside the repo, so a script there may prompt") | reconcile in the merged file |
| `pending-approvals.md:3` vs `:19` | description vs body | correct description |
| `future-tbd.md:76` and MEMORY.md:4 (11/29) vs `course-milestones.md:14` (12/6) | | correct to 12/6 |
| `session-handoff.md:23` (crank pick first) vs `:25,:39` (r7 D in game) | | correct `:23` |
| MEMORY.md:16 / `one-folder-rule.md:11` "delete the branch the same day" vs 7 live local branches | | clean branches |
| `usage-calibration.md:20` "~2.0M/day" vs `agent-runs.md:153` (upper bound only) | | reword |

## 7. Counts

Rows proposing: **Prune** 13 (flower-patch-followup, playtest-0-1-3, icm-run-phases files; session-handoff blocks `:13,15,17-20,25-41,45`; future-tbd items 8-9 history; test-speed-fixes history; pending-approvals `:11,22-25`; gdd-review-decisions bulk; guide-playtest four-guide text). **Merge** 4 groups (shell-habits 3, repo-only+drafts 2, rex+model-routing 2, submission-rules 2). **Correct** 28 (listed in sections 2-4). MEMORY.md lines to change: 1, 2, 4, 5, 7, 8, 40 (+10, 20 optional). Dead links: 2 (one a path). Size: session-handoff and future-tbd are 5 KB+ each and are read every session; pruning to about 20 and 55 lines saves about 10 KB per session start.
