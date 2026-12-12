---
name: one-votes-page
description: Every choice with two or more acceptable answers becomes a section of the one local votes page; never a new page; apply nothing until picked
type: feedback
guard: _tools/check.py rule 5 (one-votes-page)
---

When a choice has two or more acceptable answers (a look, an asset, a number that changes a look, a passage too long for a question preview), add it as a new section of the one votes page (`python -I _tools/compare_page.py add ...`, served by `python -I _tools/votes_server.py`): at most 9 options, 3 columns, yes / maybe / no plus a note. Apply nothing until the owner picks.

**Why:** the owner: "It's hard for me as a human to decide without a visual." Separate pages scattered the votes; oversized images were rejected.

**How to apply:** start from real renders of what exists and draw only the new thing; restate the pick before applying it. Votes are read from the page's saved files, never from memory.
