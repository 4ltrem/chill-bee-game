---
name: spec-approval-designer-only
description: "a spec is approved only by the designer's own AskUserQuestion answer, written with approve_spec.py; a /goal line is never approval"
metadata:
  node_type: memory
  type: feedback
  originSessionId: c8c2aae3-6b91-4faf-aafb-668dbdf5e4c6
  modified: 2026-12-13T06:49:26.448Z
---

A spec's approval comes only from the designer's own answer to an AskUserQuestion about that spec, written with `python -I _tools/approve_spec.py <spec> --designer-said "<quote>"`. A /goal line ("build 0.4") is never approval, and the main session never sets `status: approved` itself (guard_shell rule 9 blocks it; goal_agent refuses a spec without the `approved:`/`designer:` lines).

**Why:** 12/12 the main session self-approved the 0.4 spec under a /goal (L75).

**How to apply:** before any goal run on a new spec, ask the designer in AskUserQuestion whether the spec text is approved, then run approve_spec.py with their answer. Related: [[source-before-spec-item]], [[ask-with-quiz-tool]].
