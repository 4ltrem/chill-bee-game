#!/usr/bin/env python3
"""Claude Code transcript helpers for the usage scripts: the few things context_hook, log_subagent and
log_session need to read from a transcript JSONL (assistant entries carry `message.usage`, `message.id`,
`message.model` and a `timestamp`).

A stopgap beside claude_transcripts.py (the full parser): these are the minimum the usage hooks need, so the
two can be merged later. Also holds where Claude Code keeps session transcripts, and the calibration CLI that
gives runlog.calibrate the orchestrator sessions' call lists:

    python -I _tools/claude_usage.py --calibrate SINCE [UNTIL]

Standard library only.
"""
import datetime
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent.parent.parent / "core" / "_tools")]  # the second exists only in the package
import runlog  # noqa: E402

CONTEXT_KEYS = ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens")
USAGE_KEYS = ("input_tokens", "output_tokens", "cache_creation_input_tokens", "cache_read_input_tokens")


def entries(transcript):
    """Each JSON line of a transcript that parses (a broken line is skipped)."""
    for line in Path(transcript).read_text(encoding="utf-8").splitlines():
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        if isinstance(entry, dict):
            yield entry


def calls(transcript):
    """(timestamp, usage) for each API call in a transcript, once per call."""
    seen, out = set(), []
    for entry in entries(transcript):
        msg = entry.get("message") or {}
        if entry.get("type") != "assistant" or not isinstance(msg, dict) or not msg.get("usage"):
            continue
        if msg.get("id") in seen:  # one API call can be split over several entries
            continue
        seen.add(msg.get("id"))
        out.append((runlog.parse_ts(entry.get("timestamp")), msg["usage"]))
    return out


def context_used(transcript):
    """Tokens in the context at the transcript's last API call (0 if there is none)."""
    found = calls(transcript)
    if not found:
        return 0
    return sum(found[-1][1].get(k, 0) or 0 for k in CONTEXT_KEYS)


def models(transcript):
    """Distinct model names in the order they appear (synthetic entries left out)."""
    out = []
    for entry in entries(transcript):
        msg = entry.get("message") or {}
        name = msg.get("model") if isinstance(msg, dict) else None
        if name and name != "<synthetic>" and name not in out:
            out.append(name)
    return out


def measure(transcript):
    """Final context, total processed, tool calls, seconds and model from a subagent transcript."""
    seen, per_call, tools, stamps, model = set(), [], 0, [], ""
    for entry in entries(transcript):
        if entry.get("timestamp"):
            stamps.append(entry["timestamp"])
        msg = entry.get("message") or {}
        if entry.get("type") != "assistant" or not isinstance(msg, dict):
            continue
        model = msg.get("model") or model
        content = msg.get("content") if isinstance(msg.get("content"), list) else []
        tools += sum(1 for c in content if isinstance(c, dict) and c.get("type") == "tool_use")
        if msg.get("id") in seen:
            continue
        seen.add(msg.get("id"))
        usage = msg.get("usage") or {}
        per_call.append(sum(usage.get(k, 0) or 0 for k in USAGE_KEYS))
    seconds = 0
    if len(stamps) > 1:
        seconds = round((runlog.parse_ts(stamps[-1]) - runlog.parse_ts(stamps[0])).total_seconds())
    return {"final": per_call[-1] if per_call else 0, "total": sum(per_call), "tools": tools, "calls": len(per_call),
            "seconds": seconds, "model": model or "?", "start": stamps[0] if stamps else "",
            "end": stamps[-1] if stamps else ""}


def main_transcript(agent_transcript):
    """<session>/subagents/agent-x.jsonl -> <session>.jsonl (the orchestrator's transcript)."""
    p = Path(agent_transcript)
    session = p.parent.parent if p.parent.name == "subagents" else None
    candidate = session.with_suffix(".jsonl") if session else None
    return candidate if candidate and candidate.is_file() else None


def session_transcript(session_id, home=None):
    """This machine's transcript of a session, found by id (paths are never stored in the log)."""
    hits = sorted((Path(home) if home else Path.home()).joinpath(".claude", "projects").glob(f"*/{session_id}.jsonl"))
    return hits[0] if hits else None


def session_calls(session_id):
    """The call list of a session found by id, or None (what runlog.calibrate's session_calls wants)."""
    path = session_transcript(session_id)
    return calls(path) if path else None


def main(argv):
    if argv[:1] == ["--calibrate"] and len(argv) >= 2:
        print(runlog.report(runlog.calibrate(argv[1], argv[2] if len(argv) > 2 else None,
                                             session_calls=session_calls)))
        return 0
    print(__doc__)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
