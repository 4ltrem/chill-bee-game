---
name: generalize-universal
description: "the generalize sub-project must produce a package usable by any coding agent, not just Claude Code"
metadata:
  node_type: memory
  type: project
  originSessionId: aaae9cd8-7b37-4571-8dcd-0084585bff6c
  modified: 2026-12-03T05:13:30.392Z
---

The generalize sub-project (`_meta/drafts/generalize/`) must work with any agent tool (Claude Code, Kilo Code, Codex, Cursor and others), not only Claude Code. Decided 2026-12-03.

**Why:** the designer wants to bring the system to other agents; Kilo Code has no hooks, so a Claude-only package lost its enforcement there.

**How to apply:** structure is core (AGENTS.md, `.agents/skills/`, neutral roles, `_tools/check.py`) + enforcement floor (git pre-commit, CI) + thin generated adapters per tool. No adapter holds logic. Prompt: `_meta/drafts/generalize/extract-tools-prompt.md`.
