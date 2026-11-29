---
id: L30
title: "L30 · The `/goal` stop hook kept firing after the designer said \"stop\""
description: "The `/goal` hook kept firing after \"stop\""
date: 2026-11-09
cause: "Process and the human loop"
noticed: designer
prevention: rule
status: "Rule: say once, then one-line replies"
---

# L30 · 2026-11-09 · The `/goal` stop hook kept firing after the designer said "stop"

- **What broke:** the designer stopped the UI work mid-turn; the goal judge re-sent "condition not met" six times while the session stayed paused.
- **How noticed:** six identical hook messages in a row.
- **Cause:** the `/goal` condition ("design created for the UI…") was still false, and the hook has no notion of a stop request.
- **How fixed:** the session kept honouring the stop and pointed to `/goal clear`; the designer then set a new direction.
- **Prevention:** when the designer says stop under an active `/goal`, say once that the hook will loop until `/goal clear` or "continue", then answer each hook message in one line (L23 is the same family: conditions holding human steps).
