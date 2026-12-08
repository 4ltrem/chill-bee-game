#!/usr/bin/env python3
"""Translate an agent tool's hook call into check.py / context_guard.py and the answer back into its format.

    python -I _tools/hook_shim.py --tool claude-code|codex|cursor|kilo --event pre|post|prompt   (hook JSON on stdin)

The only place that knows each tool's hook fields. The adapters' hook configs call this script and nothing else;
the rules live in check.py. Field names per tool (CAPABILITIES.md, sources dated 2026-12-08):
  claude-code  stdin tool_name, tool_input, agent_type, session_id, transcript_path; out hookSpecificOutput
  codex        same input names (tool_name Bash/shell, apply_patch); same output shape (permissionDecision deny)
  cursor       stdin command (beforeShellExecution) or tool_name/tool_input (preToolUse); out permission/agent_message
  kilo         the plugin sends {"tool", "args"}; out {"decision", "reason"} and the plugin throws on deny
Fails open: unreadable input prints nothing and exits 0 (a hook must never break a session).
Standard library only.
"""
import json
import os
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check  # noqa: E402
import context_guard  # noqa: E402
import project  # noqa: E402
import transcripts  # noqa: E402

SHELL = {"bash", "powershell", "shell", "local_shell", "exec_command", "run_terminal_cmd", "terminal"}
WRITE = {"write", "create", "write_file", "create_file"}
EDIT = {"edit", "multiedit", "str_replace", "replace", "apply_diff", "search_replace", "edit_file"}
PATCH_FILE = re.compile(r"^\*\*\* (Add|Update|Delete) File: (.+)$", re.M)


def actions(tool, data):
    """Neutral actions for one hook call (a patch can touch several files)."""
    if tool == "kilo":
        name, inp = (data.get("tool") or "").lower(), data.get("args") or {}
    elif tool == "cursor" and "command" in data and "tool_name" not in data:
        name, inp = "bash", {"command": data.get("command")}
    else:
        name, inp = (data.get("tool_name") or "").lower(), data.get("tool_input") or {}
    agent = data.get("agent_type") or data.get("agent")
    path = inp.get("file_path") or inp.get("filePath") or inp.get("path") or inp.get("target_file") or ""
    if name in SHELL:
        cmd = inp.get("command") or inp.get("cmd") or ""
        if isinstance(cmd, list):
            cmd = " ".join(cmd[2:] if cmd[:2] in (["bash", "-lc"], ["bash", "-c"]) else cmd)
        return [{"kind": "shell", "command": cmd, "agent": agent}]
    if name in WRITE:
        return [{"kind": "write", "path": path, "agent": agent}]
    if name in EDIT:
        return [{"kind": "edit", "path": path, "agent": agent}]
    if name == "apply_patch":
        text = inp.get("input") or inp.get("patch") or inp.get("command") or ""
        if isinstance(text, list):
            text = "\n".join(text)
        return [{"kind": "write" if op == "Add" else "edit", "path": p.strip(), "agent": agent}
                for op, p in PATCH_FILE.findall(text)]
    if name == "artifact" and (inp.get("action") or "publish") == "publish":
        return [{"kind": "publish", "path": inp.get("file_path"), "asset": inp.get("asset")}]
    return []


def deny_output(tool, event_name, reason):
    if tool in ("claude-code", "codex"):
        return {"hookSpecificOutput": {"hookEventName": event_name or "PreToolUse", "permissionDecision": "deny",
                                       "permissionDecisionReason": reason}}
    if tool == "cursor":
        return {"permission": "deny", "user_message": reason, "agent_message": reason}
    return {"decision": "deny", "reason": reason}


def context_output(tool, event_name, text):
    if tool in ("claude-code", "codex"):
        return {"hookSpecificOutput": {"hookEventName": event_name, "additionalContext": text}}
    if tool == "cursor":
        return {"agent_message": text}
    return {"decision": "allow", "context": text}


def handle(tool, event, data, env=None):
    """The JSON to print for this hook call, or None for silence (allow)."""
    env = os.environ if env is None else env
    if event == "pre":
        for action in actions(tool, data):
            res = check.check(action, env=env)
            if res["decision"] == "deny":
                return deny_output(tool, data.get("hook_event_name"), res["reason"])
        return None
    if data.get("agent_id") or env.get(project.get("guard.headless_env", "AGENT_HEADLESS")):
        return None   # the context warning is for the main, interactive session only
    path = os.path.expanduser(data.get("transcript_path") or "")
    text = context_guard.warning(transcripts.context_used(tool, path),
                                 data.get("session_id") or data.get("conversation_id"))
    default = "PostToolUse" if event == "post" else "UserPromptSubmit"
    return context_output(tool, data.get("hook_event_name") or default, text) if text else None


def main(argv):
    tool = argv[argv.index("--tool") + 1] if "--tool" in argv else "claude-code"
    event = argv[argv.index("--event") + 1] if "--event" in argv else "pre"
    try:
        data = json.loads(sys.stdin.read() or "{}")
        out = handle(tool, event, data)
    except Exception as e:  # fail open
        print(f"hook_shim: {e}", file=sys.stderr)
        return 0
    if out:
        print(json.dumps(out))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
