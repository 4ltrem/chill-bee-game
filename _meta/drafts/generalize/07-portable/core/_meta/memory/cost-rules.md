---
name: cost-rules
description: Mechanical work by script, sliced briefs, short replies, a fresh session per milestone
type: feedback
---

Do mechanical work (tests, builds, sweeps, counts) with scripts, not model turns. Give each agent only the slice of context its task needs. Keep replies to `session.reply_words` words (project.json). Start a fresh session per milestone or job.

**Why:** session length, not model tier, drove most of the cost; the owner approved these cuts together.

**How to apply:** a step done by hand twice becomes a script; briefs quote rows, not whole files; the work goes in files the owner reads in the editor.
