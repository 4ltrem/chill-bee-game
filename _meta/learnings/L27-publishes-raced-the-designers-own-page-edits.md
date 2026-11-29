---
id: L27
title: "L27 · Publishes raced the designer's own page edits"
description: "Publishes raced the designer's own page edits"
date: 2026-11-09
cause: "Design canvas work"
noticed: check
prevention: rule
status: "Rule: read, edit, publish per change"
---

# L27 · 2026-11-09 · Publishes raced the designer's own page edits

- **What broke:** two publishes were refused and four warned that a page save had landed minutes earlier; the designer was moving sliders and nudging elements while the orchestrator edited the same files.
- **How noticed:** the Artifact tool's refusal and "saved from the artifact's page" warnings.
- **Cause:** editing local copies read several minutes earlier.
- **How fixed:** read the live file right before each edit, diff it against the local copy, re-apply the change on the live version, then publish.
- **Prevention:** `UI_DESIGN.md` canvas rule: read → edit → publish in one step per change; never resend an older copy.
