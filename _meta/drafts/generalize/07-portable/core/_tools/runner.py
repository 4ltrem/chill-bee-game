#!/usr/bin/env python3
"""The one agent-runner interface: every loop starts a headless agent through run(), whatever the agent tool.

    run(role, prompt, tools="read,search", max_turns=None) -> (reply text, usage dict)
    python -I _tools/runner.py ROLE "PROMPT" [--tools read,search] [--backend claude-code|kilo|codex|manual]

The backend is project.json "agent_tool" (claude-code, kilo, codex; generic or manual = print the prompt for a
human and stop). Each backend knows one CLI's flags and output; the loops (generate, goal_agent, style_loop,
doc_audit, spec_factcheck, critic_check) only see run(). Ported from the original's `generate.run_agent`, which
was the only place an agent CLI was called. Usage keys every caller reads: tokens, turns, cmd, max_turns,
subtype, seconds, session_id, start, end, model. A turn cap reached is a soft stop (subtype error_max_turns),
not an error; any other failure raises AgentError.

tools: neutral capability names (shell, read, search, write, edit, web-search, web-fetch); the old Claude Code
names (Bash, Read, Grep, Glob, Write, Edit, WebFetch, WebSearch) are accepted too.
Status: the claude-code backend is the original code. The kilo and codex backends follow their CLI docs
(fetched 2026-12-08) and were not run end to end here; CAPABILITIES.md lists that. Standard library only.
"""
import datetime
import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import live  # noqa: E402
import project  # noqa: E402

ROOT = project.ROOT
CLAUDE_NAMES = {"shell": "Bash", "read": "Read", "search": "Grep,Glob", "write": "Write", "edit": "Edit",
                "web-search": "WebSearch", "web-fetch": "WebFetch"}
NEUTRAL = {"bash": "shell", "powershell": "shell", "read": "read", "grep": "search", "glob": "search",
           "write": "write", "edit": "edit", "websearch": "web-search", "webfetch": "web-fetch"}


class AgentError(Exception):
    pass


def now_iso():
    return datetime.datetime.now().astimezone().isoformat(timespec="seconds")


def capabilities(tools):
    """'Bash,Read,Grep' or 'shell,read,search' -> ['shell', 'read', 'search'] (order kept, no repeats)."""
    out = []
    for t in (tools or "").split(","):
        t = t.strip()
        c = NEUTRAL.get(t.lower(), t.lower())
        if c and c not in out:
            out.append(c)
    return out


def role_text(role):
    """The neutral role file's body (for backends with no named-agent flag)."""
    p = project.path("paths.roles", "roles") / f"{role}.md"
    try:
        text = p.read_text(encoding="utf-8")
    except OSError:
        return ""
    if text.startswith("---"):
        text = text.split("---", 2)[-1]
    return text.strip()


def headless_env():
    return {**os.environ, project.get("guard.headless_env", "AGENT_HEADLESS"): "1"}


def _stream(cmd, prompt, name, key, parse):
    """Run cmd with the prompt on stdin; tee stdout to live/<key>.jsonl; parse(line) -> optional (kind, value)."""
    tee = live.STREAMS / f"{key}.jsonl"
    live.prune_streams()
    try:
        live.STREAMS.mkdir(parents=True, exist_ok=True)
        fh = tee.open("w", encoding="utf-8", newline="\n")
    except OSError:
        fh = None
    proc = subprocess.Popen(cmd, cwd=ROOT, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                            text=True, encoding="utf-8", errors="replace", env=headless_env())
    err = []
    drain = threading.Thread(target=lambda: err.append(proc.stderr.read()), daemon=True)
    drain.start()
    try:
        proc.stdin.write(prompt)
        proc.stdin.close()
    except OSError:
        pass
    found = {}
    for raw in proc.stdout:
        if fh:
            fh.write(raw)
            fh.flush()
        try:
            msg = json.loads(raw)
        except ValueError:
            continue
        for kind, value in parse(msg) or ():
            if kind == "tool":
                live.event("tool", name, value)
                live.note(key, value, every=0)
            else:
                found[kind] = value
    proc.wait()
    drain.join(5)
    if fh:
        fh.close()
    return proc.returncode, found, "".join(err)


# ---------------------------------------------------------------------------------------------------- backends
def claude_code(role, prompt, caps, max_turns, name, key):
    exe = shutil.which("claude")
    if not exe:
        raise AgentError("claude CLI not found on PATH")
    allowed = ",".join(CLAUDE_NAMES.get(c, c) for c in caps)
    cmd = [exe, "-p", "--agent", role, "--output-format", "stream-json", "--verbose",
           "--permission-mode", "acceptEdits", "--allowedTools", allowed] \
        + (["--max-turns", str(max_turns)] if max_turns else [])

    def parse(msg):
        if msg.get("type") == "result":
            return [("result", msg)]
        if msg.get("type") == "assistant":
            line = live.tool_line(msg)
            return [("tool", line)] if line else []
        return []
    code, found, err = _stream(cmd, prompt, name, key, parse)
    out = found.get("result")
    if not out:
        raise AgentError(f"{role} failed (exit {code}): {err or 'no result line in the stream'}")
    if out.get("subtype") == "error_max_turns":   # the cap is a stop, not a crash: the caller's checks decide
        out["result"] = f"(stopped at the {max_turns}-turn cap before a reply) " + (out.get("result") or "")
    elif out.get("is_error"):
        raise AgentError(f"{role} reported an error: {out.get('result')}")
    u = out.get("usage", {})
    tokens = sum(u.get(k, 0) for k in ("input_tokens", "output_tokens", "cache_creation_input_tokens",
                                       "cache_read_input_tokens"))
    return out.get("result", ""), {"tokens": tokens, "turns": out.get("num_turns", 0),
                                   "cmd": " ".join(["claude"] + cmd[1:]), "subtype": out.get("subtype", ""),
                                   "seconds": round(out.get("duration_ms", 0) / 1000),
                                   "session_id": out.get("session_id"),
                                   "model": out.get("modelUsage") and " ".join(out["modelUsage"]) or ""}


def kilo(role, prompt, caps, max_turns, name, key):
    """`kilo run --agent ROLE --format json --auto`; the prompt goes in an attached file (unverified end to end)."""
    exe = shutil.which("kilo")
    if not exe:
        raise AgentError("kilo CLI not found on PATH")
    with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False, encoding="utf-8", dir=ROOT) as fh:
        fh.write(prompt)
    cmd = [exe, "run", "--agent", role, "--format", "json", "--auto", "-f", fh.name,
           "Follow the instructions in the attached file."]

    def parse(msg):
        text = msg.get("text") or (msg.get("part") or {}).get("text")
        found = [("text", text)] if text else []
        if isinstance(msg.get("tokens"), dict):
            found.append(("tokens", sum(v for v in msg["tokens"].values() if isinstance(v, int))))
        return found
    try:
        code, found, err = _stream(cmd, "", name, key, parse)
    finally:
        os.unlink(fh.name)
    if code != 0 or "text" not in found:
        raise AgentError(f"{role} failed (exit {code}): {err or 'no text in the event stream'}")
    return found["text"], {"tokens": found.get("tokens", 0), "turns": 0, "cmd": " ".join(["kilo"] + cmd[1:]),
                           "subtype": "", "seconds": 0, "session_id": None, "model": ""}


def codex(role, prompt, caps, max_turns, name, key):
    """`codex exec --json -` with the role's text first (Codex has no per-call agent flag)."""
    exe = shutil.which("codex")
    if not exe:
        raise AgentError("codex CLI not found on PATH")
    sandbox = "workspace-write" if {"write", "edit", "shell"} & set(caps) else "read-only"
    cmd = [exe, "exec", "--json", "--sandbox", sandbox, "-"]

    def parse(msg):
        item = msg.get("item") or {}
        if msg.get("type") == "item.completed" and item.get("type") == "agent_message":
            return [("text", item.get("text", ""))]
        if msg.get("type") == "turn.completed":
            u = msg.get("usage") or {}
            return [("tokens", sum(v for v in u.values() if isinstance(v, int)))]
        if msg.get("type") == "item.started" and item.get("type") in ("command_execution", "file_change"):
            return [("tool", f"{item['type']} {str(item.get('command') or item.get('path') or '')[:90]}")]
        return []
    full = (role_text(role) + "\n\n---\n\n" + prompt) if role_text(role) else prompt
    code, found, err = _stream(cmd, full, name, key, parse)
    if code != 0 or "text" not in found:
        raise AgentError(f"{role} failed (exit {code}): {err or 'no agent_message in the event stream'}")
    return found["text"], {"tokens": found.get("tokens", 0), "turns": 0, "cmd": " ".join(["codex"] + cmd[1:]),
                           "subtype": "", "seconds": 0, "session_id": None, "model": ""}


def manual(role, prompt, caps, max_turns, name, key):
    """No headless agent: save the prompt for a human to paste into their agent, and stop the loop."""
    out = project.path("paths.throwaway", "reports/_runs") / "prompts"
    out.mkdir(parents=True, exist_ok=True)
    path = out / f"{datetime.datetime.now():%Y%m%d-%H%M%S}-{role}.md"
    path.write_text(prompt, encoding="utf-8")
    raise AgentError(f"no headless agent tool set (project.json agent_tool); the {role} prompt is in "
                     f"{path.relative_to(ROOT).as_posix()}: run it in your agent and paste the reply where the loop asks")


BACKENDS = {"claude-code": claude_code, "kilo": kilo, "codex": codex, "manual": manual, "generic": manual}


def run(role, prompt, tools="read,search", max_turns=None, backend=None):
    """Run one role headless; return (reply text, usage). See the module docstring."""
    backend = backend or project.get("agent_tool", "generic")
    fn = BACKENDS.get(backend)
    if not fn:
        raise AgentError(f"unknown agent_tool {backend!r}; one of {', '.join(BACKENDS)}")
    started = now_iso()
    name = live.display(role)
    key = live.start(name, "agent", key=f"{os.getpid()}-{threading.get_ident()}-{role}")
    ok, text, usage = False, "", {}
    try:
        text, usage = fn(role, prompt, capabilities(tools), max_turns, name, key)
        ok = True
    finally:
        live.end(key, name, usage.get("subtype", "") if ok else "no reply", ok=ok, seconds=usage.get("seconds") or None)
    usage.update({"start": started, "end": now_iso(), "max_turns": max_turns})
    return text, usage


if __name__ == "__main__":
    args = sys.argv[1:]
    if len(args) < 2:
        print(__doc__)
        sys.exit(2)
    opts = dict(zip(args[2::2], args[3::2]))
    try:
        reply, use = run(args[0], args[1], opts.get("--tools", "read,search"), backend=opts.get("--backend"))
    except AgentError as e:
        print(e, file=sys.stderr)
        sys.exit(1)
    print(reply)
    print(json.dumps(use), file=sys.stderr)
