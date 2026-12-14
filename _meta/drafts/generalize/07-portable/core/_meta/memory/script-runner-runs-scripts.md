---
name: script-runner-runs-scripts
description: "Test, build and capture scripts run only through the script-runner role"
metadata:
  type: feedback
---

Test, build, mutation and capture scripts are run only by the script-runner role, dispatched by the main session, which reads its summary. The main session and other roles do not run them directly.

**Why:** A model reading raw logs cost a fifth of one day's plan, and a run through the wrong agent cost nearly a million tokens.

**How to apply:** Dispatch the script-runner role with the exact commands. If your tool cannot dispatch, start a fresh session as the runner. Guard: _tools/check.py rule 7 (restricted scripts run only as an allowed role; set guard.restricted_scripts in _tools/project.json).
