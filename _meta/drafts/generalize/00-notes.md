# 00 - Sorted notes (session 1)

The sorted notes are the seven raw files below. Every row already has its class (`general` / `reword` / `game-only`), status (`current` / `superseded by X`) and basis (`observed` / `inferred`). This file records what session 1 decided on top of them: the designer's answers, the main session's calls on rows the readers could not place, and the conflicts that go to `06-gaps.md`.

## Raw files

| File | Group | Reader | Items | Read in full? |
|---|---|---|---|---|
| [raw/1-rules.md](raw/1-rules.md) | AGENTS.md, CONTEXT.md files, team.md, _templates | Haiku | 186 | yes |
| [raw/2-preferences.md](raw/2-preferences.md) | memory, UI_DESIGN.md, decision logs | Sonnet | 80 + 12 repeated corrections | memory yes; decision logs by grep (55 of 148 sessions have a `decisions.md`) |
| [raw/3-learnings.md](raw/3-learnings.md) | learnings L1-L67 | Sonnet | 67 records, clusters, format | yes; L40, L42, L52, L53 "How fixed" cut at ~1000 chars |
| [raw/4-loops.md](raw/4-loops.md) | STYLE_LOOP, CREW, GOAL_AGENT, PIPELINE, MILESTONES, operator/ | Haiku | 7 mechanisms + table | yes; audit PDF not opened |
| [raw/5-machinery.md](raw/5-machinery.md) | agents, skills, hooks, _tools | Haiku | 15 agents, 6 skills, 7 hooks, 61 scripts, 17 cross-cutting rules | scripts by docstring only |
| [raw/6-cost.md](raw/6-cost.md) | agent-runs.md/.csv, cost memories | Haiku | 50 + numbers | CSV by eye, totals inferred |
| [raw/7-history.md](raw/7-history.md) | git log (582 commits) | Haiku | timeline + superseded ideas | process commits only |

Theme counts in `raw/3-learnings.md` are approximate (±2); recount from its table before quoting them.

## Designer's answers (2026-12-02, AskUserQuestion)

| Question | Answer | Applies to |
|---|---|---|
| Who fixes a bug the main session finds? (10-31 "report to owner" vs 11-22 "I diagnose, then 1 fix") | **Both, by size**: small clear cause → main session diagnoses, makes 1 fix, commits; bigger or repeat → report to the owning agent | raw/2 #59 (now current, merged with #60); 02-principles |
| Placeholders confirmed at play-test: general or one build? | **General habit**: don't stop for a visual number; use a placeholder close to the approved design, log it, the designer confirms at play-test | raw/2 #30 (now current, general), #31, #32; 01-profile |
| Two-machine sync (memory and decisions in git, transcripts local) | **Optional pattern** in 03-patterns ("if you work from more than one machine") | raw/2 #68-69; 03-patterns |
| Paraphrased quotes in the profile | **Keep, marked** "(paraphrase in source)" | 01-profile |

Profile check ("is this you?"), same day:
- "Bad news is blunt, then parked" → softened to "play-test notes are logged first; fixing is a separate, later step".
- "Designer stops slowed builds" → narrowed to automated build runs; design work still asks.
- Repeated correction → guard: **a rule** (propose a guard after the second repeat). Goes in 02-principles too.
- "Cost matters, but spend when there's budget" → kept.

Earlier (prompt tightening, same day): session split in two; Sonnet for groups 2-3; an inferred item needs 2+ sources or it goes to 06-gaps.

## Main-session calls on unplaced rows

**Superseded ideas, kept as "tried, replaced by X, because Y"** (sources: raw/7 Superseded table, raw/4 operator section):
- Operator agent (11-18 → 11-23) → AGENTS.md session flow + `/next` + context guard (L55).
- Milestone branches (11-04 → 11-21) → one folder on `main`, tags for shipped states (one-folder-rule).
- Single learnings file (11-08 → 11-28) → one record per break in a shelf with `_index.md`.
- Budget guard at 80/90% → `budget_guard.py` at 95%, same day.
- QA agent running tests in its brief → script-runner agent runs every script.
- Read-outside-repo ban → write-only-inside-repo (repo-only).

**Reclassified:**
- raw/2 #18 (judge drawn shapes, not touch areas), #27, #76 ("respect the canvas design") → `reword`: "judge what the user sees" and "what is already decided on a board is applied as drawn" (merges with #3).
- Course-tied rows (A7 audit script, demo link per assignment, itch upload rule) → `game-only` appendix, except "a shareable build after each milestone" → `reword` (fixed external deadline).
- Tool thresholds (test sharding flags, usage-guard %, test registry, `--window 1000000`) → mechanism `reword`, numbers to the appendix.
- `guard_shell.py` rules 5-7 → the hook is general; those rules are game-only examples.
- Ruth moved to a cheap model, then back (raw/1 row 169) → general lesson: judgment roles stay on the stronger tier.
- Learnings L6, L7, L20, L48 → theme "generated pages and artifacts" (new theme); L26, L28 → game-only; L35 → tooling; L52 → tests that lie (primary), spec gaps (secondary); L60 → environment.
- raw/2 inferred rows #32, #63, #66 have 2-3 sources each → kept.

## Conflicts and doubts for 06-gaps.md

- Content critic check count: five in CREW.md, seven in STYLE_LOOP.md; no date for the change (raw/4).
- `/goal` wrapper: GOAL_AGENT.md "adopted for 0.2" vs future-tbd backlog (raw/4).
- Cost records: old 2.0M/day beside 53-65M/day; Ruth has three averages; Milo 837k vs 34-112k; per-task table vs summary on post-ICM runs; Opus row count; "Pro limits" (roster) vs Team plan (log); the nine cuts have no before/after numbers (raw/6).
- Docstring drift: `critic_check.py` and `log_subagent.py` still name the old run-log table (raw/5).
- `dream` step 2 and the operator header cite paths from the retired operator (raw/4, raw/5).
- `/status` and `/next` overlap; end-of-day skill and `end_of_day.py` both list the commands, no rule for which wins (raw/5).
- Decision logs missing for 93 of 148 sessions, including 11-27 to 11-29 (raw/2).
- Repeated correction 12 (same object touched twice after play-test) has only 2 instances (raw/2).
- L57: a spec's written "Stop:" was built past; its prevention is still open (raw/3).
- Some preference quotes are Claude paraphrases, not the designer's words (raw/2, marked).

## For session 2

Start here and from [handoff.md](handoff.md). Write 02-06 from the raw files; open a source file only to check a quote.
