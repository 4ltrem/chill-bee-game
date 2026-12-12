---
name: status
description: Show where the workspace stands - branch and sync, uncommitted work, last commits, loop runs, the newest test run, open STOPs, the next decision ID, usage where the agent tool reports it, and what runs now. Use when the owner asks "status", "where are we", "what's running", or runs /status.
---

# Status

Run `python -I _tools/status.py` and show its output as is, in a code block. It is facts only and read-only.

Then add at most three lines of your own: which open STOP or `waiting-owner` run is the next thing for the owner, from the handoff (`session.handoff` in `_tools/project.json`). Do not start any of it.

When the handoff is rewritten at the end of a job, paste `python -I _tools/status.py --markdown` into it as its facts block instead of writing those facts by hand.
