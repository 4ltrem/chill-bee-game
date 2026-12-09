---
name: spec-consistency
description: "Before adding a check line to a spec, search it for the same object and fix contradictions in the same edit"
metadata:
  type: feedback
---

Before adding a check line to a spec, search the spec for every line about the same object or view and fix contradictions in the same edit.

**Why:** A new line that contradicted an old one went unnoticed until a run built the wrong thing.

**How to apply:** Search for the object's name and its synonyms; fix or delete the older line in the same edit. A spec lint script, if the project has one, also runs at pre-commit.
