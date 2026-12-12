---
name: repo-only
description: Write only inside the repo; reading outside is fine; moving or deleting outside files needs a yes; no cd prefix or absolute repo paths
type: feedback
guard: _tools/check.py rules 3 (repo-only) and 4 (outside-write)
---

Write only inside the project folder. Reading outside is fine; moving or deleting anything outside needs the owner's yes. Run commands from the repo root with repo-relative paths: no leading `cd` into the repo, no absolute path into it.

**Why:** work written to temp or scratch space is lost to the next session, and absolute paths trip permission checks so every call needs approval.

**How to apply:** throwaway output goes in `paths.throwaway`, unfinished work in [[drafts-folder]]. `check.py` refuses outside writes and `cd` prefixes where the tool has hooks; the floor cannot see outside writes (CAPABILITIES.md).
