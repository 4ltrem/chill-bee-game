---
name: fix-needs-commit
description: Never record a bug as fixed without the commit that changed the code for it; a passing test alone is not a fix
type: feedback
---

A fix is "fixed" only when a commit changed the code that caused the bug, and the handoff or report names that commit. A green test, a ledger entry or an impression is not enough.

**Why:** a handoff once said a bug was fixed and confirmed, but no code had changed: the new test passed on the unchanged build and the bug was still there. The owner: "a fix should always be committed."

**How to apply:** before writing "fixed", look at the git log of the files that own the bug and cite the commit; a bug's test must fail on the current build before any fix counts. Related: [[look-before-done]].
