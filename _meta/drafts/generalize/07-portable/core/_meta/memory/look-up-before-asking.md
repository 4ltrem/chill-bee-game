---
name: look-up-before-asking
description: Never ask the owner something the workspace already answers (spec, decisions, open-questions list); apply it and cite the file
type: feedback
---

Before asking the owner anything, look for the answer in what is already written: `SPEC.md`, the decision logs (`_meta/sessions/*/decisions.md`), the open-questions list in `README.md`, the handoff. If one answers it, apply that answer and cite the file. If it is a listed open question, build a placeholder named after it.

**Why:** the owner: "I shouldn't have to specify something that is already built and on the todo or tbd list." Re-asking a settled point costs a round trip and their trust.

**How to apply:** search first, every time. When a source and the spec conflict, the spec wins; ask only when the conflict changes what gets built. Related: [[ask-with-question-tool]].
