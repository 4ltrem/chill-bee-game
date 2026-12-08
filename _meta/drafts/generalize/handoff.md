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

[extract-tools-prompt.md](extract-tools-prompt.md) is ready: it ports the real hooks, skills, agents and scripts into `07-portable/` (core + git-hook floor + adapters for Claude Code, Kilo and generic agents). Designer 12/3: run it in a fresh session **after the 12/6 final**.

## Session 3 (machinery), run 2026-12-08: step 1 done, stopped at the checkpoint

- Step 1 inventory: [07-inventory.md](07-inventory.md) (verdict counts, capability matrix, 9 uncertain rows), rows in `raw/8-machinery-*.md`. 80 files: port 9, port + config 34, template 24, drop 13; memories: behaviour 14, behaviour + guard 5, guard-backed 2, project fact 24.
- Ran as a subagent with no question tool, so the checkpoint questions were handed to the main session. Nothing ported; `07-portable/` not started.
- NEXT: ask the 9 uncertain rows in AskUserQuestion, then step 2 (build `07-portable/`) in a fresh session.

## Session 3, run 2: steps 2-4 done (2026-12-08)

- Owner answers 12/8 (rows 1-5, 8): Kilo = plugin shim + git hook; Codex adapter now; usage logging = Claude-only extras; port all three loops behind one runner; engine checks = empty templates; Pillow tools optional.
- Built [07-portable/](07-portable/SETUP.md): `core/` (AGENTS.md, CAPABILITIES.md, 6 skills, 6 roles, 16 seed memories + handoff, `_tools/` with `check.py`, `hook_shim.py`, `runner.py`, `floor.py`, `project.json`), `floor/` (pre-commit, CI example), `adapters/` (claude-code + extras, kilo, codex, generic), `install.py`, `verify.py`.
- Proof: `verify.py` PASS for all four targets in throwaway sandboxes (three-way table agrees: check.py, shim, git floor); tool tests 3/3 files per target (26 tests) plus the votes page's own tests (6/6, 13/13); live guard vs sandbox shims identical on 7 calls. Sandbox deleted.
- Not done: step 3.3 behaviour probes (need the owner's go; estimate in [06-gaps.md](06-gaps.md) Machinery). One unplanned headless critic call ran in the Claude Code sandbox (~33k tokens) when `critic_check.py --help` started a real run; the script is now an emptied template.

## Still open (generalize)

- Rows 6-7 unanswered; conservative defaults applied: borderline memories stay out of the seed set; "150 words" and the main-session tier are `project.json` `session` settings. Confirm or change.
- Run the step 3.3 probes once the owner approves the cost.
- Port `test_generate.py` / `test_goal_agent.py`, and replace the goal and style loops' engine-shaped template sections.

## Still open

- Session 1 files are committed (e9cd608). Ask the designer before committing session 2's.
- Use they/them for the designer. Some raw notes say "he"; don't carry that over.
