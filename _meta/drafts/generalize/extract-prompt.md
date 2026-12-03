# Prompt: extract the general system from Chill Bee Game

Paste everything below the line into a fresh session (Opus, run from the repo root). The job runs in two sessions (see "Two sessions"); paste the same prompt into both.

---

## Goal

This repository is a cozy mobile game designed by one developer directing a crew of AI agents. The game is not the point of this job. The **way the work was organised** is: the agent roster, the loops, the rules, the memory, the tools, the learnings from what broke, and the designer's preferences and habits.

Extract everything that would carry over to a different project (a book, a research project, a web app, a course), strip the game-specific nouns, and write it up as a reusable system with the evidence for each part.

## What to read (in this order)

Read whole files when they are short. Sample folders when they are long, and note what you skipped.

1. **Rules and routing:** `AGENTS.md`, `CONTEXT.md`, `_meta/team.md`, every `CONTEXT.md` under the top-level folders, `_templates/`
2. **The designer's preferences:** `_meta/memory/` (every file; `feedback` and `user` types matter most), `UI_DESIGN.md` (only for *how* preferences are stated, not the UI itself), `_meta/sessions/*/decisions.md`
3. **Learnings:** `_meta/learnings/_index.md`, then every record. This is the richest source: each break, its cause, its fix and the check that now prevents it.
4. **Loops and write-ups:** `STYLE_LOOP.md`, `CREW.md`, `GOAL_AGENT.md`, `PIPELINE.md`, `MILESTONES.md`, `operator/` (retired; find out why)
5. **Machinery:** `.claude/agents/`, `.claude/skills/`, `.claude/settings.json` (hooks), `_tools/CONTEXT.md`, then skim the `_tools/` scripts it names
6. **Cost:** `_meta/agent-runs.md`, cost-related memories
7. **History:** `git log --oneline` (to date when ideas came in and which ones were replaced)

Hand the reading to subagents, one per numbered group. Use Sonnet for groups 2 and 3 (preferences and learnings), where deciding general or game-only takes judgment, and Haiku for groups 1, 4, 5, 6 and 7. Each one returns structured notes, not file dumps: item, source path or ID, quote, and a first guess at whether it is general or game-specific.

## How to sort each item

For every item, decide:

- **General** (keep and abstract), **general once reworded** (rename game terms to roles: "Bob builds scenes" becomes "a builder agent produces artefacts"), or **game-only** (list it once in an appendix, then drop it).
- **Current or superseded.** Some ideas were replaced (the operator, milestone branches). Keep superseded ideas only as "tried, replaced by X, because Y". Those are learnings too.
- **Observed or inferred.** Observed means a file says so. Inferred means you are reading a pattern from several files. Mark which, and give the paths or IDs either way. An inferred item needs at least two sources; with only one, it goes to `06-gaps.md` instead of the main files.

## Two sessions

- **Session 1:** reading, sorting, the sort checkpoint, then `01-profile.md` and its checkpoint. Write the sorted notes to `_meta/drafts/generalize/00-notes.md` (item, source, quote, general or game-only, current or superseded, observed or inferred) and end by writing `_meta/drafts/generalize/handoff.md` with what session 2 starts from. Leave `_meta/memory/session-handoff.md` alone: it belongs to the game work.
- **Session 2:** start from `00-notes.md` and `_meta/drafts/generalize/handoff.md`, not a fresh read of the repo. Write files 02 to 06, then run the test on the two made-up projects. Go back to a source file only to check a quote.

## What to write

Write only to `_meta/drafts/generalize/`. Do not edit anything else.

1. **`01-profile.md`: the designer.** How they like to work: decision style, how they want questions asked, reply length, tolerance for cost, how they review (shots over tests, A/B pages), what makes them say no, the corrections they have had to repeat. Each line cites its memory, decision or learning. Write it so a new AI collaborator could read it on day one.
2. **`02-principles.md`: the rules.** The rules that hold whatever the domain (for example "agents propose, only the human edits the source of truth", "never call it fixed without the commit", "look at the result, not just the tests"). Give each one a line, the reason, and the break that taught it.
3. **`03-patterns.md`: the architecture.** One section per reusable mechanism, in this format:
   - **Name** (generic)
   - **Problem it solves**
   - **How it works** (roles, files, flow; a small diagram if it helps)
   - **What it needs** (scripts, templates, hooks, model tier)
   - **Cost and when it isn't worth it**
   - **Failure modes seen** (learning IDs)
   - **Origin here** (paths)

   Patterns to look for at least: the folder structure as agent architecture (ICM); roster agents with personas and narrow scopes; the propose, decide, apply loop; generate, critique, revise loops with a shared blackboard and a scored verdict; the deterministic check before the model critic; the goal agent building a spec goal by goal; the cheap-model script runner; the session handoff, memory and dream consolidation; one job per session and the context guard; end-of-day audit and commit; the learnings record format; the Design Votes page for human choices; usage logging and the daily budget; hooks that enforce rules; the planner skill (plan in one session, build in a fresh one). Add any others you find.
4. **`04-learnings.md`: the breaks, in general form.** Merge the learnings records into general lessons, grouped by theme (agent drift, tests that lie, cost blowups, context loss, human-in-the-loop friction, tooling on Windows). Each one: the lesson, the check that prevents it, and the source IDs.
5. **`05-starter-kit/`: a domain-free template.** A generic `AGENTS.md` (where things live, route by task, the one rule, session flow), a `team.md` with role slots instead of named agents, templates for proposal, learning, blackboard, handoff and agent definition, and a list of the skills and scripts to rebuild, each with a one-line spec. No game nouns.
6. **`06-gaps.md`: open questions.** Contradictions between files, preferences that only show up once, patterns that might only work for one solo developer, and what you could not tell from the files.

## Test that it generalises

Before you finish, take the starter kit through two made-up projects that have nothing to do with games, say a non-fiction book and a small SaaS app. For each one, walk through the first week: which roles, loops and rules are used as they stand, which need changing, and which don't apply. Put the results at the end of `03-patterns.md` and fix whatever in the kit stopped working.

## Checkpoints with the designer

Stop and ask with AskUserQuestion, a few questions at a time, never as a text list:

- **After sorting** and before writing: the items you could not place (general or game-only, current or superseded).
- **After `01-profile.md`:** "is this you?" Name the 3 to 5 lines you are least sure of.

At the end of session 2, don't ask anything: reply with a summary of at most 150 words and the paths to the files.

## Rules for this job

- Cite every claim with a path, a learning ID or a decision ID. If you can't cite it, say it is a guess.
- Quote the designer's own wording for preferences. Don't make it softer or stronger.
- Keep personal details out (names, emails, the course). Course deadlines turn into "a fixed external deadline".
- Change only the lines that need it, using Edit. Don't rewrite whole files with scripts.
- Replies are at most 150 words. The work goes in the files.
