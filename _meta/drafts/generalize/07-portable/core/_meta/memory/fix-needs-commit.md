---
name: fix-needs-commit
description: "A bug is fixed only when a commit changed its cause; a green test alone is not a fix"
metadata:
  type: feedback
---

Never say a bug is fixed without the commit that changed the code that caused it, and cite that commit in the handoff. A bug's test must fail on the old version before the fix counts.

**Why:** A fix logged as done with no code change, written into the handoff from memory, cost a day; a green test or a ledger line is not a fix.

**How to apply:** Before writing 'fixed', look up the change in the git log and name the hash. Commit work in progress at every stop so a fix never lives only in the working tree.
