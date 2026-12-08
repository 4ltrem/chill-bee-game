---
id: L57
title: "L57 · C7 was committed green past the spec's vote STOP"
description: "C7 committed green past the spec's vote Stop:"
date: 2026-11-24
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: orchestrator
prevention: code
status: "Code: goal_agent.py spec_stop(); an unbuilt change whose item says **Stop:** waits for the designer until answered in place; test test_a_spec_stop_holds_an_unbuilt_change_until_answered"
---

# L57 · 2026-11-24 · C7 was committed green past the spec's vote STOP

- **What broke:** 0.3.2 item 7 says "**Stop:** the designer's pick" (Milo's two variants per upgrade on Design Votes) before the build. goal_agent briefed Bob and Patricia anyway and committed C7 green (`b0f3a7d`) with empty `PreviewTile`s. Bob refused to invent models and asked whether the vote should run first.
- **How noticed:** the main session read the C7 step on the blackboard after the run stopped on C9.
- **Cause:** not traced yet. goal_agent stops on a `(designer)` row with no visual value and on a fix round's unvoted visual number, but it seems to read no "**Stop:**" sentence in a spec item.
- **How fixed:** open. The designer chose Milo's vote next (11/24); the pick fills the tiles.
- **Prevention:** code (2026-12-08, `_meta/drafts/0.4/plan-goal-agent-learnings-scan.md`): `parse_spec()` reads each change item's `**Stop:**` text (`spec_stop()`), and `gaps()` makes an unbuilt goal with one ambiguous, with the Stop as its question, so the run builds the rest and then waits (Process 1). The designer lifts it by writing `(answered: ...)` or `(picked: ...)` after the Stop in the item. Test `test_a_spec_stop_holds_an_unbuilt_change_until_answered`.
