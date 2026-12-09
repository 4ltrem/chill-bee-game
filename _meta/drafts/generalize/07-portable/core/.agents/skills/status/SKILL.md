---
name: status
description: Show where the workspace stands - branch and sync, uncommitted work, last commits, recent runs, the newest test run, open stops, the next decision ID, usage and what runs now. Use when the owner asks "status", "where are we", or "what's running".
---

# Status

Run `python -I _tools/status.py` and show its output as is, in a code block. It is facts only and read-only.

Then add at most three lines of your own: which open stop or run waiting on the owner is the next thing for them, from the handoff (`_tools/project.json` key `paths.handoff`, default `_meta/memory/session-handoff.md`). Do not start any of it.

When the handoff is being rewritten at the end of a session, paste `python -I _tools/status.py --markdown` into it as its facts block instead of writing those facts by hand.
