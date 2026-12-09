#!/usr/bin/env python3
"""The agent run log: one CSV row per agent run, plus the plan-usage readings around it.

    paths.runlog_csv              every run (adapter hooks and the loop scripts append here)
    paths.usage/readings.jsonl    plan-usage readings saved by a status line (local, gitignored)

Nobody reads the CSV whole: sync_docs.py (when present) writes its summary into `paths.runlog_md`, and
`python -I _tools/runlog.py --calibrate SINCE [UNTIL]` works out tokens per 1% of plan usage over a span.
This module never parses a tool's transcripts: whoever has the transcripts (an adapter) passes in the call
lists, `[(timestamp, usage_dict), ...]`, and the usage dict keys are input_tokens, output_tokens,
cache_creation_input_tokens, cache_read_input_tokens.

Columns (blank when not known):
  start, end            ISO UTC times of the run's first and last call
  table                 the task type, e.g. "Subagent runs", "Content generation", "Orchestrator"
  run, agent, phase, model, tool_calls, turns, duration_s
  final_context         size of the conversation at the run's last call
  total_processed       sum over all its calls
  orch_input, orch_cache_write, orch_cache_read, orch_output
                        the main session's (orchestrator's) tokens over the same span, by kind
  five_hour_before/after, seven_day_before/after
                        plan usage % at the start and end (a status line's rate limits, when the tool gives them)
  key                   a stable id (transcript or session id): a run logged again replaces its row
  note
Standard library only.
"""
import csv
import datetime
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import project  # noqa: E402

FIELDS = ["start", "end", "table", "run", "agent", "phase", "model", "final_context", "total_processed",
          "tool_calls", "turns", "duration_s", "orch_input", "orch_cache_write", "orch_cache_read",
          "orch_output", "five_hour_before", "five_hour_after", "seven_day_before", "seven_day_after",
          "key", "note"]
ORCH = ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens")
ORCH_FIELDS = ("orch_input", "orch_cache_write", "orch_cache_read", "orch_output")


def log_path(root=None):
    return Path(root or project.root()) / project.get("paths.runlog_csv", "_meta/agent-runs.csv")


def readings_path(root=None):
    return Path(root or project.root()) / project.get("paths.usage", "_meta/usage") / "readings.jsonl"


def read(root=None):
    path = log_path(root)
    if not path.is_file():
        return []
    with path.open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def upsert(row, root=None):
    """Append row, or replace the row with the same non-empty key."""
    rows = read(root)
    row = {k: ("" if row.get(k) is None else row.get(k)) for k in FIELDS}
    at = next((i for i, r in enumerate(rows) if row["key"] and r.get("key") == row["key"]), None)
    if at is None:
        rows.append(row)
    else:
        rows[at] = row
    path = log_path(root)
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=FIELDS, lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    try:  # keep the summary doc current with the log, when the project has the generator
        import sync_docs
        sync_docs.sync(root=Path(root or project.root()))
    except ImportError:
        pass


def parse_ts(s):
    if not s:
        return None
    if isinstance(s, datetime.datetime):
        return s
    return datetime.datetime.fromisoformat(str(s).replace("Z", "+00:00"))


def usage_at(ts, root=None, after=False):
    """(five_hour, seven_day) %: the last reading at or before ts, or with after the first at or after it."""
    path = readings_path(root)
    if not path.is_file() or ts is None:
        return None, None
    best = None
    for line in path.read_text(encoding="utf-8").splitlines():
        try:
            r = json.loads(line)
            t = parse_ts(r["ts"])
        except (ValueError, KeyError, TypeError):
            continue
        if not after and t <= ts:
            best = r
        elif after and t >= ts:
            best = r
            break
    if best is None and after:  # nothing newer yet: the latest reading
        return usage_at(datetime.datetime.max.replace(tzinfo=datetime.timezone.utc), root)
    return (best.get("five_hour"), best.get("seven_day")) if best else (None, None)


def orchestrator(calls, start=None, end=None):
    """The main session's tokens by kind, over [start, end] (the whole list when both are None).
    `calls`: [(timestamp, usage_dict), ...] from whoever parsed the session's transcript."""
    sums = dict.fromkeys(ORCH_FIELDS, 0)
    for ts, usage in calls or []:
        if ts is None or (start and ts < start) or (end and ts > end):
            continue
        for field, k in zip(ORCH_FIELDS, ORCH):
            sums[field] += usage.get(k, 0) or 0
    return sums


def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def calibrate(since, until=None, root=None, session_calls=None, orch_table="Orchestrator"):
    """Tokens per 1% of plan usage over a span, counting subagents and the orchestrator.
    `session_calls(key) -> [(ts, usage)] or None` finds an orchestrator session's calls (an adapter passes it);
    without it the orchestrator rows' own orch_* columns are summed for sessions that started in the span."""
    since = parse_ts(since)
    until = parse_ts(until) if until else datetime.datetime.now(datetime.timezone.utc)
    all_rows = read(root)
    rows = [r for r in all_rows if r.get("table") != orch_table and parse_ts(r.get("start"))
            and since <= parse_ts(r["start"]) <= until]
    sub_final = sum(int(float(r["final_context"] or 0)) for r in rows)
    sub_total = sum(int(float(r["total_processed"] or 0)) for r in rows)
    orch = dict.fromkeys(ORCH_FIELDS, 0)
    for r in all_rows:
        if r.get("table") != orch_table:
            continue
        calls = session_calls(r["key"]) if session_calls and r.get("key") else None
        if calls is not None:
            for k, v in orchestrator(calls, since, until).items():
                orch[k] += v
        elif parse_ts(r.get("start")) and since <= parse_ts(r["start"]) <= until:
            for k in ORCH_FIELDS:
                orch[k] += int(float(r.get(k) or 0))
    f0, w0 = usage_at(since, root)
    f1, w1 = usage_at(until, root)
    return {"runs": len(rows), "subagent_final": sub_final, "subagent_total": sub_total, "orchestrator": orch,
            "five_hour": (f0, f1), "seven_day": (w0, w1)}


def report(c):
    """The calibration lines for a calibrate() result."""
    out = [json.dumps(c, indent=2)]
    w0, w1 = (num(x) for x in c["seven_day"])
    if w0 is None or w1 is None or w1 <= w0:
        out.append("no weekly change recorded over this span; nothing to calibrate")
        return "\n".join(out)
    o = c["orchestrator"]
    for label, tokens in [("subagent total processed + orchestrator, all kinds",
                           c["subagent_total"] + sum(o.values())),
                          ("subagent total processed + orchestrator, without cache reads",
                           c["subagent_total"] + sum(o.values()) - o["orch_cache_read"])]:
        out.append(f"{label}: {tokens:,} tokens / {w1 - w0:g}% = {tokens / (w1 - w0):,.0f} per 1% weekly")
    return "\n".join(out)


def main(argv):
    if argv[:1] == ["--calibrate"] and len(argv) >= 2:
        print(report(calibrate(argv[1], argv[2] if len(argv) > 2 else None)))
        return
    print(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
