#!/usr/bin/env python3
"""PostToolUse and UserPromptSubmit hook: warn the main session when its context window fills up.

Claude Code runs this after each tool call and each prompt, with the hook input as JSON on stdin (session_id,
transcript_path, hook_event_name). The context in use is the last API call in the transcript: input + cache
write + cache read tokens. This shim only translates: it hands that figure to context_guard.warning() (core),
which owns the thresholds, the warn-once state and the message, and prints the text as additionalContext.

Subagents (agent_id in the input) and headless loop runs (AGENT_HEADLESS=1) are skipped.
A hook must never break the session, so any failure prints a warning to stderr and exits 0.

Test by hand:  python -I _tools/context_hook.py --transcript PATH [--window N]
Standard library only.
"""
import json
import os
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent.parent.parent / "core" / "_tools")]  # the second exists only in the package
import claude_usage  # noqa: E402
import context_guard  # noqa: E402
import project  # noqa: E402


def main(argv, stdin_text=None):
    args = list(argv)
    flag = lambda name: args[args.index(name) + 1] if name in args else None
    event = "PostToolUse"
    if flag("--transcript"):
        path, key = flag("--transcript"), Path(flag("--transcript")).stem
    else:
        data = json.loads(stdin_text if stdin_text is not None else sys.stdin.read() or "{}")
        if data.get("agent_id") or project.headless():
            return 0
        path, key = os.path.expanduser(data.get("transcript_path") or ""), data.get("session_id")
        event = data.get("hook_event_name") or event
    if not path or not key:
        return 0
    text = context_guard.warning(claude_usage.context_used(path), flag("--window"), key)
    if text:
        print(json.dumps({"hookSpecificOutput": {"hookEventName": event, "additionalContext": text}}))
    return 0


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except Exception as e:  # a hook must never break the session
        print(f"context_hook: {e}", file=sys.stderr)
    sys.exit(0)
