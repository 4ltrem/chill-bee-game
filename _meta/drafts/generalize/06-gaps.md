# 06 - Gaps: open questions

What the files contradict, what rests on one source, what may only work for one solo owner, and what couldn't be told from the files. Starts from the "Conflicts and doubts" list in [00-notes.md](00-notes.md).

## 1. Contradictions between files

| # | Conflict | Sources | Effect on this write-up |
|---|---|---|---|
| C1 | Content critic: five checks (CREW.md) vs seven scored checks (STYLE_LOOP.md, agent definition); no date for the change | raw/4 §2 #6 | 03-patterns §4 uses "each check scored", no count |
| C2 | `/goal` wrapper: "adopted for 0.2" (GOAL_AGENT.md) vs still a backlog item (future-tbd memory) | raw/4 §3 #18 | 03-patterns §6 says "tried … replaced by running it as the outer loop"; whether that's built is unclear |
| C3 | Cost records: old 2.0M/day beside 53-65M/day; the researcher has three averages; one cheap role 837k vs 34-112k; per-task table vs summary for post-ICM runs; Opus row count; "Pro limits" in the roster vs a Team plan in the log | raw/6 | cost figures in 03-patterns are quoted per source, never summed across sources |
| C4 | The nine approved cost cuts have no before/after numbers | raw/6 #15-20 | P16/P36 cite the cuts as decisions, not as measured savings |
| C5 | Docstrings name the old run-log table (`critic_check.py`, `log_subagent.py`) | raw/5 Could not place 2-3 | none; stale wording |
| C6 | `dream` step 2 and the operator header cite paths from the retired operator | raw/4 §6 #13, raw/5 Could not place 1 | none; stale paths, the pattern holds |
| C7 | `/status` and `/next` overlap; end-of-day skill and `end_of_day.py` both list the commands, no rule for which wins | raw/5 Could not place 7, 9 | kit lists `next` + `status.py` only; end-of-day split: script = mechanical, skill = judgement |
| C8 | "Who fixes": report to owner (10-31) vs "I diagnose, then 1 fix" (11-22) | raw/2 #59-60 | **resolved** by the owner 2026-12-02: by size (P14) |
| C9 | Placeholder rule: memory says "for this build only", later used as a habit | raw/2 #30 | **resolved** 2026-12-02: general habit (P5) |

## 2. Resting on one source (kept out of the main files or marked)

- Repeated correction 12 (same object touched twice after a hands-on review): two instances only (raw/2). Not a principle.
- The handoff growing into a log despite "replace, don't append": seen only in the current `session-handoff.md` (eight dated sections). Mentioned in 03-patterns §9 as a failure mode; needs a second instance or a size check.
- "Personas make routing short": no file measures it; a guess. 03-patterns §2 says nothing depends on them.
- Why the single learnings file was split: inferred from the shelf's "never the whole shelf" rule, not stated (03-patterns §12).
- Why the flat 80/90% budget block was replaced the same day: inferred from the replacement's design (03-patterns §14).
- Several preference quotes are earlier-session paraphrases, not the owner's words (marked "(paraphrase in source)" in 01-profile and 02-principles).

## 3. Gaps in the records

- Decision logs exist for 55 of 148 sessions; none for 11-27 to 11-29 (raw/2 Skipped). The decision trail for that stretch is git messages only.
- The learnings `noticed` field (owner / check / main session) was not tallied. That count would show how much the owner still catches by hand; worth computing before claiming the checks work.
- Nine learnings are still `prevention: open` (L28, L36, L37, L38, L57, L61, L63, L66, L67). L57 (a script built past a written human Stop) is the one that most threatens P1-P3 in any domain.
- Script bodies were read by docstring only (raw/5 Skipped). Every "Origin here" for a script is a pointer, not a review.
- The audit PDF and the operator's analysis files were not opened (raw/4 Skipped); the 83% main-session share comes from one file.

## 4. May only work for one solo owner

- **The one rule with one decider.** Every stop routes to one person. With two owners, P1 needs a rule for who decides what, and the question tool / vote page need a "who answered" field.
- **150-word replies and terse approvals** fit an owner who reads files in the editor and answers "yes to all". A newcomer or a client may need fuller replies.
- **Main session makes the small fix itself** (P14) works because the owner reviews every commit. In a team, "small fix by the router" bypasses code review.
- **Memory in git across two machines** assumes one person's memory; shared memory in a team needs ownership per file.
- **Hands-on review as the final check** (play-test) assumes the owner is the target user, or close enough. For a product with real users, user testing replaces or joins it.
- **The budget guard reads one subscription's windows.** A team on an API key needs a money budget instead of plan percentages.

## 5. Could not tell from the files

- Whether the strong-model main session is worth its share. PIPELINE.md estimates Sonnet there would save ~USD 290 of 730; no run tested it after the operator was retired.
- Whether the ICM restructure lowered cost: the one before/after comparison has different tasks per role (raw/6 #43).
- Whether the goal agent beats a careful human-run session on the same spec: no control run.
- How much of the learnings came from the engine and the platform rather than the method (theme E is 7 of 67; theme A partly depends on how the engine runs tests).
- The planner skill's original source and licence (raw/5 Could not place 5).
- Whether the context-guard window (`--window 1000000`) is meant to change per model (raw/5 Could not place 4).

## 6. Found while testing the kit

From [03-patterns.md §28](03-patterns.md#28-test-two-projects-first-week). Fixed in the kit: verifier slot, outward-actions list, secrets rule, deploy-on-main checkpoint, text passages on the vote page, owner-supplied excerpts, prose check script. Still open:

- **Rules the original never needed** came only from reasoning, with no break behind them (secrets, deploy, migrations). They break P20 (guard after the second repeat) on purpose; whether to keep them as day-one rules is the owner's call.
- **Compliance for a book** (permissions for quotes and images, defamation of living people) is a slot with no tested contract.
- **The goal agent on prose:** "evidence" for a section (drafted, PASS, every claim briefed) is a guess; no run shows it closes.
- **Team use:** both test projects were solo; §4 above still holds.
- **The test was a walk-through, not a run.** The first real week of either project will find what reasoning missed.

## 7. Machinery (session 3, 2026-12-09)

What couldn't be ported or proven in [07-portable/](07-portable/SETUP.md). Inventory: [inventory/](inventory/).

- **Kilo, Codex, Cursor not installed here.** The `kilo` and `codex` presets in `agent_runner.py` and the generated `.kilo/agents/` files are checked against docs only (inventory/capability-matrix.md), never run. Kilo's question tool under `kilo run --auto` is unconfirmed.
- **Kilo pre-action hooks**: Kilo has TypeScript plugins (`tool.execute.before`, block by throwing) but no shell hooks; no plugin shim is shipped, so rules 1, 3, 4, 5, 7, 8 rest on the agent calling `check.py` itself. A `guard.ts` calling `check.py --json` is the next step once Kilo can be tested.
- **Codex and Cursor adapters** are not generated: their hooks take nearly Claude Code's JSON, so `claude_shim.py` should work, but neither was tried. Cursor's docs redirected to another vendor's pages on 2026-12-09; re-check before building.
- **Floor can't see commands.** Inline code (rule 1), repo-relative paths (3), writes outside the repo (4), publishing (5), script owner (7) and link deletes (8) leave no diff. Without hooks they are caught only if the agent self-checks. A "many tracked files deleted" pre-commit check would partly cover 8; not built.
- **Floor rewrite rule is a ratio.** A staged file that lost more than 80% of its old lines (20+ lines) is refused; a large legitimate refactor needs `ALLOW_REWRITE=1`. It can't tell a whole-file Write from a big honest edit.
- **Context and plan-limit guards are Claude Code only** (no other tool reports context % or plan limits to a script). Elsewhere: a fresh session per job and the handoff.
- **Transcript tools** (`export_session`, `session_digest`, `run_cost`, `log_subagent`, `log_session`) parse Claude Code's transcript format only; other tools skip with a message.
- **Loops are templates, not proven on a second stack.** `goal_agent.py` (2308 lines) moved its Godot parts behind `stack.py`; `refine_loop.py` and `domain_check.py` ship one example rule. Tests use fake agents; no real loop run happened in a sandbox. Dropped on porting: the pick-match render step, the real-time test handling and the flaky-suite rerun (game-only).
- **`compare_page.py` lost its hosted-page save path** (local server only, plus a "copy votes" button).
- **Two original bugs fixed while porting** (spec_lint never warned on first lines; mutate could reuse a stale `.pyc`). The live `_tools/` still has both; not fixed there (this job writes only under drafts).
- **Behaviour probes**: see handoff.md session 3 for which ran headless and which are hand steps.

## Appendix: game-only items (listed once, then dropped)

- Engine and platform tools: test runner flags (shards, time scale, real-time tests), test registry format, engine path finder, class-cache refresh, export presets and web build, render scripts for props and screens, variant composer, gear-train generator, audio cut tool, pick-match render, dev-mode panel specifics.
- Style specifics: palette tokens, colour distance thresholds, touch and font sizes, floating icons over a nav bar, shape-only action icons, icon overlap judged on drawn shapes, UI bounds on in vote shots.
- Content specifics: second-language house style, the conservation partner review, fictional species skip research, placeholder pacing "errs slow and physical".
- Tied to the fixed external deadline: the audit script and its numbers, a demo link per deadline, uploads only at new milestone numbers or for a deadline demo, the play-link two-minute gate, the forecast totals. Generalised remainder: "a shareable build after each milestone, for a fixed external deadline".
- Learnings L26, L28 (design canvas quirks).
- Sequence tests for every leave-and-return exit (raw/1 #102): game-only as written; the general form is "test every way out of a long-running interaction".
