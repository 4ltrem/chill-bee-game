---
name: session-handoff
description: "Where work stands (YYYY-MM-DD): <one line>; read first"
metadata:
  type: project
---

Current state only. History lives in `_meta/sessions/*/decisions.md` and git. **Replace, don't append**: when a job ends, rewrite NEXT and Still open before anything else, and fold the "Newest" block into one line under Before. When the context guard warns, finish the current step, rewrite this file and ask the owner to start a fresh session. Paste the facts block from `python -I _tools/status.py --markdown` rather than writing facts by hand.

**Newest (YYYY-MM-DD): <job, one line>.** <What was done, with commits. What the last check said. Anything running now.>

**Before:** <one line per earlier job still relevant; drop it once nothing below depends on it>

## NEXT

1. <the next job, with its owner from the route table in AGENTS.md and the command to start it>

## Still open

- <decisions the owner still has to make, each with where the question lives>
- <placeholders waiting for the next hands-on review>
- <drafts in `_meta/drafts/<version>/` and what they are for>

## Do not

- <anything a fresh session would plausibly do that is wrong right now: a live run's locked files, a parked change>
