---
name: test-speed-fixes
description: "After a small fix, run only the touched tests fast; full suites only at checkpoints"
metadata:
  type: feedback
---

After a small hand fix, run only the tests the change touches, in the project's fast time-scale mode, through the script-runner role. Run full suites once at a checkpoint, never after each edit. Pass options as flags, never as VAR=value shell prefixes.

**Why:** The owner does not want to wait an hour for tests; the rule was missed four or five times before it was written down.

**How to apply:** Name the tests that cover the changed lines and run only those. Keep a list of tests that cannot run fast and run those once at the checkpoint.
