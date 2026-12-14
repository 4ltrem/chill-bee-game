---
name: ask-in-question-tool
description: "Put open questions to the owner in the structured question tool, never as a text list"
metadata:
  type: feedback
---

Put open questions to the owner in the structured question tool whenever your tool has one (AskUserQuestion in Claude Code, `question` in Kilo): a few questions at a time, the recommended option first, a preview on each option, each question self-contained. If there is no such tool, use one short message of numbered options in the same order.

**Why:** A text list at the end of a reply is slow to answer, and a question form without previews was rejected: the owner decides by seeing what each option leads to.

**How to apply:** Before asking, search the files (see look-up-before-asking). Ask only what the files do not answer, at most four questions at once. Never bury a decision question in a long report.
