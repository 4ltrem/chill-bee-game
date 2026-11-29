---
id: L14
title: "L14 · Turn-cap alarm compared two different counters"
description: "The turn-cap alarm compared different counters"
date: 2026-11-08
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: orchestrator
prevention: code
status: "Code: model calls counted"
---

# L14 · 2026-11-08 · Turn-cap alarm compared two different counters

- **What broke:** the goal board flagged "20 turns with --max-turns 15" on Bob's 0.1.4 T14.4 fix 1 (16:46), so the cap looked broken.
- **How noticed:** the session handoff listed it as an open tooling issue.
- **Cause:** `call_line` checked the CLI's `num_turns` against the cap, but the cap counts model calls. That transcript has 10 model calls; the call that really reached the cap made 15 and ended `error_max_turns`.
- **How fixed:** `log_subagent.measure` counts model calls, `keep_transcript` records them, and `call_line` checks that count, not `num_turns`.
- **Prevention:** `test_goal_agent` asserts that `num_turns` above the cap with calls under it is not flagged.
