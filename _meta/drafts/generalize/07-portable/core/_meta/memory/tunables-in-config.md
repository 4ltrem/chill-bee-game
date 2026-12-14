---
name: tunables-in-config
description: "Keep every tunable value in one config file; write tests from the spec; start placeholders conservative"
metadata:
  type: feedback
---

Keep every tunable value in one config file the owner can change live, and give every spec an in-product developer mode. Write tests from the spec before or alongside the code. Start placeholder values conservative (slow rather than fast).

**Why:** Numbers buried in code cannot be tuned by the owner, and fast placeholders hide pacing problems.

**How to apply:** Before writing a number into code, put it in the config with a comment naming its spec line.
