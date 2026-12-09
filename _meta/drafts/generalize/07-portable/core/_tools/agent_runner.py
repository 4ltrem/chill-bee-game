#!/usr/bin/env python3
"""The one place a loop starts an agent CLI: `run(agent, prompt, ...) -> (reply_text, usage)`.

    import agent_runner
    reply, usage = agent_runner.run("critic", prompt, tools="Read,Grep,Glob", max_turns=15)
    python -I _tools/agent_runner.py --agent critic --prompt-file p.txt [--tools T] [--max-turns N] [--dry-run]

Every loop (generate, refine, goal, factcheck) reaches an agent through this function, so swapping the tool
(Claude Code, Kilo, Codex, anything with a headless mode) is a `project.json` change, not a code change.
Extracted from the original loop library's `run_agent` and the goal loop's TRANSIENT regex
(04-learnings B1 a rule in a script default; C2 turn caps; C1 a transient network error is a pause, not a failure).

`project.json` `agent_runner` (any key left out comes from the preset named by `preset`, default `claude-code`):
  preset            claude-code | kilo | codex (the PRESETS below, a starting point you override key by key)
  command           list; placeholders {agent} {tools} {model} {prompt_file} {max_turns} {sandbox} {prompt}.
                    An element that is only a placeholder with an empty value is dropped with the flag before it
                    (no tools given -> `--allowedTools` vanishes too).
  max_turns_args    list added when a turn cap is given, e.g. ["--max-turns","{max_turns}"]; [] when the tool has
                    no cap (then `timeout_per_turn` x max_turns becomes the wall-clock timeout)
  prompt_via        stdin | arg (last argument, or the {prompt} element) | file (a temp file for {prompt_file});
                    on Windows a very long prompt does not fit in an argument: prefer stdin or file
  persona_mode      flag   the tool loads the role itself from the {agent} name
                    prefix  read `<paths.roles>/{agent}.md`, drop its frontmatter, prepend the body to the prompt,
                            and take the model from the role's `tier:` through `models.<tier>.<target>`
  target            the key under `models.<tier>` (default: the preset name)
  result_format     claude-stream-json | json | plain (parsers below parse the CLI's stdout, which is plain data)
  default_tools     the tool list when the caller passes none
  sandbox_read_only_tools   tools that need no write access: a call asking only for these gets {sandbox}=read-only,
                    any other gets workspace-write (for a tool with a sandbox mode instead of a tool allow-list)
  transient_regex   an error text matching it raises Transient (the caller waits and retries) instead of AgentError
  env               extra environment; `AGENT_HEADLESS=1` and `AGENT_ROLE=<agent>` are always added
  timeout, timeout_per_turn   seconds (None = no limit)

Usage: {tokens, turns, seconds, subtype, model, session_id, start, end, cmd, max_turns}. A value the tool does not
report is None (loops must tolerate None); `seconds` falls back to the measured wall time.
Optional live feed: if `live` can be imported and has `tool_line`, each tool call of a stream-json run is reported.
Standard library only. Tests: python -I _tools/test_loops.py
"""
import argparse
import datetime
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402

try:  # the optional live feed (another module of the package); the runner works without it
    import live  # noqa: E402
except Exception:  # ImportError, or a feed that fails to import: never break a run for a display
    live = None


class AgentError(Exception):
    pass


class Transient(AgentError):
    """A network or overload error: the same call may succeed a little later (the caller decides how long to wait)."""


# From the goal loop (04-learnings C1): error texts that mean "try again later", not "the agent failed".
TRANSIENT = re.compile(r"ENOTFOUND|ECONNRESET|ECONNREFUSED|ETIMEDOUT|EAI_AGAIN|socket hang up|can't reach the API|"
                       r"API Error: (?:5\d\d|Connection error|Request timed out)|overloaded_error|network error", re.I)

CLAUDE_DEFAULT = {
    "command": ["claude", "-p", "--agent", "{agent}", "--output-format", "stream-json", "--verbose",
                "--permission-mode", "acceptEdits", "--allowedTools", "{tools}"],
    "max_turns_args": ["--max-turns", "{max_turns}"],
    "prompt_via": "stdin",
    "persona_mode": "flag",
    "result_format": "claude-stream-json",
    "default_tools": "WebFetch,WebSearch",   # edits stay allowed through acceptEdits, so a maker needs no tool list
}

PRESETS = {
    # Verified: this is the command the loops ran on for months.
    "claude-code": dict(CLAUDE_DEFAULT),
    # unverified: CLI not installed where this was built. Shape taken from the CLI's documented `run` mode: the
    # role comes from the tool's own agent files (`.kilo/agents`), the prompt is the last argument, events are JSON.
    "kilo": {
        "command": ["kilo", "run", "--auto", "--format", "json", "--agent", "{agent}"],
        "max_turns_args": [],
        "prompt_via": "arg",
        "persona_mode": "flag",
        "result_format": "json",
        "default_tools": "",
        "timeout_per_turn": 120,
    },
    # unverified: CLI not installed where this was built. `codex exec` has no role flag and no tool allow-list or
    # turn cap: the role is prefixed to the prompt, `tools` picks the sandbox mode, `max_turns` becomes a timeout.
    "codex": {
        "command": ["codex", "exec", "--json", "--sandbox", "{sandbox}", "-m", "{model}", "-"],
        "max_turns_args": [],
        "prompt_via": "stdin",
        "persona_mode": "prefix",
        "result_format": "json",
        "default_tools": "Read,Grep,Glob",
        "sandbox_read_only_tools": ["Read", "Grep", "Glob", "WebFetch", "WebSearch"],
        "timeout_per_turn": 120,
    },
}
READ_ONLY_TOOLS = ["Read", "Grep", "Glob", "WebFetch", "WebSearch"]


def now_iso():
    return datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds").replace("+00:00", "Z")


def config():
    """The effective runner settings: the preset, overridden key by key by project.json `agent_runner`."""
    own = dict(project.get("agent_runner", {}) or {})
    name = own.get("preset", "claude-code")
    if name not in PRESETS:
        raise AgentError(f"agent_runner.preset {name!r} is not one of {', '.join(PRESETS)}")
    cfg = {"max_turns_args": [], "prompt_via": "stdin", "persona_mode": "flag", "result_format": "plain",
           "default_tools": "", "env": {}, "transient_regex": None, "timeout": None, "timeout_per_turn": None,
           "target": name, "sandbox_read_only_tools": READ_ONLY_TOOLS}
    cfg.update(PRESETS[name])
    # a null in project.json means "not set": the preset's value stays (a shipped fragment lists every key as null)
    cfg.update({k: v for k, v in own.items() if not k.startswith("//") and v is not None})
    cfg["preset"] = name
    return cfg


def is_transient(text, cfg=None):
    rx = (cfg or config()).get("transient_regex")
    return bool(text) and bool((re.compile(rx, re.I) if rx else TRANSIENT).search(text))


# ----------------------------------------------------------------------------------------------- persona prefix
def split_front(text):
    """(frontmatter dict, body) of a markdown file with an optional `---` block of `key: value` lines."""
    m = re.match(r"---\r?\n(.*?)\r?\n---\r?\n?", text, re.S)
    if not m:
        return {}, text
    front = dict(re.findall(r"^([\w-]+):\s*(.*)$", m.group(1), re.M))
    return {k: v.strip().strip("\"'") for k, v in front.items()}, text[m.end():]


def role_file(agent):
    return project.ROOT / project.get("paths.roles", "roles") / f"{agent}.md"


def persona(agent, cfg):
    """(body, model) for persona_mode prefix: the role file's body and the model its `tier:` maps to for the target."""
    f = role_file(agent)
    if not f.is_file():
        raise AgentError(f"role file not found: {f.relative_to(project.ROOT).as_posix()}")
    front, body = split_front(f.read_text(encoding="utf-8"))
    tier = front.get("tier", "")
    model = (project.get(f"models.{tier}", {}) or {}).get(cfg["target"], "") if tier else ""
    return body.strip(), model


# ----------------------------------------------------------------------------------------------- the command
def sandbox_for(tools, cfg):
    """read-only when every requested tool is a read tool, else workspace-write."""
    wanted = [t.strip() for t in (tools or "").split(",") if t.strip()]
    safe = set(cfg.get("sandbox_read_only_tools") or READ_ONLY_TOOLS)
    return "read-only" if wanted and all(t in safe for t in wanted) else "workspace-write"


def expand(template, fields):
    """Fill the placeholders. An element that is only a placeholder with an empty value is dropped, with the
    `-flag` before it, so an unset tool list or model leaves no dangling option."""
    out = []
    for el in template:
        m = re.fullmatch(r"\{(\w+)\}", el)
        if m and m.group(1) in fields and fields[m.group(1)] in ("", None):
            if out and out[-1].startswith("-"):
                out.pop()
            continue
        for k, v in fields.items():
            el = el.replace("{" + k + "}", str(v))
        out.append(el)
    return out


def build(agent, prompt, tools, max_turns, cfg):
    """(argv, stdin text or None, prompt temp file or None, display command, model) for one call."""
    model = ""
    if cfg["persona_mode"] == "prefix":
        body, model = persona(agent, cfg)
        prompt = f"{body}\n\n---\n\n{prompt}" if body else prompt
    tools = tools if tools is not None else cfg.get("default_tools", "")
    via, tmp = cfg["prompt_via"], None
    if via not in ("stdin", "arg", "file"):
        raise AgentError(f"agent_runner.prompt_via {via!r} is not stdin, arg or file")
    if via == "file":
        fh = tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False, encoding="utf-8", newline="\n")
        fh.write(prompt)
        fh.close()
        tmp = fh.name
    fields = {"agent": agent, "tools": tools, "model": model, "max_turns": max_turns or "",
              "sandbox": sandbox_for(tools, cfg), "prompt_file": tmp or "", "prompt": prompt if via == "arg" else ""}
    # the prompt goes last: text inside it that looks like a placeholder is never expanded
    order = {k: fields[k] for k in ("agent", "tools", "model", "max_turns", "sandbox", "prompt_file", "prompt")}
    template = list(cfg["command"]) + (list(cfg.get("max_turns_args") or []) if max_turns else [])
    has_slot = any("{prompt}" in el for el in template)
    argv = expand(template, order)
    show = expand(template, {**order, "prompt": "<prompt>"})
    if via == "arg" and not has_slot:
        argv.append(prompt)
        show.append("<prompt>")
    exe = shutil.which(argv[0]) if argv else None
    if not exe:
        raise AgentError(f"{argv[0] if argv else 'agent'} CLI not found on PATH")
    argv[0] = exe
    return argv, (prompt if via == "stdin" else None), tmp, " ".join(show), model


# ----------------------------------------------------------------------------------------------- the process
def spawn(argv, stdin_text, cwd, env, timeout=None, on_line=None):
    """Run argv; return (exit code, stdout lines, stderr, timed_out). The prompt is written from a thread so a
    child that answers before it has read everything cannot deadlock the pipes."""
    proc = subprocess.Popen(argv, cwd=cwd, stdin=subprocess.PIPE if stdin_text is not None else subprocess.DEVNULL,
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, encoding="utf-8",
                            errors="replace", env=env)
    err = []
    drain = threading.Thread(target=lambda: err.append(proc.stderr.read()), daemon=True)
    drain.start()
    if stdin_text is not None:
        def feed():
            try:
                proc.stdin.write(stdin_text)
                proc.stdin.close()
            except OSError:
                pass
        threading.Thread(target=feed, daemon=True).start()
    fired = []
    timer = None
    if timeout:
        timer = threading.Timer(timeout, lambda: (fired.append(1), proc.kill()))
        timer.daemon = True
        timer.start()
    lines = []
    try:
        for raw in proc.stdout:
            lines.append(raw)
            if on_line:
                try:
                    on_line(raw)
                except Exception:   # a display problem never fails the call
                    pass
        proc.wait()
    finally:
        if timer:
            timer.cancel()
    drain.join(5)
    for pipe in (proc.stdout, proc.stderr):
        pipe.close()
    return proc.returncode, lines, "".join(err), bool(fired)


# ----------------------------------------------------------------------------------------------- result parsers
def json_lines(lines):
    out = []
    for raw in lines:
        try:
            obj = json.loads(raw)
        except ValueError:
            continue
        if isinstance(obj, dict):
            out.append(obj)
    return out


def parse_claude(lines):
    """The last `result` object of a `--output-format stream-json` stream, or None."""
    result = None
    for msg in json_lines(lines):
        if msg.get("type") == "result":
            result = msg
    return result


def _sum_usage(u):
    keys = ("input_tokens", "output_tokens", "cache_creation_input_tokens", "cache_read_input_tokens")
    if not isinstance(u, dict) or not any(isinstance(u.get(k), (int, float)) for k in keys + ("total_tokens",)):
        return None
    if isinstance(u.get("total_tokens"), (int, float)):
        return int(u["total_tokens"])
    return int(sum(u.get(k, 0) for k in keys if isinstance(u.get(k), (int, float))))


def _text_of(obj):
    """Reply text carried by one event of a generic JSON stream, or None. Understands: {"result"|"text"|"output"|
    "response": str}, Codex-style {"item": {"type": "agent_message", "text"}}, Kilo-style {"part": {"type":
    "text", "text"}}, and {"message": {"content": [{"type": "text", "text"}]}}."""
    for key in ("result", "text", "output", "response"):
        if isinstance(obj.get(key), str) and obj[key].strip():
            return obj[key]
    item = obj.get("item") or obj.get("part") or {}
    if isinstance(item, dict) and isinstance(item.get("text"), str) and item.get("type") in (
            "agent_message", "text", "assistant_message", "message"):
        return item["text"]
    msg = obj.get("message")
    if isinstance(msg, str) and obj.get("type") in ("agent_message", "assistant", "message", "final"):
        return msg
    if isinstance(msg, dict):
        content = msg.get("content")
        if isinstance(content, str):
            return content
        if isinstance(content, list):
            parts = [b.get("text", "") for b in content if isinstance(b, dict) and b.get("type") == "text"]
            if any(parts):
                return "".join(parts)
    return None


def parse_json(stdout):
    """A generic `--json` output: one JSON document or JSON lines. Returns the reply fields (text may be None)."""
    text = "".join(stdout).strip()
    events = []
    try:
        doc = json.loads(text)
        events = [doc] if isinstance(doc, dict) else [e for e in doc if isinstance(e, dict)] if isinstance(doc, list) else []
    except ValueError:
        events = json_lines(stdout)
    reply, streamed, tokens, turns, session, model, error, is_error = None, [], None, None, None, None, None, False
    for e in events:
        t = _text_of(e)
        if t is not None:
            if e.get("type") == "text" or (isinstance(e.get("part"), dict) and e["part"].get("type") == "text"):
                streamed.append(t)   # a stream of text parts forms one reply
            else:
                reply = t            # a complete message: the last one wins
        usage_obj = e.get("usage")
        if usage_obj is None and isinstance(e.get("msg"), dict):
            usage_obj = e["msg"].get("usage")
        u = _sum_usage(usage_obj)
        if u is not None:
            tokens = (tokens or 0) + u
        for k in ("session_id", "sessionID", "thread_id"):
            session = session or e.get(k)
        model = model or e.get("model")
        if isinstance(e.get("num_turns"), int):
            turns = e["num_turns"]
        if e.get("is_error") or e.get("type") == "error":
            is_error = True
            error = e.get("message") or e.get("error") or e.get("result") or e
    if reply is None and streamed:
        reply = "".join(streamed)
    if isinstance(error, dict):
        error = error.get("message") or json.dumps(error)
    return {"text": reply, "tokens": tokens, "turns": turns, "session_id": session, "model": model,
            "is_error": is_error, "error": error}


def parse_output(fmt, lines, max_turns=None):
    """Parse a CLI's stdout by result_format into {text, is_error, subtype, tokens, turns, seconds, session_id,
    model, error}; text is None when the stream carried no reply (the caller raises AgentError)."""
    base = {"text": None, "is_error": False, "subtype": "", "tokens": None, "turns": None, "seconds": None,
            "session_id": None, "model": None, "error": None}
    if fmt == "claude-stream-json":
        out = parse_claude(lines)
        if out is None:
            return base
        u = out.get("usage")
        text = out.get("result", "")
        if out.get("subtype") == "error_max_turns":   # the cap is a stop, not a crash: the caller's checks decide
            text = f"(stopped at the {max_turns}-turn cap before a reply) " + (text or "")
        return {**base, "text": text, "is_error": bool(out.get("is_error")) and out.get("subtype") != "error_max_turns",
                "subtype": out.get("subtype", ""), "tokens": _sum_usage(u),
                "turns": out.get("num_turns"),
                "seconds": round(out["duration_ms"] / 1000) if out.get("duration_ms") else None,
                "session_id": out.get("session_id"),
                "model": (out.get("modelUsage") and " ".join(out["modelUsage"])) or None,
                "error": out.get("result") if out.get("is_error") else None}
    if fmt == "json":
        return {**base, **parse_json(lines)}
    return {**base, "text": "".join(lines).strip()}


# ----------------------------------------------------------------------------------------------- run
def _feed(name):
    """(start key, on_line callback, end function) for the optional live feed; all no-ops without `live`."""
    if live is None:
        return None, None, lambda *a, **k: None
    try:
        key = live.start(name, "agent", key=f"{os.getpid()}-{threading.get_ident()}-{name}")
    except Exception:
        return None, None, lambda *a, **k: None

    def on_line(raw):
        try:
            msg = json.loads(raw)
        except ValueError:
            return
        if msg.get("type") == "assistant" and hasattr(live, "tool_line"):
            calls = live.tool_line(msg)
            if calls:
                live.event("tool", name, calls)
                live.note(key, calls, every=0)

    def end(subtype, ok, seconds):
        try:
            live.end(key, name, subtype, ok=ok, seconds=seconds)
        except Exception:
            pass
    return key, on_line, end


def run(agent, prompt, tools=None, max_turns=None, cwd=None, timeout=None):
    """Run one agent headless; return (reply text, usage). Raises AgentError (Transient for a retryable one)."""
    cfg = config()
    argv, stdin_text, tmp, shown, model = build(agent, prompt, tools, max_turns, cfg)
    env = {**os.environ, **{str(k): str(v) for k, v in (cfg.get("env") or {}).items()},
           "AGENT_HEADLESS": "1", "AGENT_ROLE": agent}   # headless runs are not logged as a main session
    if timeout is None:
        per = cfg.get("timeout_per_turn")
        timeout = cfg.get("timeout") or (per * max_turns if per and max_turns else None)
    display = agent
    started, t0 = now_iso(), time.time()
    key, on_line, end = _feed(display)
    got, ok, lines = None, False, []
    try:
        code, lines, err, timed_out = spawn(argv, stdin_text, cwd or project.ROOT, env, timeout,
                                            on_line if cfg["result_format"] == "claude-stream-json" else None)
        got = parse_output(cfg["result_format"], lines, max_turns)
        ok = got["text"] is not None and not got["is_error"] and code == 0
    except OSError as e:
        raise AgentError(f"{agent} could not start: {e}")
    finally:
        end((got or {}).get("subtype") or ("no reply" if not got or got["text"] is None else ""), ok,
            (got or {}).get("seconds"))
        if tmp:
            try:
                os.unlink(tmp)
            except OSError:
                pass
    ended = now_iso()
    tail = "".join(lines)[-2000:]
    if timed_out:
        raise AgentError(f"{agent} timed out after {timeout:.0f} s")
    if got["is_error"]:
        msg = f"{agent} reported an error: {got['error'] or got['text']}"
        raise (Transient if is_transient(f"{msg} {err} {tail}", cfg) else AgentError)(msg)
    if got["text"] is None or (code != 0 and cfg["result_format"] != "claude-stream-json"):
        msg = f"{agent} failed (exit {code}): {err.strip() or tail.strip() or 'no reply in the output'}"
        raise (Transient if is_transient(f"{err} {tail}", cfg) else AgentError)(msg)
    return got["text"], {"tokens": got["tokens"], "turns": got["turns"],
                         "seconds": got["seconds"] if got["seconds"] is not None else round(time.time() - t0),
                         "subtype": got["subtype"], "model": got["model"] or model or None,
                         "session_id": got["session_id"], "start": started, "end": ended, "cmd": shown,
                         "max_turns": max_turns}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--agent", required=True)
    ap.add_argument("--prompt-file", required=True)
    ap.add_argument("--tools")
    ap.add_argument("--max-turns", type=int)
    ap.add_argument("--dry-run", action="store_true", help="print the command and stop")
    a = ap.parse_args(argv)
    prompt = Path(a.prompt_file).read_text(encoding="utf-8")
    if a.dry_run:
        cfg = config()
        _, _, tmp, shown, _ = build(a.agent, prompt, a.tools, a.max_turns, cfg)
        if tmp:
            os.unlink(tmp)
        print(shown)
        return 0
    try:
        reply, usage = run(a.agent, prompt, a.tools, a.max_turns)
    except AgentError as e:
        print(f"agent_runner: {e}", file=sys.stderr)
        return 2 if isinstance(e, Transient) else 1
    print(reply)
    print(json.dumps(usage), file=sys.stderr)
    return 0


if __name__ == "__main__":
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass
    sys.exit(main())
