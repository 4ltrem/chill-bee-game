---
id: L19
title: "L19 · The goal agent skipped real-time tests, so Quinn rewrote a test that never ran"
description: "Three rounds on a test that never ran"
date: 2026-11-08
cause: "Tests: slow, stale, weak or skipped"
noticed: designer
prevention: code
status: "Code: real-time bug tests run at ×1"
---

# L19 · 2026-11-08 · The goal agent skipped real-time tests, so Quinn rewrote a test that never ran

- **What broke:** Quinn spent three rounds (about 800k tokens) on T14.5, which was red from the start.
- **How noticed:** the designer: "800k wasted".
- **Cause:** the goal agent's routine run uses 6x speed, which skips real-time tests.
- **How fixed:** a real-time bug test also runs alone at normal speed for the fail-first check; a single-test log no longer counts as a suite run (`b4410cf`, `320fdb7`, `eb134fe`).
- **Prevention:** `test_goal_agent` cases.
