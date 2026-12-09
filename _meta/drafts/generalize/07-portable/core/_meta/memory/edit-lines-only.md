---
name: edit-lines-only
description: "Change only the lines that need changing; no whole-file rewrites"
metadata:
  type: feedback
---

Change only the lines that need changing, with the tool's targeted edit. No whole-file rewrite scripts, no in-place sed, no shell redirects or tee onto an existing file, and no whole-file write over an existing file (new files are fine; the memory folder is replaced whole by design).

**Why:** Whole-file rewrites hide what changed, can flip line endings, and overwrite edits made in parallel by agents or the other machine; the owner asked for it after watching several.

**How to apply:** One targeted edit per change, in parallel when independent. Brief agents with line ranges to read. Guard: _tools/check.py rule 2 (edit-lines-only; the staged-diff form refuses a file that lost most of its lines, and ALLOW_REWRITE=1 lets a real rewrite through).
