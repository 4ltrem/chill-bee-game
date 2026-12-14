#!/usr/bin/env python3
"""Claude Code transcript source for the core session tools (export_session, session_digest, run_cost).

Claude Code keeps each session as one JSONL file (one JSON object per line: every message, tool call, tool
result and token count) in ~/.claude/projects/<workspace path with separators as dashes>/ (or under
$CLAUDE_CONFIG_DIR), and the transcripts of subagents it launched in <session id>/subagents/. This module
turns that format into the core's neutral calls. It holds no logic beyond that translation.

API (the whole interface the core uses):

    sessions(root)  -> list of {id, path, start, end}    sessions of the workspace at `root` (ISO timestamps)
    messages(path)  -> iterable of {role, text, ts}      the main conversation's user and assistant text;
                                                         role is "user" or "assistant"; subagent (sidechain)
                                                         entries, system text and interruptions are left out
    calls(path)     -> list of (ts, usage)               one entry per model call, de-duplicated by message id;
                                                         usage = {model, input_tokens, output_tokens,
                                                         cache_read_tokens, cache_write_5m_tokens,
                                                         cache_write_1h_tokens}
    answers(path)   -> list of {ts, text}                structured-question answers (the tool results that
                                                         carry the owner's choices)
    extras(root, session) -> list of (name, Path)        subagent transcripts and their .meta.json files, to
                                                         be copied with the session

Answer markers (the strings a structured-question result contains) are project.json
`sessions.quiz_answer_markers`; the defaults match Claude Code's question tool. Standard library only.
"""
import json
import os
import re
import sys
from pathlib import Path

MARKERS = ["questions have been answered", "User has answered"]
SKIP_PREFIXES = ("<", "[Request interrupted", "Another Claude session sent")


def _markers():
    try:
        import project   # present when a core script imported this module (its folder is on sys.path)
        return project.get("sessions.quiz_answer_markers", MARKERS) or MARKERS
    except Exception:
        return MARKERS


def projects_base():
    cfg = os.environ.get("CLAUDE_CONFIG_DIR")
    return (Path(cfg) if cfg else Path.home() / ".claude") / "projects"


def project_dir(root):
    """The Claude Code folder for this workspace: the path with `:`, `\\` and `/` as dashes (case-insensitive)."""
    base = projects_base()
    name = re.sub(r"[:\\/]", "-", str(Path(root).resolve())).lower()
    match = [d for d in base.iterdir() if d.is_dir() and d.name.lower() == name] if base.is_dir() else []
    return match[0] if match else None


def _records(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            try:
                rec = json.loads(line)
            except ValueError:
                continue
            if isinstance(rec, dict):
                yield rec


def sessions(root):
    folder = project_dir(root)
    out = []
    for p in sorted(folder.glob("*.jsonl")) if folder else []:
        first = last = None
        for rec in _records(p):
            ts = rec.get("timestamp")
            if ts:
                first, last = first or ts, ts
        out.append({"id": p.stem, "path": p, "start": first, "end": last})
    return out


def _parts(rec):
    content = (rec.get("message") or {}).get("content")
    return [{"type": "text", "text": content}] if isinstance(content, str) else (content or [])


def messages(path):
    for rec in _records(path):
        if rec.get("isSidechain") or rec.get("type") not in ("user", "assistant"):
            continue
        role, ts = rec["type"], rec.get("timestamp") or ""
        for part in _parts(rec):
            if not isinstance(part, dict) or part.get("type") != "text":
                continue
            text = (part.get("text") or "").strip()
            if text and (role == "assistant" or not text.startswith(SKIP_PREFIXES)):
                yield {"role": role, "text": text, "ts": ts}


def calls(path):
    seen = {}
    for rec in _records(path):
        msg = rec.get("message")
        if not isinstance(msg, dict) or not isinstance(msg.get("usage"), dict):
            continue
        model = msg.get("model") or ""
        if model.startswith("<"):   # synthetic messages carry no real usage
            continue
        u = msg["usage"]
        split = u.get("cache_creation") or {}
        w5, w1 = split.get("ephemeral_5m_input_tokens"), split.get("ephemeral_1h_input_tokens")
        if w5 is None and w1 is None:   # no split: count all as 1-hour writes (the upper bound)
            w5, w1 = 0, u.get("cache_creation_input_tokens") or 0
        seen[msg.get("id") or rec.get("uuid") or len(seen)] = (rec.get("timestamp") or "", {
            "model": model, "input_tokens": u.get("input_tokens") or 0, "output_tokens": u.get("output_tokens") or 0,
            "cache_read_tokens": u.get("cache_read_input_tokens") or 0,
            "cache_write_5m_tokens": w5 or 0, "cache_write_1h_tokens": w1 or 0})
    return list(seen.values())


def answers(path):
    marks, out = _markers(), []
    for rec in _records(path):
        if rec.get("isSidechain") or rec.get("type") != "user":
            continue
        for part in _parts(rec):
            if isinstance(part, dict) and part.get("type") == "tool_result":
                c = part.get("content")
                c = c if isinstance(c, str) else " ".join(x.get("text", "") for x in (c or []) if isinstance(x, dict))
                if any(m in c for m in marks):
                    out.append({"ts": rec.get("timestamp") or "", "text": c})
    return out


def extras(root, session):
    sub = Path(session["path"]).parent / session["id"] / "subagents"
    found = []
    for p in sorted(sub.glob("*")) if sub.is_dir() else []:
        if p.is_file():
            found.append((f"subagents/{p.name}", p))
    return found
