---
id: L55
title: "L55 · Oscar stopped at the first real task in every session that ran him"
description: "Oscar stopped at the first real task every session"
date: 2026-11-23
cause: "Process and the human loop"
noticed: designer
prevention: code
status: "Code: operator retired, context guard"
---

# L55 · 2026-11-23 · Oscar stopped at the first real task in every session that ran him

- **What broke:** each 11/21 session that ran Oscar (`claude --agent operator`) stopped at its first real task: `cf1cdb1b` ("Opus session only: these change loop scripts"), `e8567c58` (the merge was synthesis), `f5b02912` (a designer stop, then about 8 stop-hook turns).
- **How noticed:** the designer kept switching from the operator session to an Opus one.
- **Cause:** `operator/escalate.md` hands loop changes, synthesis and trade-offs to Opus, which is most of the designer's work, and each hand-off meant a new session. The cost Oscar was built against (cache re-reads of a growing context) comes from session length, not from the model running the flow.
- **How fixed:** Oscar retired (`.claude/agents/operator.md` deleted, roster row gone, `operator/` kept as history). The Opus main session keeps its own flow: a Session flow section in `AGENTS.md`, the `/next` skill to pick one job per session, and `_tools/context_guard.py` (PostToolUse + UserPromptSubmit), which tells the session to rewrite the handoff and ask for /clear at 50% and 75% of the window.
- **Prevention:** `test_generate.py` `test_context_guard_warns_once_per_threshold` and `test_settings_wire_the_context_guard`; `consistency.py` (no roster row without a definition, no definition without a route).
