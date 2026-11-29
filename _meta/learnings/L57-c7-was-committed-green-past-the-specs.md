---
id: L57
title: "L57 · C7 was committed green past the spec's vote STOP"
description: "C7 committed green past the spec's vote Stop:"
date: 2026-11-24
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: orchestrator
prevention: open
status: "Open"
---

# L57 · 2026-11-24 · C7 was committed green past the spec's vote STOP

- **What broke:** 0.3.2 item 7 says "**Stop:** the designer's pick" (Milo's two variants per upgrade on Design Votes) before the build. goal_agent briefed Bob and Patricia anyway and committed C7 green (`b0f3a7d`) with empty `PreviewTile`s. Bob refused to invent models and asked whether the vote should run first.
- **How noticed:** the main session read the C7 step on the blackboard after the run stopped on C9.
- **Cause:** not traced yet. goal_agent stops on a `(designer)` row with no visual value and on a fix round's unvoted visual number, but it seems to read no "**Stop:**" sentence in a spec item.
- **How fixed:** open. The designer chose Milo's vote next (11/24); the pick fills the tiles.
- **Prevention:** open: a planner job for goal_agent to stop before a change whose spec text holds a designer **Stop:**, with a test on the fixture.
