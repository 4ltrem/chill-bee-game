---
name: terminal-scroll-fix
description: "VS Code terminal scroll/Esc/keypad Enter broken in Claude Code - keep tui default, fork background-job sessions"
metadata:
  node_type: memory
  type: reference
  originSessionId: c333822f-f94b-4258-9675-d697bdc7e283
  modified: 2026-12-08T20:31:59.893Z
---

Scroll wheel broken in Claude Code (sends arrow keys; Esc and keypad Enter also dead) in VS Code's terminal, fixed 2026-12-08:
- `"tui": "fullscreen"` in `~/.claude/settings.json` CAUSES it (issue anthropics/claude-code#65833, still open). Keep `"tui": "default"`. I once wrongly recommended fullscreen.
- A session running as a background job (`CLAUDE_CODE_CHILD_SESSION=1`) stays broken even after the setting changes when reattached with `claude --resume`. Fix: `claude --resume <session-id> --fork-session`.

- Opening a session from agent view (`claude agents`) turns it back into a background job and breaks scrolling again. Inside agent view use PgUp/PgDn; to get the wheel back, fork again. `CLAUDE_CODE_DISABLE_MOUSE_CLICKS=1` in settings `env` did NOT fix agent view, nor did adding `CLAUDE_CODE_DISABLE_ALTERNATE_SCREEN=1` (both tested 2026-12-08 on 2.1.339; the vars reached the session). No settings fix exists: in agent view use PgUp/PgDn until Anthropic fixes #65833.

**Why:** the designer lost scrolling for a session and two restarts didn't help.
**How to apply:** if scrolling breaks again, check the `tui` setting first, then whether the session is a background job.
