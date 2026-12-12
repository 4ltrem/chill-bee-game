#!/usr/bin/env python3
"""Read an agent tool's session transcript: how full the context is, and the API calls in it.

Each agent tool writes its own transcript format, so each gets one parser here (core, not in an adapter: two
users of the same format share it). A tool with no parser returns None, and the caller skips what needs it
(the context guard then cannot warn for that tool: CAPABILITIES.md lists the gap).

    python -I _tools/transcripts.py --tool claude-code PATH       print the context in use, in tokens

Standard library only.
"""
import datetime
import json
import sys
from pathlib import Path


def parse_ts(text):
    if not text:
        return None
    try:
        return datetime.datetime.fromisoformat(str(text).replace("Z", "+00:00"))
    except ValueError:
        return None


def claude_calls(transcript):
    """(timestamp, usage) for each API call in a Claude Code JSONL transcript, once per call."""
    seen, out = set(), []
    for line in Path(transcript).read_text(encoding="utf-8").splitlines():
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        msg = entry.get("message") or {}
        if entry.get("type") != "assistant" or not isinstance(msg, dict) or not msg.get("usage"):
            continue
        if msg.get("id") in seen:  # one API call can be split over several entries
            continue
        seen.add(msg.get("id"))
        out.append((parse_ts(entry.get("timestamp")), msg["usage"]))
    return out


def codex_calls(transcript):
    """(timestamp, usage) from a Codex JSONL event log: `turn.completed` events carry usage (unverified shape)."""
    out = []
    for line in Path(transcript).read_text(encoding="utf-8").splitlines():
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        if entry.get("type") == "turn.completed" and isinstance(entry.get("usage"), dict):
            u = entry["usage"]
            out.append((parse_ts(entry.get("timestamp")),
                        {"input_tokens": u.get("input_tokens", 0), "cache_read_input_tokens": u.get("cached_input_tokens", 0)}))
    return out


PARSERS = {"claude-code": claude_calls, "codex": codex_calls}


def calls(tool, transcript):
    """The API calls in a transcript, or None when this tool has no parser or the file is unreadable."""
    parser = PARSERS.get(tool)
    if not parser or not transcript:
        return None
    try:
        return parser(transcript)
    except OSError:
        return None


def context_used(tool, transcript):
    """Tokens in context at the last call (input + cache write + cache read), or None when unknown."""
    found = calls(tool, transcript)
    if found is None:
        return None
    if not found:
        return 0
    usage = found[-1][1]
    return sum(usage.get(k, 0) or 0 for k in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens"))


if __name__ == "__main__":
    if len(sys.argv) != 4 or sys.argv[1] != "--tool":
        print(__doc__)
        sys.exit(2)
    print(context_used(sys.argv[2], sys.argv[3]))
