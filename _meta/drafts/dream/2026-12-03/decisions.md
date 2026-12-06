# Decisions reader: designer working preferences (dream pass 2026-12-03)

Sources: 55 `_meta/sessions/*/decisions.md` files (D01-D321). Sessions up to 2026-11-09 were already mined in `_meta/drafts/operator/decisions-findings.md`; most of that table's preferences are now saved in memory (test-speed-fixes, edit-lines-only, ab-comparison-page, one-folder-rule, fix-needs-commit, look-up-before-asking, ask-with-quiz-tool, dev-mode-and-pacing, rex-runs-scripts, no-inline-python, repo-only, prefer-bash, end-of-day-routine). I read the 15 newer files (2026-11-10 to 2026-12-01, D200-D321) in full via headings, Decided/Why/Rejected lines and quotes. Transcripts were not read. Memory checked: all `_meta/memory/*.md`, `_meta/team.md`, `AGENTS.md`, plus `.claude/skills/end-of-day/SKILL.md` and `.claude/agents/qa-build-engineer.md` where cited.

Totals: NEW 6, CONTRADICTS 2 (both stale index text, not designer rules), COVERED 12.

## NEW (not in memory)

| # | preference | evidence (D-ids, session folder) | recurrences | suggested home |
|---|---|---|---|---|
| N1 | Never delete or rewrite commits already on `main` to make a merge clean; main's own commits are important. D200 says the rule was saved as `_meta/memory/commit-to-main.md`, but that file does not exist and MEMORY.md has no entry for it | D200 (2026-11-10-9ceb748d) | 1 (explicit "never") | new memory `commit-to-main` (the file D200 cites is missing; recreate) |
| N2 | After two failed automatic fix rounds on a goal, the orchestrator diagnoses by reading code/state and makes the fix or a one-cause brief itself, instead of another agent round that says "I'm guessing". The designer chose "I diagnose, then 1 fix" and "one more diagnosis" over re-running rounds, accepting the gap, or dropping the check | D259 (2026-11-22-7bab7101); D245 (2026-11-22-cf44f0d9, "keep going" overrides the twice-failed stop but never a designer stop); related L54, L64, L65 | 3 | new memory, or a line in `fix-needs-commit`. Only learnings L54/L64 hold it now |
| N3 | Budget-guard overrides are the designer's call: the guard holds, the designer runs `budget_guard.py --allow-for 60` (hourly), or chooses the cheap alternative (build script-only parts in-session, wait for reset). The assistant never overrides it, and offers the choice (override now / cheap in-session work / wait for reset). Heavy agents are held near the week's end and the designer picks to protect the final-week budget | D258, D265, D300, D314 (2026-11-22-7bab7101, -cb26704c, -4825c661, 2026-11-27-50bb8d0a); D212 (2026-11-10-9ceb748d); earlier D148, D167, D171, D187 | about 7 in this window, about 16 overall | extend `usage-calibration` Budget guard paragraph (it describes the hook, not who overrides or the cheap-work default) |
| N4 | When a session has a live goal run or build, one session drives it; a second session keeps off `game/`, specs, `goal_agent.py` and Godot scripts. During a run's lock, play-test notes go to `_meta/drafts/<version>/` and enter the spec after the run stops, worded as "today X; after this change Y" so the fact-check reads them as NEW | D281 (2026-11-22-b80d1f98); D304 (2026-11-24-4825c661); one-folder-rule line 17 only covers the main session's edits in a worktree | 2 | add to `one-folder-rule` (While a goal run is live paragraph) |
| N5 | Approving a spec changes its text, so re-run its fact-check after `status: approved`; and the designer's play-test words go in the spec with the designer's wording, specs follow what play-tests decided | D288 (2026-11-23-cb26704c); D292 (same); 2026-11-24-4825c661 line 57 ("the documents follow the decisions made in play-tests") | 3 | line in `spec-consistency` |
| N6 | Audio and licensing: SFX from Andrew, CC0 first (kids may play, the game may be sold); music is the designer's own; a recording of a real engine is fine when the recording is licensed, but the make is never named in files or store text (trademark); candidate audio goes on Design Votes with `compare_page.py add --audio`, files published beside the page, never inlined (16 MB). The vote rule itself is COVERED (ab-comparison-page, which already says audio); the licence and trademark rule is not | D320, D321 (2026-12-01-0efee5bc) | 2 | `audio/CONTEXT.md` or a short memory; Connie's file for the trademark rule |

Items worth watching but not yet a pattern (1 hit each): the designer reads chat only on mobile, so votes with images are impossible then (D277, "Rejected: a Design Votes round per size while the designer can only read the chat", 2026-11-22-b80d1f98); icon overlap judged on drawn circles (covered by ui-vote-shots); rename scripts are a stated exception to edit-lines (D252, 2026-11-21-2ae0bbb2... see COVERED C1).

## CONTRADICTS

| file and line | what it says | what the record shows |
|---|---|---|
| `_meta/memory/MEMORY.md` line 5 ("End-of-day routine") | "only milestone-branch checkpoint commits mid-session" | D249/D250 (2026-11-21): no milestone branches, checkpoints go on `main`; the memory file `end-of-day-routine.md` line 18 already says so. Fix the index line |
| `_meta/memory/MEMORY.md` line 2 ("Flower patch follow-up") | "DONE 11/6 on milestone/0.1" | milestone branches deleted (D250); harmless history but stale; index could say "DONE 11/6" only |

## COVERED (brief)

| # | preference | evidence | memory file |
|---|---|---|---|
| C1 | Edit only the needed lines; a script is a stated exception (rename_paths.py, D252); the designer rejected loosening the rule (D279) | D252, D279 | edit-lines-only (does not yet mention the D252 exception; minor) |
| C2 | Fast tests, only the affected ones after a hand fix; "not the first time you don't follow the rule" | D295 (2026-11-23-cb26704c), D246, D223 | test-speed-fixes |
| C3 | Questions to the designer in AskUserQuestion with previews | D211 | ask-with-quiz-tool |
| C4 | Look up what the canvas/UI_DESIGN.md/TBD list already says; fewer stops, defaults instead (D279, D236, D277) | D279, D277, D280 | look-up-before-asking, placeholder-visuals-0-3 (that file scopes to 0.3; D279 made `visuals: placeholder` a general goal_agent feature) |
| C5 | One folder, one branch (main), tags mark shipped states | D249, D250, D248 | one-folder-rule |
| C6 | Every asset or variation choice goes on Design Votes; no pick-vote for models the designer play-tests; UI vote shots with bounds on | D321, D217, D291 | ab-comparison-page, no-pick-vote-after-playtest, ui-vote-shots |
| C7 | Push, tag and itch only on the designer's word (D266 "Tag only", D284, D45) | D266, D284, D271, D219, D45 | `.claude/skills/end-of-day/SKILL.md` line 81 and itch-upload-rule (not in a memory; acceptable) |
| C8 | Placeholders err slow; Dev mode in every spec | earlier D56-D78; D285 | dev-mode-and-pacing |
| C9 | Implement a grader's/instructor's next steps before the next run (D222 "before the next content run", D235, D237, D318 "no style_loop run until built", D319) | 5 | future-tbd |
| C10 | Unfinished work goes to `_meta/drafts/<version>/`; no outside-repo writes | D304, D309 | drafts-folder, repo-only |
| C11 | Scripts for shots and cheap models for admin; Rex runs scripts; screenshots by script (D317) | D317, D180 | rex-runs-scripts, scripted-shots, model-routing |
| C12 | Operator/Oscar retired; Opus main session keeps its own flow | D232-D233, D294 | team.md lines 26 and 49, AGENTS.md Session flow |

## Notes for the dream skill

- Memory dir is missing `commit-to-main.md` although D200 and (possibly) older handoffs reference it; check `git log -- _meta/memory/commit-to-main.md` before recreating.
- N1-N6 are low volume; N2 and N3 recur and are the strongest candidates to save.
- Old session logs from 2026-11-03 to 2026-11-09 were not re-read for this pass; their findings are in `_meta/drafts/operator/decisions-findings.md` and now sit in memory, with two exceptions still NEW from that file: "critics must catch what the designer later catches" (D8, D24, D142, D159) and "docs must not drift: generate or check facts by script" (D39-D44, D114). Neither has a memory file; both are enforced by tooling (Doris, link/doc gates), so saving is optional.
