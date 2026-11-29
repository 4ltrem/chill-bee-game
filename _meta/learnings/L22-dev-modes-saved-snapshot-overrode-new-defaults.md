---
id: L22
title: "L22 · Dev mode's saved snapshot overrode new defaults"
description: "Dev mode's saved snapshot overrode new defaults"
date: 2026-11-08
cause: "Green checks, wrong result"
noticed: designer
prevention: code
status: "Code: saves only edits"
---

# L22 · 2026-11-08 · Dev mode's saved snapshot overrode new defaults

- **What broke:** the designer saw small combs in a current build ("an old version").
- **How noticed:** the designer's play-test; `dev_config.tres` held `frame_scale = 0.85` against the new 2.7.
- **Cause:** the Dev panel saved every value and laid the snapshot over the defaults on launch; tests and shots don't read it, so they looked right.
- **How fixed:** the file renamed; Dev mode saves only edited values (item 16, `b385d39`).
- **Prevention:** the Dev save test.
