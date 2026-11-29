---
id: L3
title: "L3 · An agent run hit the 5-hour limit (D68, D95)"
description: "An agent run hit the 5-hour limit"
date: 2026-11-05
cause: "Cost blowups"
noticed: unknown
prevention: code
status: "Code: `budget_guard.py`"
---

# L3 · 2026-11-05 · An agent run hit the 5-hour limit (D68, D95)

- **Fix / prevention:** `budget_guard.py` blocks a new agent that would pass the threshold, per agent and against the week's pace; goal runs pause and resume, never skip.
