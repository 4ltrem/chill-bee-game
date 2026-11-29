---
id: L18
title: "L18 · A lid \"fix\" was logged as done with no code change"
description: "A fix was logged as done with no code change"
date: 2026-11-08
cause: "Green checks, wrong result"
noticed: designer
prevention: code
status: "Code: fail-first, code-change gate"
---

# L18 · 2026-11-08 · A lid "fix" was logged as done with no code change

- **What broke:** the handoff said "lid fixed (designer confirmed)", but no lid code changed; T14.3 passed on the clipping build, and positional test IDs let the goal agent credit a new line from a passing sibling.
- **How noticed:** the designer played the exe and the lid still clipped: "a fix should always be committed".
- **Cause:** nothing checked that a "shown failing" test failed before the fix, nor that a bug fix changed code; the handoff was written from memory, not from git.
- **How fixed:** fail-first gate, code-change rule, run lock (D172); built-lines rule for positional IDs (`fcde905`); the lid test redone in `lid_shots.gd`.
- **Prevention:** the goal-agent gates and `test_goal_agent`; memory `fix-needs-commit`. Related: L1, L9.
