---
name: look-before-done
description: Never call a visual change done on passing tests alone; look at a fresh render and compare it with the approved reference
type: feedback
---

A change to anything the owner looks at is done only after a fresh render (or screenshot, or page) was compared with the approved reference, side by side.

**Why:** tests check what they were written to check; changes that passed every test still looked wrong to the owner, who reviews by looking, not reading.

**How to apply:** render, compare with the picked option, and say what you compared in the report. Related: [[fix-needs-commit]], [[one-votes-page]].
