---
name: no-hand-marked-done
description: Never mark a goal or spec item done/accepted/test-only by hand to make a check pass; scripted runs decide done
metadata:
  node_type: memory
  type: feedback
  originSessionId: 564361e2-b0a5-45f1-becd-7e4a9d803c30
  modified: 2026-12-06T02:20:24.593Z
---

Don't add marks (e.g. `(test-only)`) or hand accepts so a lint or goal scan passes. When a check flags a hand-accepted item, expect the FAIL and record it as a true finding (designer 2026-12-05, on 0.3.5 C10 in the L66 plan: "that defies the purpose of having a scripted run").

**Why:** the goal agent's value is that its scan, not a person, decides when work is done; hand marks hide the gap the check exists to catch.

**How to apply:** when a new check would fail on past hand-accepted work, keep the FAIL in the expected results. Exception the designer allowed: `--close` on old shipped boards (0.2, 0.3, 0.3.3) that no run will resume. Related: [[diagnose-before-third-round]], [[fix-needs-commit]].
