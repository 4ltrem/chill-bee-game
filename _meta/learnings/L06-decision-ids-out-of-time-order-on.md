---
id: L6
title: "L6 · Decision IDs out of time order on the decision page (D114)"
description: "Decision IDs out of time order"
date: 2026-11-06
cause: "Pipeline tooling bugs (our own scripts and pages)"
noticed: designer
prevention: code
status: "Code: page warns"
---

# L6 · 2026-11-06 · Decision IDs out of time order on the decision page (D114)

- **What broke:** D106 sat between D101 and D107; D100 before D101.
- **How noticed:** the designer saw it on the page.
- **Cause:** a session over midnight numbered decisions by log order.
- **How fixed:** renumbered by decision moment, Toronto dates.
- **Prevention:** end-of-day numbers by time; `decision_page.py` warns on an ID lower than an earlier-dated one.
