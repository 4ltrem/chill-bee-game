---
id: L11
title: "L11 · A fix round ran 36 turns and 777k tokens (D168)"
description: "A fix round ran 36 turns and 777k tokens"
date: 2026-11-08
cause: "Cost blowups"
noticed: orchestrator
prevention: code
status: "Code: turn cap, no test runs in briefs"
---

# L11 · 2026-11-08 · A fix round ran 36 turns and 777k tokens (D168)

- **What broke:** Patricia's T14 fix 1 ran the suite herself and chased failures outside her brief.
- **How noticed:** the Monitor on the goal board.
- **Cause:** fix briefs neither banned running checks nor capped turns.
- **How fixed:** "do not run the suite" in every fix brief; `--max-turns 15` on fix rounds.
- **Prevention:** `test_goal_agent` asserts the brief text and the cap on fix rounds only.
