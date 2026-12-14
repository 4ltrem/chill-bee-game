---
name: model-routing
description: "Small admin tasks go to a cheaper-model helper, not a model switch"
metadata:
  type: feedback
---

Send small, self-contained admin tasks to a cheaper-tier helper or role instead of switching the main session's model.

**Why:** Switching the main model mid-session loses cached context and the owner's setup; a cheap helper is enough for small work.

**How to apply:** Cut the task into a brief with its files and its one result. Use the tier named in the role's definition (see roles/ and _meta/team.md).
