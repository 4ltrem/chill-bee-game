---
id: L46
title: "L46 · README.md fell 12 days behind and no check saw it"
description: "README fell 12 days behind"
date: 2026-11-22
cause: "Green checks, wrong result"
noticed: designer
prevention: code
status: "Code: map coverage check"
---

# L46 · 2026-11-22 · README.md fell 12 days behind and no check saw it

- **What broke:** README.md's Repository Contents had not changed since 2026-11-10: it lacked STYLE_GUIDE.md, STYLE_LOOP.md (the A6 write-up), GOAL_AGENT.md (the A5 write-up), UI_DESIGN.md, research/, operator/, _tools/, _templates/, _meta/learnings.md and CONTEXT.md as a row, still said `.claude/agents/` "starting with Connie" and the timeline had "no fixed date". AGENTS.md's map lacked CREW.md, GOAL_AGENT.md and ONBOARDING.md.
- **How noticed:** the designer, after the A6 push: "the readme is outdated, why didn't the gate catch that".
- **Cause:** every layer checks that what a doc says is true, none that it says enough. `consistency.py` checks scripted facts, `links.py` that links resolve, and Doris only statements the day's diff made untrue; an untouched README with missing rows contradicts nothing.
- **How fixed:** README and AGENTS.md maps completed; the two stale lines fixed.
- **Prevention:** `consistency.py` `check_readme_map()` (in the pre-commit gate): every top-level tracked file and folder needs a row in README.md's Repository Contents and AGENTS.md's Where things live, with `README_EXEMPT` for deliberate omissions; tests `test_a_top_level_file_missing_from_the_readme_map_fails` and the real-repo check (93/93). Doris's brief gains a coverage pass: each added, renamed or removed file must appear in the map that should list it (`_tools/CONTEXT.md`, AGENTS.md, the owning CONTEXT.md). Still open: the README's Outstanding TBDs list is not checked against the GDD.
