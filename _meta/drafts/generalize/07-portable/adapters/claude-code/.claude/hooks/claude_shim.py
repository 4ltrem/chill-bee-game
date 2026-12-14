#!/usr/bin/env python3
"""Claude Code PreToolUse shim: hook JSON on stdin -> neutral action -> _tools/check.py -> hook JSON out.

Translation only; every rule lives in _tools/check.py. Wired in .claude/settings.json on
Bash|PowerShell|Write|Edit|MultiEdit|Artifact. Maps:
  Bash, PowerShell      -> {kind: shell, command}
  Write                 -> {kind: write, path, content}
  Edit, MultiEdit       -> {kind: edit, path, content: new text}
  Artifact (publish)    -> {kind: publish, path}
  agent_type            -> role (the restricted-scripts rule reads it)
Fails open: input it can't read allows the call. Standard library only.
"""
import json
import os
import sys
from pathlib import Path

ROOT = Path(os.environ.get("CLAUDE_PROJECT_DIR") or Path(__file__).resolve().parents[2])
sys.path.insert(0, str(ROOT / "_tools"))


def action_of(event):
    tool = event.get("tool_name", "")
    inp = event.get("tool_input") or {}
    role = event.get("agent_type")
    if tool in ("Bash", "PowerShell"):
        return {"kind": "shell", "command": inp.get("command") or "", "role": role}
    if tool == "Write":
        return {"kind": "write", "path": inp.get("file_path") or "", "content": inp.get("content"), "role": role}
    if tool in ("Edit", "MultiEdit"):
        text = inp.get("new_string") or "\n".join(e.get("new_string", "") for e in inp.get("edits") or [])
        return {"kind": "edit", "path": inp.get("file_path") or "", "content": text, "role": role}
    if tool == "Artifact" and (inp.get("action") or "publish") == "publish" and not inp.get("asset"):
        return {"kind": "publish", "path": inp.get("file_path") or "", "role": role}
    return None


def main():
    try:
        event = json.loads(sys.stdin.read() or "{}")
        action = action_of(event)
        if not action:
            return 0
        import check
        res = check.check(action)
    except Exception:
        return 0
    if res.get("decision") == "deny":
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny",
                                                 "permissionDecisionReason": res["reason"]}}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
