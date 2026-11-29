---
id: L7
title: "L7 · Design Votes cards tied clicks to the wrong option (Round 8)"
description: "Vote buttons voted for another card"
date: 2026-11-07
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: designer
prevention: code
status: "Code: duplicate IDs refused"
---

# L7 · 2026-11-07 · Design Votes cards tied clicks to the wrong option (Round 8)

- **What broke:** buttons voted for another card.
- **How noticed:** designer: "some of the buttons link to another cell".
- **Cause:** `compare_page.py add` gave every question every option, so card IDs repeated; later, spaces and `%` in vote IDs made the db drop votes.
- **How fixed:** options per question; IDs slugified.
- **Prevention:** `compare_page.py` refuses a page with two cards sharing an ID.
