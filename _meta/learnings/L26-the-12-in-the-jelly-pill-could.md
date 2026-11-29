---
id: L26
title: "L26 · The \"12\" in the Jelly pill could not be selected on the canvas"
description: "A number on the canvas could not be selected"
date: 2026-11-09
cause: "Design canvas work"
noticed: designer
prevention: rule
status: "Rule: every text its own element"
---

# L26 · 2026-11-09 · The "12" in the Jelly pill could not be selected on the canvas

- **What broke:** the designer could not swap the number and the icon, because the "12" had no element of its own.
- **How noticed:** "can't find the element for 12".
- **Cause:** the number was a bare text node inside the button.
- **How fixed:** every variant pill puts the 12, the icon and the + in separate elements.
- **Prevention:** `UI_DESIGN.md` canvas rule: every piece of text is its own element.
