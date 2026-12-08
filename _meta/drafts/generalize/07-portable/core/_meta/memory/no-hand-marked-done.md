---
name: no-hand-marked-done
description: Never hand-mark something done or add test-only marks to make a check pass; expect the FAIL and let the scripted run decide
type: feedback
---

Never mark a goal, item or check as done by hand, and never add a special mark, flag or exception whose only purpose is to make a check pass.

**Why:** a check that can be talked past stops meaning anything; the owner relies on scripted verdicts precisely because they cannot be argued with.

**How to apply:** if a check fails, report the FAIL and its cause; fix the cause or ask. If the check itself is wrong, propose changing the check, openly.
