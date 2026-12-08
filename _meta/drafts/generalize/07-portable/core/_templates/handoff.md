---
name: session-handoff
description: "Where work stands (YYYY-MM-DD HH:MM): <one line>; read first"
metadata:
  type: project
---

Current state only. History lives in `_meta/sessions/*/decisions.md` and git. **Replace, don't append**: when a job ends, rewrite NEXT and Still open, and fold the "Newest" block into one line under Before.

**Newest (YYYY-MM-DD HH:MM): <job, one line>.** {What was done, with commits. What the last check said (counts, run folder). Anything running now.}

**Before:** {one line per earlier job still relevant; drop it once nothing below depends on it}

## NEXT
1. {the next job, with its owner from the route table and the command to start it}
2. {...}
3. {...}

## Still open
- {decisions the owner still has to make, each with where the question lives (vote page section, spec item, proposal)}
- {placeholders waiting for the next hands-on review}
- {drafts in `_meta/drafts/<version>/` and what they are for}

## Do not
- {anything a fresh session would plausibly do that would be wrong right now: a live run's locked files, a parked change}
