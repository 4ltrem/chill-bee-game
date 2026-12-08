---
name: drafts-folder
description: Unfinished work for a later session goes in _meta/drafts/<version>/, never temp; the handoff links it
type: feedback
guard: _tools/check.py rule 4 (outside-write)
---

Work a later session needs (plans, half-done analyses, prompts) goes in `_meta/drafts/<version>/`, and the handoff links it.

**Why:** temp folders are wiped and invisible to the next session, so the work had to be redone.

**How to apply:** name the folder after the version or job; link it from the handoff's NEXT or Still open. Related: [[repo-only]].
