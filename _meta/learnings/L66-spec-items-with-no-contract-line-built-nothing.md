---
id: L66
title: "L66 · 0.3.3 items 20-28 had no Contract line, so only Quinn ran and C23 built nothing"
description: "Change items with no owner line held twice with no build"
date: 2026-12-02
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: orchestrator
prevention: open
status: "Open: spec_lint FAIL for a change item with no Patricia/Bob Contract line (planner job, 0.3.3 drafts)"
---

# L66 · 2026-12-02 · 0.3.3 items 20-28 had no Contract line, so only Quinn ran and C23 built nothing

- **What broke:** the 0.3.3 run held on C23 twice: "the agents changed no file ... answer by editing the spec item". Only Quinn was briefed; Patricia and Bob never ran. The plan listed C20-C28 with `cost 0.0 ()`, no owners.
- **How noticed:** orchestrator, reading the blackboard after the second hold (the first was read as a vague spec item and answered with a method, which did not help).
- **Cause:** `goal_agent.py` takes a change goal's owners only from the spec's `## Contract` lines that name its item number (`goal["owners"]` filled at lines ~418-441). Items 20-28 were added after the Contract was written and got no line. `spec_lint.py` checks wording, not owner coverage, and the fact-check checks claims, not owners.
- **How fixed:** Contract lines for items 20-28 (Patricia: 20, 21, 23-28; Bob: 23, 24) added to `game/specs/0.3.3-playtest-fixes.md`; `--plan` then showed owners for all but C22 (test-only, Quinn is right).
- **Prevention:** open. `spec_lint.py` should FAIL a `## Changes` item that no Patricia or Bob Contract line names (unless marked test-only), and `goal_agent.py --plan` output with `cost 0.0 ()` on a change goal should be a STOP before the first step.
