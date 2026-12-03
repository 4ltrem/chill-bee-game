# 02 - Principles: the rules that hold in any domain

One human (the **owner**) directs a crew of AI agents and owns every decision. These rules came out of 7 weeks of building a game that way; none of them depends on the game. Each rule has one line, the reason, and the break that taught it.

Sources: rows in [raw/1-rules.md](raw/1-rules.md) (`R1#n`), [raw/2-preferences.md](raw/2-preferences.md) (`R2#n`), [raw/4-loops.md](raw/4-loops.md) (`R4 §n`), [raw/5-machinery.md](raw/5-machinery.md) cross-cutting rules (`R5 X#n`), learning records (`Ln`), memory files (by name) and decision logs (by session id). "Observed" means a file states the rule; "inferred" means it is read from 2+ sources, both named.

## A. Who decides

**P1. Agents propose; only the owner edits the source of truth.** Nothing reaches the one authoritative document (the spec, the manuscript plan, the product requirements) until the owner has accepted it.
- Why: one place where every accepted decision lives; agents can't drift the baseline by editing it.
- Taught by: the rule predates the breaks (AGENTS.md "The one rule"); repeated in 11 agent definitions (R5 X#5). Observed.

**P2. Every routed job ends at a named stop.** A decision, a PASS verdict, a passing report, or a question for the owner; never "until it looks done".
- Why: a loop with no stop runs until the budget does.
- Taught by: route table "Then stop at" column (R1#9, #171); L23 (a completion condition only the owner could satisfy kept a loop running 16 times). Observed.

**P3. A loop's done-condition holds only what the agent can make true on its own.** Human steps (play-test, approval) are stops, not conditions.
- Why: a condition that needs the human never becomes true, so the loop never ends (L23), and a hook that ignores a human "stop" loops (L30).
- Taught by: L23, L30; the opposite direction, a script that built past a written "Stop:" (L57, prevention still open). Observed.

**P4. Settled decisions are inputs, not questions.** Don't reopen them; don't ask what the workspace already answers. Search the files first, apply what's there and cite it; a listed open item becomes a named placeholder.
- Why: the owner said "I shouldn't have to specify something that is already built and on the todo or tbd list" (look-up-before-asking).
- Taught by: 2026-11-22, a loop stopped on a layout already drawn, then the main session asked again (R2 repeated correction 8); R5 X#10 (three agent definitions). Observed.

**P5. Don't stop for a small number; stop for a real question.** In automated runs, take a placeholder close to the approved design, log it, and list it for the owner's next hands-on review. A choice the guide already settles proceeds as option A and goes on the vote page so it can be reversed.
- Why: owner stops, not tool limits, were what slowed builds (decisions 2026-11-22-85235484, "yes, make all four changes"); confirmed as a general habit 2026-12-02.
- Taught by: placeholder-visuals-0-3; R4 §1 #5 (loop takes option A, 2026-11-20). Inferred from 3 sources (R2#32).

**P6. Ask in a structured question tool, a few at a time, with the recommendation first and a preview per option.** Never a text list at the end of a reply.
- Why: "whenever you need more answer ask me the questions using the quiz tool" (ask-with-quiz-tool); a preview-less quiz was rejected (paraphrase in source).
- Taught by: ask-with-quiz-tool. Observed.

## B. What "done" means

**P7. Never call it fixed without the commit that changed the cause.** A green test, a ledger line or a handoff note is not a fix.
- Why: "this shouldn't have happened, a fix should always be committed" (fix-needs-commit).
- Taught by: L18 (a fix logged as done with no code change; the handoff was written from memory, not git). Observed.

**P8. Look at the result, not just the tests.** For anything with a look, feel or reading experience, compare a fresh render (shot, page, excerpt) with the owner's approved reference before calling it done.
- Why: tests check numbers; they don't check how it looks (L9: wrong three times while every check passed).
- Taught by: L9, look-before-done ("the second or third time"); L52 (a release shipped green with four problems found in play-test). Observed.

**P9. A bug's test must fail on the current version before the fix counts.**
- Why: a test that never failed may not test the bug; passing sibling tests credited new work (L18).
- Taught by: L18, L19 (a skipped test "passed"), decisions 2026-11-08-28475ef9. Observed.

**P10. Tests come from the spec, not the code, written by someone who isn't reading the code in progress.** A failing test is a finding against the code *or* the spec; if the code matches the spec and the test is wrong, fix the test.
- Why: tests written after the code bent to it (D58, paraphrase in source).
- Taught by: R1#100-101; R2#33, #61 ("fix the test"). Observed.

**P11. Docs follow decisions, and checks catch what's missing, not only what's false.**
- Why: "the readme is outdated, why didn't the gate catch that" (decisions 2026-11-22-cf44f0d9); an untouched doc contradicts nothing, so a truth-only check never fires.
- Taught by: L46 (README 12 days behind, every check green); R2 repeated correction 9 (3 times). Observed.

**P12. Progress is measured from evidence, not labels.** A goal is done when its own tests are green and its evidence is present; "nothing changed but green" is held, not counted.
- Why: L34 (a plan said 21/21 done after one test line); GOAL_AGENT.md "Green with nothing changed" counted as built.
- Taught by: L34, L51, L62, L63 (cluster 2 in raw/3). Observed.

## C. Who does the work

**P13. Each agent has one narrow scope and writes only to its own folder.** Out-of-scope work is named and handed to its owner.
- Why: one owner per artefact makes rework traceable and stops collisions.
- Taught by: L12 (two owners fixed the same failure and collided); R5 X#9, X#11. Observed.

**P14. Who fixes, by size.** A small, clear cause: the main session diagnoses and makes one fix, then commits. Bigger or repeated: back to the owning agent, and it counts against that agent.
- Why: the owner chose "I diagnose, then 1 fix" over open-ended retries (decisions 2026-11-22-7bab7101), but earlier asked why the main session had silently fixed agents' bugs (2026-10-31-fa5df4be); confirmed as one rule by size, 2026-12-02.
- Taught by: R2#59-60; team.md rework tally (R1#18). Observed.

**P15. Route a failure to the owner the evidence names.** One owner per fix round; an agent that can't see the failure adds a one-line diagnosis instead of guessing.
- Why: alternating owners ignored replies naming the real owner (L54); fixers guessed at failures that were in the tests (L47).
- Taught by: L12, L47, L54. Observed.

**P16. Deterministic work is a script; agents read its summary.** Test runs, builds, renders, recombinations, sweeps: code, not a model.
- Why: a model reading raw logs cost 21% of a day's plan (team.md Rex row); recombining seen parts cost a full agent run each (L32).
- Taught by: L21, L32; R1#114. Observed.

**P17. The smallest model that fits; switch down only where a stronger check follows.** Judgement roles (critics, researchers, architects) stay on the stronger tier.
- Why: a cheap research agent marked eight claims "all supported" against its own notes and cost more (R1#169, R6#23).
- Taught by: team.md "Model reviews" (R1#11-17); R6#22-23. Observed.

**P18. Give each agent only the files, sections and tools its job needs.** Briefs are slices; critics see the diff after round one; read-only judges have no write tool.
- Why: context is the cost (L55: cost comes from session length, not model); full blackboards made critics expensive (R6#39).
- Taught by: R1#7, #31, #67; R5 X#6, X#15. Observed.

**P19. No fact from memory: cite it or leave it out.** A claim is supported only by a quote found in a fetched source, narrowed to what the quote says.
- Why: the writer researching alone overclaimed and cost 720k tokens (R4 §2).
- Taught by: R1#64, #77-79; R5 X#8 (five agent definitions). Observed.

## D. Rules about rules

**P20. A correction repeated twice becomes a guard, not another memory.** Propose a hook, script or check after the second repeat.
- Why: rules that live only in memory or briefs get missed (L17, L21: the run-scripts role bypassed at 974k tokens); the owner is "impatient with prompts and process, patient with building" (R2#63, "yes, build the guard").
- Taught by: L17, L21, L36 (cluster 6); 8 repeated corrections in [01-profile.md](01-profile.md), each now enforced. Confirmed as a rule 2026-12-02.

**P21. A break is closed only when a named check (with its own test) prevents it.** Until then its prevention is "open".
- Why: the records that stayed open are exactly those with no check (raw/3 Format, "Observed pattern").
- Taught by: learnings shelf rule (R1#162); L28, L36-L38, L57, L61, L63, L66, L67 still open. Inferred from the shelf CONTEXT.md + the record statuses.

**P22. Critics have no check after them, so test the critic.** Run every judge on known-bad fixtures before and after any change to its rules or model.
- Why: the content critic caught 2 of 3 known errors per version (R6#40); the first critic passed a bad draft with an empty findings table (R4 §2).
- Taught by: R1#15; R4 §1 #15. Observed.

**P23. Measure first, judge second.** Whatever a number can settle is a script row; the model critic sees only what scripts can't measure.
- Why: "A single judge can be persuaded" (STYLE_LOOP.md); the guard, not the critic's wording, kept a locked shape (R4 §1 #19).
- Taught by: R4 §1 #1, #14, #19; R1#66. Observed.

**P24. Read the learnings index before changing a loop.** Then only the records that touch the change.
- Why: each fix to test selection exposed the next layer (cluster 1: L39 → L40 → L41 → L42 → L53 → L67); changing a loop blind repeats a known break.
- Taught by: learnings CONTEXT.md (R1#163). Observed.

## E. Workspace hygiene

**P25. Edit the lines that need it; never rewrite a file with a script.** Write is for new files.
- Why: whole-file rewrites lose the owner's edits and hide the diff (edit-lines-only; R5 X#1, six definitions).
- Taught by: R2 repeated correction 3 (4+ times in 4 days, now a hook). Observed.

**P26. Write only inside the workspace; unfinished work goes in a versioned drafts folder the handoff names.** Reading outside is fine.
- Why: temp files vanish and the next session can't find them (drafts-folder, repo-only).
- Taught by: R2 repeated correction 4 (twice on 2026-11-07). Observed.

**P27. One folder, one main branch; tags mark shipped states.** A parallel copy only when two agents must change the same files at once, removed the day it merges.
- Why: "it's difficult to navigate the workspace with this worktree stuff" (one-folder-rule); a half-done step hid in a worktree (L2).
- Taught by: L2, L45 (deleting a worktree followed a link and emptied a folder). Observed.

**P28. Commit work in progress at every stop.** A run that ends waiting for the human commits nothing unless a checkpoint does.
- Why: L1, fix-round edits sat uncommitted for a day.
- Taught by: L1, L13. Observed.

**P29. Outward actions (push, tag, publish, delete outside) need the owner's yes each time.** The kit test widened the list to deploys, migrations on shared data, messages to real people and spending money (03-patterns §28; not observed here).
- Why: D45 (paraphrase in source: "pushing to GitHub needs the designer's yes each time").
- Taught by: R2#51-52. Observed.

**P30. Derived and machine-local state doesn't travel.** Tool paths, caches and hook settings are found or checked per machine, never assumed.
- Why: four breaks, each found when it bit (cluster 7: L37, L38, L48, L60).
- Taught by: L37, L38, L48, L60. Observed.

**P31. Exact trigger phrases for heavy routines.** "Close the session" is not "end of day".
- Why: L8, a loose phrase started the end-of-day routine.
- Taught by: L8, end-of-day-routine. Observed.

## F. Cost and attention

**P32. Log every run's cost, the main session included.** Budget against measured numbers, and block launches near the hard limit.
- Why: a run hit the 5-hour limit mid-task (L3); the main session was ~83% of logged tokens and invisible until logged (R4 §6).
- Taught by: L3, L55; usage-calibration. Observed.

**P33. Cap everything that loops: rounds, turns, tokens, timeouts.** A cap stop keeps the work as "needs review", never discarded.
- Why: a fix round ran 36 turns and 777k tokens (L11); a flat timeout turned green runs into fix rounds (L41).
- Taught by: L11, L33, L41; R1#69-70. Observed.

**P34. One job per session; hand off before the context fills.** Long sessions are the main cost.
- Why: cost comes from session length, not model (L55); the orchestrator session was USD 584 of USD 730 (PIPELINE.md, R4 §5).
- Taught by: L55. Observed.

**P35. Don't make the owner wait; show what's running.** Run only what the change touches while iterating, everything at checkpoints; every running step is visible.
- Why: "I do not want to wait an hour for tests" (test-speed-fixes); "I need everything visible, also the live pane" (R2#62); silent runs read as hangs (L5).
- Taught by: L5, L17; R2 repeated correction 1 (4-5 times). Observed.

**P36. Replies are short; the work goes in files.** At most 150 words.
- Why: cost (cost-rules rule 7) and the owner reads files in the editor (R2#5, paraphrase in source).
- Taught by: no break; a cost cut. Observed.

## Index

| Group | Rules |
|---|---|
| Who decides | P1-P6 |
| What "done" means | P7-P12 |
| Who does the work | P13-P19 |
| Rules about rules | P20-P24 |
| Workspace hygiene | P25-P31 |
| Cost and attention | P32-P36 |
