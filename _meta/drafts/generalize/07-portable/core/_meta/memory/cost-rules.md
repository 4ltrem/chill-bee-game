---
name: cost-rules
description: "Keep costs down: scripts for heavy checks, sliced briefs, short replies, a fresh session per milestone"
metadata:
  type: feedback
---

Run heavy checks (tests, builds, renders) through scripts that return a summary, not raw logs. Slice every brief to the sections the task needs. Answer number-only questions with a probe script that takes values as arguments, not an agent per value. Cap agent replies near 150 words. Start a fresh session at each milestone, carrying state in the handoff.

**Why:** Cost came from reading raw logs and from long sessions, not from model choice; the owner approved the cuts after seeing a day's run log.

**How to apply:** Before briefing an agent, list the sections it needs and give only those. Before a long run, check that a script prints a summary. At a milestone boundary, rewrite the handoff and suggest a fresh session.
