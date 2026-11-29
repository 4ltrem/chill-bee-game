---
id: L60
title: "L60 · The doc gate was off on this machine"
description: "The doc gate was off on the second machine"
date: 2026-11-26
cause: "Environment and platform"
noticed: check
prevention: code
status: "Code: `end_of_day.py prep` refuses"
---

# L60 · 2026-11-26 · The doc gate was off on this machine

- **What broke:** end of day's setup check found `core.hooksPath` unset on the designer's second machine, so `.githooks/pre-commit` (consistency and links) had not run on its commits.
- **How noticed:** `end_of_day.py prep` stopped at `FAIL setup: core.hooksPath is not .githooks`.
- **Cause:** `core.hooksPath` is local git config; it does not travel with the repository, and this machine's clone was not set up through the end-of-day step 0.
- **How fixed:** `git config core.hooksPath .githooks`; the day's commit now runs the gate.
- **Prevention:** `end_of_day.py prep` already refuses to go on without it. Still open: commits made between end-of-day runs on a fresh clone skip the gate.
