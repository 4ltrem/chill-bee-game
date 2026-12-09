---
name: no-inline-code
description: "Run repo scripts by path; never inline interpreter code"
metadata:
  type: feedback
---

Run repo scripts by path (python -I _tools/<name>.py). Never run inline interpreter code: an interpreter's inline-code flag, or a heredoc piped into an interpreter. Use the search tool for searches.

**Why:** Inline code makes the owner approve every call; it was the correction that kept coming back, four times in four days.

**How to apply:** If a one-off needs code, write a script file under _tools/ or the drafts folder and run it by path. Guard: _tools/check.py rule 1 (no-inline-code).
