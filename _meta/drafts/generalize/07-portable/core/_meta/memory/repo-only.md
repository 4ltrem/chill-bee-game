---
name: repo-only
description: "Write only inside the repo; reading elsewhere is fine; repo-relative paths in shell commands"
metadata:
  type: feedback
---

Write only inside the project folder; reading elsewhere is fine. In shell commands use repo-relative paths: no leading cd into the repo, no absolute path that points inside it.

**Why:** Files written to temp or outside the repo vanished and the next session could not find them; absolute paths and cd prefixes trip permission checks.

**How to apply:** Work the next session needs goes in the drafts folder; throwaway output goes in paths.throwaway. Guard: _tools/check.py rule 3 (repo-relative paths) and rule 4 (repo-only writes).
