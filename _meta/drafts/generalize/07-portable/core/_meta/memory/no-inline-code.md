---
name: no-inline-code
description: No inline interpreter code (python -c, node -e, heredoc into an interpreter); put the code in a script and run it by path
type: feedback
guard: _tools/check.py rule 1 (no-inline-code), floor on committed scripts
---

Never run code inline through an interpreter. Put it in a script under `_tools/` and run `python -I _tools/<name>.py`, or use the search tool.

**Why:** every inline call needs the owner's approval in the permission prompt, and the code leaves no record to rerun or review.

**How to apply:** a one-off check becomes a small script with a docstring; reuse it next time. `check.py` refuses inline code at tool time; the floor refuses it in committed shell scripts and CI files.
