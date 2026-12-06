---
name: diagnose-before-third-round
description: "After two failed automatic fix rounds on a goal, the main session diagnoses the cause itself; no third blind agent round"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 04194cd8-629a-4489-8d4f-d499dfa3f64d
  modified: 2026-12-03T05:16:26.068Z
---

When a goal has failed two automatic fix rounds, the main session stops sending agents. It reads the code, the state and the test log, then either makes the fix itself or writes a brief that names one cause. It never starts another agent round that guesses.

**Why:** the designer chose "I diagnose, then 1 fix" and "one more diagnosis" over re-running rounds, accepting the gap or dropping the check (D259, 2026-11-22; D245: "keep going" overrides the twice-failed stop, never a designer stop). Learnings L54, L64 and L65 record rounds that guessed and drove off-scope edits.

**How to apply:** on a second failed round, read the failing test and the code it hits before any new Agent call. Hand fixes then follow [[test-speed-fixes]] (Rex: `start` + `unit --only <names> --time-scale 6`) and [[fix-needs-commit]].
