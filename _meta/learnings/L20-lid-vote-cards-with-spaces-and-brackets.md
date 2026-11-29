---
id: L20
title: "L20 · Lid vote cards with spaces, % and brackets in their IDs saved no votes"
description: "Vote IDs with spaces saved no votes"
date: 2026-11-08
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: designer
prevention: code
status: "Code: safe IDs"
---

# L20 · 2026-11-08 · Lid vote cards with spaces, % and brackets in their IDs saved no votes

- **What broke:** the designer voted on the lid section but no votes were stored.
- **How noticed:** "read my votes" found none for the lid.
- **Cause:** card IDs like `lid-close-r1-Before 0% (open)`; the store silently rejects spaces, `%` and brackets.
- **How fixed:** `compare_page.py` turns every card ID into a safe one; the page was republished and the designer voted again.
- **Prevention:** the safe-ID conversion in `_tools/compare_page.py`.
