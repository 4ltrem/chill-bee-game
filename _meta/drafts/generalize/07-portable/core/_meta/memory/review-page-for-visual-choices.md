---
name: review-page-for-visual-choices
description: "Put every visual choice on one local review page with real renders; never publish it as a hosted page"
metadata:
  type: feedback
---

Every creative choice with a look, every asset choice (audio too) and every numeric visual change (scale, offset, size) becomes a section of the one local review page, with real renders side by side and a yes/maybe/no plus a note. Never publish it as a separate hosted page or a new page per choice.

**Why:** It is hard for a human to decide a visual question without seeing it; separate pages, oversized images and missing renders were corrected six times.

**How to apply:** Use the project's review-page script to add a section (at most nine images, three columns, compact). Read the owner's votes from the page's mirror files. Guard: _tools/check.py rule 5 (files listed in guard.no_publish are never published).
