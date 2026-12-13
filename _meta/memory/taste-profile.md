---
name: taste-profile
description: "Overnight design calls follow TASTE.md; level 1 = reversible calls only, each logged + a 'taste pick' Design Votes section; promotion at 20 calls / 85% per domain on the designer's yes"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 360bbc89-4ab6-4d2e-a582-f26869cb60bd
  modified: 2026-12-13T07:01:37.807Z
---

Unattended runs decide design calls with [TASTE.md](../../TASTE.md), never by guessing. Level 1 (from 2026-12-13) covers reversible calls only. Each call is logged in `_meta/taste-calibration.csv` and gets a Design Votes section marked `taste pick`. A domain moves to level 2 after 20 calls at 85% or more matching the designer, and only when the designer says yes.

**Why:** the designer asked 12/13 for a taste model so overnight runs stop less. They chose "start with level 1, then level 2 when proven", TASTE.md plus a judge agent, and calibration on their own picks.

**How to apply:** before stopping a run on a design question, check TASTE.md. Decide only what level 1 allows and cite the rule numbers. Escalate when no rule covers the call. When the designer makes a call by hand, log the profile's would-be pick. Related: [[ab-comparison-page]], [[spec-approval-designer-only]].
