---
id: L24
title: "L24 · A commit to `main` from a worktree failed the hooks and the push hung"
description: "A worktree commit failed the hooks, the push hung"
date: 2026-11-08
cause: "Environment and platform"
noticed: check
prevention: code
status: "Code: push command with timeout"
---

# L24 · 2026-11-08 · A commit to `main` from a worktree failed the hooks and the push hung

- **What broke:** the first commit on a worktree from `origin/main` ran the milestone branch's pre-commit check, which calls `contract_check.py` that `main` does not have; `git push` hung over two minutes on a hidden login prompt.
- **How noticed:** the commit was rejected and the push never returned; the designer logged in and the retry went through.
- **Cause:** the hooks path setting points at the milestone branch's hooks; Git Credential Manager prompts non-interactively.
- **How fixed:** `-c core.hooksPath=.githooks` on the commit, `GCM_INTERACTIVE=never` on the push.
- **Prevention:** `_tools/commit_main.py` (2026-11-21, queue #7), then retired the same day: milestone branches were dropped (designer, 2026-11-21), so every commit is on `main` with one gate. The push rule stays in the end-of-day skill: `env GCM_INTERACTIVE=never timeout 90 git push`.
