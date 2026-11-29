---
id: L4
title: "L4 · Quinn's mutate run took an hour (D89)"
description: "A mutation run took an hour"
date: 2026-11-05
cause: "Tests: slow, stale, weak or skipped"
noticed: unknown
prevention: code
status: "Code: per-mutation test list"
---

# L4 · 2026-11-05 · Quinn's mutate run took an hour (D89)

- **Cause:** each of 8 mutations reran all 110 unit tests.
- **Fix:** `CB_ONLY=<expect list>` per mutation: ~36 s.
- **Prevention:** `test_generate` covers `mutate.py`'s CB_ONLY.
