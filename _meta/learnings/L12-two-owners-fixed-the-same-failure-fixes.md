---
id: L12
title: "L12 · Two owners fixed the same failure; fixes moved what was meant to stay"
description: "Two owners fixed the same failure"
date: 2026-11-08
cause: "Agents working outside their brief"
noticed: designer
prevention: code
status: "Code: one owner per round, scope check"
---

# L12 · 2026-11-08 · Two owners fixed the same failure; fixes moved what was meant to stay

- **What broke:** item 14 fix rounds: Patricia and Bob both removed the same 30° cell turn; a lid fix asked to change only the end also moved the open pose; ForkIcon regressed.
- **How noticed:** designer play-test and the lid votes (`game/reports/votes/lid-close/round-1/decisions.json`).
- **Cause:** `fix_briefs` sent the same full report to every owner in parallel, and nothing pinned what the item said stays.
- **How fixed:** one code owner per fix round (the folder the failure names, else Patricia and Bob take turns); briefs say "change only what a failing row names"; a `scope` check lists files a round changed outside its owner's folder and hands them on; Quinn writes a keep test for what a play-test line says stays.
- **Prevention:** `test_goal_agent`: one-owner, scope and brief assertions.
