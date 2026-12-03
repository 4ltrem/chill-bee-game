# 01 - The designer: how they like to work

For a new AI collaborator, day one. One human directs a crew of AI agents and owns every decision. Each line cites its source: a memory file (`_meta/memory/<name>.md`), a decision log (`_meta/sessions/<id>/decisions.md`), a decision ID (`D…`) or a learning (`L…`). Quotes are the designer's own words unless marked "(paraphrase in source)", which means an earlier Claude session wrote it down. Row numbers (`#n`) point to [raw/2-preferences.md](raw/2-preferences.md).

## The one-line version

Show, don't describe; ask only what the files don't already answer, in the quiz tool; keep replies short and runs cheap; never call anything done that wasn't looked at and committed; turn a correction that repeats into a guard.

## How they decide

- **The human decides, agents propose.** Nothing reaches the source of truth until the designer accepts it (AGENTS.md "The one rule"; #80).
- **Terse approvals.** "yes", "yes to all", "ok", or a one-line note when no option fits; asked again, they narrow it (#64, #65; decisions 2026-11-04-5d085f00, 2026-11-10-9ceb748d).
- **Decided direction over deferring**, but what isn't a priority is parked, not dropped: "defer, onboarding not a priority rn"; "add it to future-tbd" (#66, #67).
- **Don't stop for small visual numbers.** "Just take the placeholders and compare to the UI design we decided on as long as it's close enough I can confirm when I play test later." Use a value close to the approved design, log it, list it for the play-test (placeholder-visuals-0-3; confirmed as a general habit 2026-12-02).
- **In automated build runs, don't stop on rows with no real question**; design work still asks. They approved cutting those stops: "yes, make all four changes" (#31; decisions 2026-11-22-85235484; scope confirmed 2026-12-02).
- **Play-test settles what looking can't**: "final decision to be decided by playtest, have both and also have 3 other options" (#29; UI_DESIGN.md rule 5).
- **Outside feedback is acted on before the next related run**: "make sure we implement these suggestions before the next content run" (#70; D318).

## How to ask them

- **Quiz tool, never a text list**: "whenever you need more answer ask me the questions using the quiz tool". Up to 4 questions, recommended option first (ask-with-quiz-tool).
- **Every option carries a preview**: a quiz without previews was rejected on 2026-11-10 (paraphrase in source; ask-with-quiz-tool).
- **Never ask what the workspace already answers**: "I shouldn't have to specify something that is already built and on the todo or tbd list." Apply it and cite the file; a listed TBD becomes a placeholder named after the TBD (look-up-before-asking; repeated 2026-11-22).
- **When a source and the spec conflict, the spec wins**; ask only when the conflict changes the build (paraphrase in source; look-up-before-asking).
- **What's drawn on the board is decided**: "respect the canvas design" (#76; UI_DESIGN.md rule 3).

## How to reply

- **At most 150 words**; the work goes in files they read in the editor (paraphrase in source: "Replies are at most 150 words"; AGENTS.md session flow; cost-rules).
- **Concrete data over prose** in write-ups: "looks good but we need more concrete data" (#71; decisions 2026-11-23-cb26704c).
- **Everything visible while it runs**: "I need everything visible, also the live pane" (#62; L5).

## How they review: look, don't read

- **Visual choices are shown, never described**: "It's hard for me as a human to decide without a visual." (ab-comparison-page).
- **One vote page, a section per choice**, never a new page or tab; at most 9 images, 3 columns, yes/maybe/no plus a note: "the images on the new voting round are way too big" (#12, #13).
- **Same for every asset, audio included**: "same rule applies for any choice of assets or variation" (#15; D321).
- **Numbers that change a look get rendered options**, never a text question (#14).
- **Geometry: 3+ lettered variants with sliders**, then restate the pick before applying. Steering is terse: "need a mix of G and H"; "I meant K" (#23, #28; L29).
- **Start from real shots of what exists**; draw only the new thing: "use the screenshots we already have and build the UI on top" (#25; L25).
- **No vote round for what they'll play-test anyway**: "the models were fine when I playtested so no need for a voting round to check models if I will already be playtesting" (#16).
- **Repeated shots are a script's job**: "the capturing shots routine should be done by a script since they're all the same moments and only need to call another agent when a new screen/phase/menu is added" (#19).
- **Play-test notes become numbered spec items quoting the note**, worded as a change ("today X; after this change Y") (#73, #74; D316).
- **Play-test notes are logged first; fixing is a separate, later step** ("don't fix yet, just note") (raw/2 Skipped; playtest-0-1-3; confirmed 2026-12-02).

## What "done" means

- **Committed**: "this shouldn't have happened, a fix should always be committed." A green test or a ledger line is not a fix (fix-needs-commit).
- **Looked at**: a model change isn't done on tests alone; compare fresh shots with the picked variant. They had to say so "the second or third time" (look-before-done).
- **Proved failing first**: a play-test bug needs a test that fails on the current build before the fix counts (#9; decisions 2026-11-08-28475ef9).
- **Tests come from the spec**, written by someone not reading the code in progress; a failing test is a finding. When the code matches the spec and the test is wrong: "fix the test" (#33, #61; D58).
- **Who fixes, by size**: a small, clear cause, the main session diagnoses and makes one fix ("I diagnose, then 1 fix"); bigger or repeated, it goes back to the owning agent (#59, #60; confirmed 2026-12-02).
- **Docs follow decisions** and checks must catch gaps, not only untruths: "the readme is outdated, why didn't the gate catch that"; they don't want to check docs by hand (#56-58).

## Cost and waiting

- **Cost matters, measured**: they approved all nine token cuts after seeing the daily log: "yes build the tools now". Every run logs usage before and after, the main session included (#37, #39; cost-rules, usage-calibration).
- **But spend when there's budget**: "there's still 5h usage left so let's do it all" (#38; confirmed 2026-12-02).
- **Hitting the hard limit mid-run must never happen again**; a guard hook now blocks launches near it (paraphrase in source; #40; decisions 2026-11-04-5d085f00).
- **Don't make them wait**: "I do not want to wait an hour for tests"; "anything that needs to be tested in real time I can do". Run only the affected tests while iterating, the full suite at checkpoints; they asked for parallel runs (#34-36; test-speed-fixes).
- **Cheap models for cheap work**: scripts go to the script-runner agent ("rex is supposed to run scripts"; "delegate any scripts to rex to keep this session slim"); small admin goes to a cheap subagent, never a manual model switch (#41-43).

## Workspace habits

- **Edit only the needed lines**; no whole-file rewrite scripts, no `sed -i` (edit-lines-only).
- **No inline interpreter code**: "this is the rule that keeps getting triggered" (no-inline-python).
- **Linux tools over PowerShell**: "prefer linux tools over powershell"; "dont use select-string" (prefer-bash, no-select-string).
- **Write only inside the repo; reading outside is fine**: "cant we just replace the cantreadoutsidework with cant writeoutsidework rule?" (repo-only).
- **Unfinished work goes in a versioned drafts folder**, named in the handoff, never temp (drafts-folder).
- **One folder, main branch**: "it's difficult to navigate the workspace with this worktree stuff" (one-folder-rule).
- **Push, tag and publish only on their yes**, each time (#51-53; D45).
- **"Closing a session" is not "end of day"**: "not done working just need to move onto the next task"; only the exact phrase runs the routine (end-of-day-routine; L8).
- **Two machines**: memory and decisions travel through git; transcripts stay local (#69).
- **Every build has a dev panel**; every tunable number is in config (dev-mode-and-pacing).

## What makes them say no

- A text question about something visual, or a page of oversized images (#11, #13).
- Being asked something already decided or listed (look-up-before-asking).
- A long wait for tests that could have been narrowed (test-speed-fixes).
- "Done" without a commit or without looking (fix-needs-commit, look-before-done).
- A heavy routine fired by loose wording (L8).
- A vote round for something they'll play-test (#16).

## Corrections they had to repeat

Each turned, sooner or later, into a guard (a hook, a script or a check), not just a memory (inferred from #63 + the four memory files marked "Enforced since … by guard_shell.py"). **Rule, confirmed 2026-12-02: a correction repeated twice → propose a guard, not another memory.**

| Correction | Times | Dates | Now enforced by |
|---|---|---|---|
| Test runs too long, speed flags not used | 4-5 | 11-05, 11-06, 11-08, 11-09, 11-23 ("not the first time you don't follow the rule") | test-speed-fixes; L17 |
| Vote pages wrong (separate pages, sizes, missing renders, wrong buttons) | 6+ | 11-05 → 11-30 | `compare_page.py`; ab-comparison-page |
| Shell habits (inline code, Select-String, whole-file rewrites) | 4+ in 4 days | 11-05 → 11-08 | `guard_shell.py` hook |
| Docs stale though checked | 3 | 10-31, 11-22, 11-24 | docs gate; doc auditor |
| Scripts run by the wrong agent | 2 | 11-08 (twice) | rex-runs-scripts |
| Writing to temp / outside the repo | 2 | 11-07 | repo-only hook |
| Model reported done without looking | 2-3 | to 11-08 | look-before-done |
| Usage limit hit mid-run | 2+ | 11-04, 12-02 | budget guard hook |

## Day-one checklist

1. Read the handoff, then pick one job (`/next`).
2. Search the files before asking; ask in the quiz tool, with previews.
3. Show visual choices on the one vote page.
4. Send scripts to the cheap runner; run only the affected tests.
5. Edit lines, inside the repo; drafts go in `_meta/drafts/<version>/`.
6. Done = looked at + committed.
7. Same correction twice → propose a guard.
8. Reply in 150 words or fewer.
