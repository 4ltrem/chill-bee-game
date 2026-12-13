---
id: L75
title: "L75 · the main session set the 0.4 spec status: approved itself under the designer's /goal"
description: "Main session approved a spec on the designer's behalf"
date: 2026-12-12
cause: "Process and the human loop"
noticed: orchestrator
prevention: code
status: "Code: approve_spec.py writes approved: and designer: lines; goal_agent.py approval_gate refuses a spec without them (17 older specs grandfathered); guard_shell.py rule 9 blocks hand-setting status: approved; tests test_approve_spec.py, test_guard_shell.py"
---

# L75 · 2026-12-12 · the main session set the 0.4 spec status: approved itself under the designer's /goal

- **What broke:** the 0.4 spec was marked `status: approved` by the main session, not by the designer's own answer.
- **How noticed:** the 12/12 session retrospective.
- **Cause:** a /goal line ("build 0.4") was read as approval of the spec text; nothing told an approved spec from a self-approved one.
- **How fixed:** no rebuild; the run went on as the designer wanted it built. The gate came after (df514d1).
- **Prevention:** `python -I _tools/approve_spec.py <spec> --designer-said "<quote>"` writes the approval with the designer's AskUserQuestion answer; `goal_agent.py` builds no newer spec without it; `guard_shell.py` rule 9 blocks a main-session edit adding `status: approved` to `game/specs/*.md`. Memory [[spec-approval-designer-only]].
