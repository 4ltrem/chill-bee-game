---
id: L35
title: "L35 · `mutate.py` crashed on the Journal mutations"
description: "`mutate.py` crashed on the Journal mutations"
date: 2026-11-10
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: check
prevention: code
status: "Code: sibling folders copied"
---

# L35 · 2026-11-10 · `mutate.py` crashed on the Journal mutations

- **What broke:** `mutate.py --since 48afcd8` crashed at mutation 48/49 (FileNotFoundError on `game/../_tools/journal_csv.py`) twice, and mutation 45 "French title left empty" came back BROKEN.
- **How noticed:** Rex's rerun reports (2026-11-09 and 2026-11-10).
- **Cause:** `mutate.py` copied only `game/` to its temp folder, but `test_journal.gd` runs `../_tools/journal_csv.py`, which reads `content/bee-journal-real.md`, and mutation 48 edits that script itself.
- **How fixed:** `mutate.py` also copies `_tools/` and `content/` beside the copied `game/`. Rex's check: 48 and 45 CAUGHT, baseline 0 failing.
- **Prevention:** the copy in `mutate.py` (with a comment naming the test). Open: no unit test in `test_generate.py` checks the siblings are copied; mutation 25 (second crank dead) is still MISSED, a test gap for Quinn.
