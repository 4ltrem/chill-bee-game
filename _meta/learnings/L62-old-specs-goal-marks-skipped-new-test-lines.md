---
id: L62
title: "L62 · Old specs' goal marks skipped 0.3.2's new test lines"
description: "Bare goal marks from older specs made five 0.3.2 test lines look done"
date: 2026-11-29
cause: "Green checks, wrong result"
noticed: orchestrator
prevention: code
status: "Code: goal_agent.py bare_mark_is_new() counts a bare `# goal <id>` mark only if git blame dates it after the spec's first commit"
---

# L62 · 2026-11-29 · Old specs' goal marks skipped 0.3.2's new test lines

- **What broke:** the 0.3.2 run skipped Quinn's steps for T1.1, T5.1, T7.1, T8.1 and T9.1 ("every line already has its marked test") and held them as "changed nothing, checks green". T7.1 (`PreviewTile`) had no test at all.
- **How noticed:** the main session read the step lines: T1.1 listed 0.1's `t_shop_*` tests, T7.1 listed `test_phase.gd`'s tests.
- **Cause:** goal ids repeat across specs. L51 made a `# goal <version> <id>` mark win, but with none for this version `marked_tests()` fell back to every bare `# goal <id>` mark in `game/tests/`, from any spec.
- **How fixed:** `marked_tests()` keeps a bare mark only when `bare_mark_is_new()` says the line is uncommitted or was committed after the spec file was first added (git blame + merge-base).
- **Prevention:** the code check above. The scan's gap scoring already filtered marks to the spec's own `run_tests.gd` group.
