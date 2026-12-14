---
name: prefer-posix-shell
description: "Use one POSIX shell with Unix tools; search with the search tool, not a shell cmdlet"
metadata:
  type: feedback
---

Use one POSIX shell with Unix tools (tail, grep, env VAR=x) for shell work, and avoid shell-specific cmdlets. To search files use the tool's dedicated search tool, not a filter over shell output.

**Why:** The owner works across machines and asked for one shell habit: Unix tools and the dedicated search tool.

**How to apply:** Reach for the search tool first, then a Unix command. If your tool has only a Windows shell, say so once and ask which to use.
