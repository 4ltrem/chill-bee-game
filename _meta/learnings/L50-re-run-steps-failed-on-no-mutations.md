---
id: L50
title: "L50 · Re-run steps failed on \"no mutations to run\""
description: "Re-run steps failed on \"no mutations to run\""
date: 2026-11-22
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: check
prevention: code
status: "Code: item mutations fallback"
---

# L50 · 2026-11-22 · Re-run steps failed on "no mutations to run"

- **What broke:** T2.1, then T1.1/T1.2, stopped after 2 fix rounds each with green tests and `mutate: no mutations to run`.
- **How noticed:** the blackboard's mutation check, repeated across fix rounds.
- **Cause:** the step's check runs `mutate.py --since <step base>`. The goal's mutations had been committed before that base: by the orchestrator's mid-step checkpoint (`ff4abe5`), or by an earlier step of the same goal. So nothing counted as new.
- **How fixed / prevention:** `goal_agent.item_mutations()` (the other session, maigd-6a) runs the mutations named "<version> item <n> ..." for the batch's items when `--since` finds none. `goal_agent.mutated_tests()` passes the check when every own test is already named by a mutation. No checkpoints mid-step. Tests: `test_item_mutations_fallback`, the `mutated_tests` assert (73/73).
