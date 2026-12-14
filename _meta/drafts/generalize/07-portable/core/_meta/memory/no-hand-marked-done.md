---
name: no-hand-marked-done
description: "Never add marks or manual accepts to make a check pass"
metadata:
  type: feedback
---

Never add test-only marks or hand-set accepts to make a check pass. Let the scripted check decide, and record its failures; expect the FAIL when the work is not done.

**Why:** Progress counted from labels, not evidence, said a plan was done after one test line; a hand-marked pass hides the gap the check exists to show.

**How to apply:** If a check fails for a reason you believe is wrong, report the failure and the reason; the owner decides whether to override, and an override is logged as a decision.
