---
id: L21
title: "L21 · The orchestrator and Quinn ran scripts themselves"
description: "The orchestrator and Quinn ran scripts themselves"
date: 2026-11-08
cause: "Agents working outside their brief"
noticed: designer
prevention: code
status: "Code: guard rule 7 (Rex only)"
---

# L21 · 2026-11-08 · The orchestrator and Quinn ran scripts themselves

- **What broke:** the main session ran the unit suite and lid test in its own Bash, and Quinn's briefs had him run his own tests (974k tokens, 38 turns); Rex had no script for the lid shots.
- **How noticed:** the designer: "rex is supposed to run scripts".
- **Cause:** a memory-only rule the orchestrator and briefs didn't follow, and no `lid` suite.
- **How fixed:** Quinn's briefs no longer say to run tests (`b9f9347`); `godot_run.py lid` and `fixture` suites.
- **Prevention:** the brief assertion in `test_goal_agent`; for every session and agent, `guard_shell.py` rule 7 (2026-11-21, queue #6): the Godot test, build, mutation and shot scripts are refused in any shell but Rex's (`agent_type` script-runner), checked live both ways.
