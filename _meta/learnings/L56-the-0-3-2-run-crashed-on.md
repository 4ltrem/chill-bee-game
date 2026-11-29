---
id: L56
title: "L56 · The 0.3.2 run crashed on a change with no agent to brief"
description: "The 0.3.2 run crashed on a change with no agent to brief"
date: 2026-11-23
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: check
prevention: code
status: "Code: empty plan recorded as built"
---

# L56 · 2026-11-23 · The 0.3.2 run crashed on a change with no agent to brief

- **What broke:** the 0.3.2 build finished C2 (`6d9704d`) and then crashed at C3 ("The 0.3.1 test lines that never got a test") with `ValueError: max_workers must be greater than 0` (`c17fcfe`).
- **How noticed:** the background run exited 1; the traceback was in `game/reports/goal/0.3.2/run.log`.
- **Cause:** C3 has no code owner and no existing test reading its names, so `briefs()` returned `{}`, and `call_agents()` opened a `ThreadPoolExecutor` with zero workers. Had it not crashed, the "nothing moved" rule would have held C3 for the designer, which would have blocked its six T3.x test lines.
- **How fixed:** in `step()`, an empty plan records the change as built (checkpoint and ledger) and says so on the board. Its test lines then build it.
- **Prevention:** `test_goal_agent.py` `test_a_change_with_no_agent_to_brief_is_built_not_crashed` (fails with the ValueError without the fix).
