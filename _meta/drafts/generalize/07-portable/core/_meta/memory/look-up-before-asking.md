---
name: look-up-before-asking
description: "Search the design files, decisions and open-items list before asking the owner"
metadata:
  type: feedback
---

Before asking the owner anything, search the source of truth, the decision logs, the handoff and the open-items list. If the answer is there, apply it and cite the file. When a source and the spec conflict, the spec wins; ask only when the conflict changes the build. A listed open item becomes a named placeholder, not a question.

**Why:** The owner should not have to specify something that is already built, drawn or listed; asking it again twice cost trust and a stopped run.

**How to apply:** Search the shelves first. In an automated run, take the placeholder, log it for the owner's next hands-on review and go on.
