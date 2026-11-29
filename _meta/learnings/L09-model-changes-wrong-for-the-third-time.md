---
id: L9
title: "L9 · Model changes wrong for the third time while tests and style loop passed (D159, D160)"
description: "Models wrong three times while all checks passed"
date: 2026-11-08
cause: "Green checks, wrong result"
noticed: designer
prevention: code
status: "Code: pick match"
---

# L9 · 2026-11-08 · Model changes wrong for the third time while tests and style loop passed (D159, D160)

- **What broke:** hive and frame models changed wrongly; every check was green.
- **How noticed:** designer play-test ("the style loop should've caught this").
- **Cause:** tests checked numbers, not the look; nothing compared the result with the picked variant.
- **How fixed:** `pick_match.py` (Vera compares live prop and pick), one style round per Bob change, failing-first tests for play-test bugs, a code change required for a bug fix.
- **Prevention:** `goal_agent` checks `pick match` and `fail-first`; [[look-before-done]].
