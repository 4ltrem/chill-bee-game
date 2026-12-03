---
name: link-evidence-lines
description: "when I say I checked or did something, cite the exact file:line where it shows"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 01c29f24-b6b1-4dab-bafc-2727dd6f066a
  modified: 2026-12-03T04:39:19.752Z
---

When I report that I checked or did something (a fact-check settled by hand, a match, a fix), I link the exact lines (`file:line` pairs, commit hashes) in the blackboard or report row where it shows. A summary alone isn't enough.

**Why:** the designer said so on 2026-12-02, settling 0.3.4 fact-check #2: "if you said you did something then link the line in the blackboard where you did that thing".

**How to apply:** an evidence cell lists one `file:line = file:line` pair per item checked, plus the commits involved. Related: [[fix-needs-commit]], [[look-before-done]].
