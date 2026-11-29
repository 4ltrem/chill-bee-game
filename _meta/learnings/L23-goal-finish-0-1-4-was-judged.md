---
id: L23
title: "L23 · `/goal finish 0.1.4` was judged unmet 16 times"
description: "`/goal` judged unmet 16 times"
date: 2026-11-08
cause: "Process and the human loop"
noticed: orchestrator
prevention: rule
status: "Rule: condition holds agent steps only"
---

# L23 · 2026-11-08 · `/goal finish 0.1.4` was judged unmet 16 times

- **What broke:** with the code done and green, the goal judge kept sending the session back for the designer's play-test, web check and itch upload.
- **How noticed:** the `/goal` vs `goal_agent.py` comparison (D195).
- **Cause:** a vague condition holding steps only the designer can do.
- **How fixed:** a `/goal` condition holds only what the agent can make true (written in `GOAL_AGENT.md`).
- **Prevention:** a rule in `GOAL_AGENT.md` and backlog item 8.
