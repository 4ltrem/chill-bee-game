---
name: edit-lines-only
description: Change only the lines that need it; never rewrite a whole existing file or run a script that reads and rewrites it
type: feedback
guard: _tools/check.py rule 2 (edit-lines-only), floor via check.py --staged
---

Change an existing file by editing only the lines that need it. No whole-file writes over an existing file, no `sed -i`, no redirect, `tee` or `Set-Content` onto an existing file.

**Why:** whole-file rewrites silently drop lines the owner wrote, make diffs unreadable, and were corrected more than twice, so the rule became a guard (two repeats → a guard, not another memory).

**How to apply:** use the agent tool's line-edit feature. A generated file is rewritten only by its own script (list it in `docs.generated`). `check.py` refuses the rest at tool time where the tool has hooks, and the pre-commit floor flags a commit that replaces most of a long file.
