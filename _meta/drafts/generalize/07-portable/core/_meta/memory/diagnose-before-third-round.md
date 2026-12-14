---
name: diagnose-before-third-round
description: "After two failed automatic fix rounds on one goal, diagnose before a third"
metadata:
  type: feedback
---

After two failed automated fix rounds on one goal, stop launching agents: read the code and the failing output, then make one fix yourself or brief one named cause. No third blind round.

**Why:** Alternating owners ignored replies that named the real owner, and fixers guessed at failures that were visible in the tests; rounds cost tokens without progress.

**How to apply:** Count rounds on the run board. At round two, read the failing log's first error and the code it names, write the one-line diagnosis, then fix it (a small clear cause) or send it to the owning role with the cause.
