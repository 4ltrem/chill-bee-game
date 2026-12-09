# Handoff: generalize job, session 1 → session 2

Written 2026-12-02. The job's prompt: [extract-prompt.md](extract-prompt.md). This handoff is separate from `_meta/memory/session-handoff.md`, which belongs to the game work; leave that file alone.

## Done in session 1

- Reading: 7 reader agents, notes in [raw/](raw/) (2 Sonnet, 5 Haiku).
- Sorting: [00-notes.md](00-notes.md) holds the designer's answers, the calls on unplaced rows, the superseded ideas and the conflicts for 06-gaps.
- Sort checkpoint asked (4 questions) and answered.
- [01-profile.md](01-profile.md) written; the "is this you?" checkpoint asked (4 lines) and applied.

## NEXT (session 2)

1. Read `00-notes.md` and `01-profile.md`, then the raw files as each output needs them. Open a source file only to check a quote.
2. `02-principles.md`: from raw/1 rules, raw/5 "Cross-cutting rules", raw/3 lessons. It must include "repeated correction twice → propose a guard" (confirmed 12-02) and "who fixes, by size" (confirmed 12-02).
3. `03-patterns.md`: start from the 7 mechanisms in raw/4 and the machinery in raw/5; add every pattern the prompt lists. Superseded ideas (00-notes) become "tried, replaced by X, because Y". Two-machine memory sync is an **optional** pattern.
4. `04-learnings.md`: raw/3 Part 1 + Clusters. Recount the themes from its table; add the theme "generated pages and artifacts".
5. `05-starter-kit/`: domain-free AGENTS.md, team.md with role slots, templates (proposal, learning, blackboard, handoff, agent definition), scripts and skills list with one-line specs (raw/5 Scripts, class general or reword).
6. `06-gaps.md`: start from the 00-notes "Conflicts and doubts" list.
7. Test the kit on a non-fiction book and a small SaaS app (first week each), append the results to 03-patterns, and fix the kit.
8. Reply with a summary of at most 150 words and the file paths; no question.

## Done in session 2 (2026-12-02)

Steps 1-8 above: [02-principles.md](02-principles.md) (36 rules), [03-patterns.md](03-patterns.md) (27 patterns + §28 kit test), [04-learnings.md](04-learnings.md) (67 records recounted into 9 themes), [05-starter-kit/](05-starter-kit/README.md), [06-gaps.md](06-gaps.md). The kit test (book, SaaS) added a verifier slot, a secrets rule, a wider outward-actions list, a deploy-on-main caveat, text on the vote page, owner-supplied excerpts and a prose check script. Session 2 files are **not committed**.

## Session 3 (machinery): parked

[extract-tools-prompt.md](extract-tools-prompt.md) is ready: it ports the real hooks, skills, agents and scripts into `07-portable/` (core + git-hook floor + adapters for Claude Code, Kilo and generic agents). Designer 12/3: run it in a fresh session **after the 12/6 final**. Designer 12/9: run it now, tested in sandboxes only (steps 1-4 as written).

## Session 4 (after session 3): install into AI Infra

A separate job, started in a session opened in `C:\Users\mtrem\Desktop\AI Infra` (MAIGD's repo-only guard blocks writes there). Work on a branch. First compare AI Infra's existing `AGENTS.md`, `.claude/agents/` (architect, critic, maker, verifier, math-auditor, test-runner), `.claude/rules/`, `.kilo/`, `_tools/` and `.env*` files with `07-portable/`, and write a merge plan for the designer to approve. Then install with both the `claude-code` and `kilo` targets and record each gap in `CAPABILITIES.md`. Designer 12/9.

## Still open

- Session 1 files are committed (e9cd608). Ask the designer before committing session 2's.
- Use they/them for the designer. Some raw notes say "he"; don't carry that over.
