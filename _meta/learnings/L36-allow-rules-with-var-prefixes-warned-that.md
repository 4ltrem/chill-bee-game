---
id: L36
title: "L36 · Allow rules with `VAR=*` prefixes warned that they allow any command"
description: "Allow rules with env prefixes allowed any command"
date: 2026-11-17
cause: "Environment and platform"
noticed: check
prevention: open
status: "Open (flags added, unchecked)"
---

# L36 · 2026-11-17 · Allow rules with `VAR=*` prefixes warned that they allow any command

- **What broke:** the Claude Code console warned that each rule like `Bash(CB_TIME_SCALE=* python -I _tools/godot_run.py *)` "allows any command at the * in its value".
- **How noticed:** the warnings on the laptop's console (D223).
- **Cause:** test speed settings were passed as shell env prefixes (L17), so the allow rules had to wildcard the value.
- **How fixed:** CLI flags `--only`, `--time-scale`, `--skip-x1` in `godot_run.py`; the `VAR=` rules removed (`51b775d`).
- **Prevention:** the memory rule "never VAR= prefixes"; the branch is unmerged (Still open).
