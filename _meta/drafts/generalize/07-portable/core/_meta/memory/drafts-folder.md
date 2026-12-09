---
name: drafts-folder
description: "Unfinished work for a later session goes in the versioned drafts folder, never temp"
metadata:
  type: feedback
---

Unfinished work for a later session goes in _meta/drafts/<version>/ inside the repo, and the handoff links it. Throwaway output goes in the throwaway folder under the repo (paths.throwaway).

**Why:** Temp files vanish and the next session cannot find them.

**How to apply:** Name the folder after the version or job, put a short README line in each file's header saying what it is for, and link it from the handoff's Still open. Guard: _tools/check.py rule 4 (no writes outside the repo).
