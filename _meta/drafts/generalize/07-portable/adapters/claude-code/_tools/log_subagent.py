#!/usr/bin/env python3
"""SubagentStop hook: log a finished subagent to the run log (`paths.runlog_csv`).

Claude Code runs this when a subagent stops, with the hook input as JSON on stdin (agent_type,
agent_transcript_path, ...). It reads the subagent's own transcript and upserts one row in the subagent table
of the run log (see runlog.py for the columns):
  - two token measures, because they differ several-fold:
      final context   - size of the conversation at the subagent's last call
      total processed - the sum over all its calls (each call re-sends the conversation, mostly as
                        cache reads); the measure the loop scripts log
  - the orchestrator's tokens over the subagent's span, from the main session's transcript
    (<session>.jsonl beside the subagents/ folder), by kind;
  - plan usage % at the start and end, from the status line's readings.
A subagent that stops more than once (it handed back while its own background work was still running)
updates its row instead of adding one: the key is its transcript id.
Runs from the loop scripts are logged by those scripts; they launch no subagents, so this hook never sees
them. Internal agents (empty agent_type) are skipped. A hook must never break the session, so any failure
prints a warning to stderr and exits 0.

Config: `runlog.subagent_table` (default "Subagent runs"), `runlog.phase` (default ""), `runlog.agent_defs`
(folder of agent definitions whose `description: Name, ...` line gives the display name; default
".claude/agents").

Test by hand:  python -I _tools/log_subagent.py --transcript PATH [--agent-type NAME]
Standard library only.
"""
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent.parent.parent / "core" / "_tools")]  # the second exists only in the package
import claude_usage  # noqa: E402
import project  # noqa: E402
import runlog  # noqa: E402


def roster_name(agent_type, root=None):
    """'Name (type)' from the agent definition's description, else the type alone."""
    folder = project.get("runlog.agent_defs", ".claude/agents")
    definition = Path(root or project.root()) / folder / f"{agent_type}.md"
    if definition.is_file():
        m = re.search(r"^description:\s*([A-Z][\w-]*),", definition.read_text(encoding="utf-8"), re.M)
        if m:
            return f"{m.group(1)} ({agent_type})"
    return agent_type


def describe(transcript):
    """The task description the harness recorded beside the transcript, if any."""
    try:
        return json.loads(transcript.with_suffix(".meta.json").read_text(encoding="utf-8")).get("description", "")
    except (OSError, ValueError):
        return ""


def log_run(agent_type, transcript, root=None):
    root = Path(root or project.root())
    m = claude_usage.measure(transcript)
    start, end = runlog.parse_ts(m["start"]), runlog.parse_ts(m["end"])
    main_t = claude_usage.main_transcript(transcript)
    orch = runlog.orchestrator(claude_usage.calls(main_t), start, end) if main_t and start else {}
    f0, w0 = runlog.usage_at(start, root)
    f1, w1 = runlog.usage_at(end, root, after=True)
    row = {"start": m["start"], "end": m["end"], "table": project.get("runlog.subagent_table", "Subagent runs"),
           "run": describe(transcript), "agent": roster_name(agent_type, root),
           "phase": project.get("runlog.phase", ""), "model": m["model"], "final_context": m["final"],
           "total_processed": m["total"], "tool_calls": m["tools"], "duration_s": m["seconds"], **orch,
           "five_hour_before": f0, "five_hour_after": f1, "seven_day_before": w0, "seven_day_after": w1,
           "key": transcript.stem}  # one row per subagent, however often it stops
    runlog.upsert(row, root)
    return row


def main(argv, stdin_text=None):
    if "--transcript" in argv:  # manual use
        transcript = Path(argv[argv.index("--transcript") + 1])
        agent_type = argv[argv.index("--agent-type") + 1] if "--agent-type" in argv else ""
        if not agent_type:
            meta = transcript.with_suffix(".meta.json")
            agent_type = json.loads(meta.read_text(encoding="utf-8")).get("agentType", "") if meta.is_file() else ""
    else:  # hook use
        data = json.loads(stdin_text if stdin_text is not None else sys.stdin.read() or "{}")
        agent_type, transcript = data.get("agent_type") or "", Path(data.get("agent_transcript_path") or "")
    if not agent_type:
        return  # internal agent (prompt suggestions, side questions): not one of ours
    transcript = Path(str(transcript).replace("~", str(Path.home()), 1)) if str(transcript).startswith("~") else transcript
    if not transcript.is_file():
        print(f"log_subagent: no transcript at {transcript}; run not logged", file=sys.stderr)
        return
    row = log_run(agent_type, transcript)
    print(f"logged {row['agent']}: {row['run']} ({row['total_processed']:,} total processed)")


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except Exception as e:  # a logging hook must never break the session
        print(f"log_subagent: {type(e).__name__}: {e}; run not logged", file=sys.stderr)
    sys.exit(0)
