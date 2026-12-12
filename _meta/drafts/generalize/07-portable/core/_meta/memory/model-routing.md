---
name: model-routing
description: Small admin tasks go to a cheap-tier subagent, never a model switch in the main session
type: feedback
---

Send small admin work (renames, index updates, simple lookups) to a subagent on the cheap tier instead of switching the main session's model.

**Why:** switching models mid-session reloads the context at the new rate and loses the thread; a cheap subagent costs less and keeps the main session intact.

**How to apply:** where the agent tool has no subagents, do the admin inline and keep it short. The main session's tier is `session.main_model_tier` in project.json.
