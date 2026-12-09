#!/usr/bin/env python3
"""Tests for the Claude adapter's usage scripts: context_hook, budget_guard, log_subagent, log_session,
statusline. Run: python -I adapters/claude-code/_tools/test_claude_adapter.py (from 07-portable/).
Each test builds its own temp workspace (PROJECT_ROOT) and fake transcripts. Standard library only."""
import datetime
import io
import json
import os
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent.parent.parent / "core" / "_tools")]  # core is beside the adapter in the package
import budget_guard  # noqa: E402
import claude_usage  # noqa: E402
import context_hook  # noqa: E402
import log_session  # noqa: E402
import log_subagent  # noqa: E402
import project  # noqa: E402
import runlog  # noqa: E402
import statusline  # noqa: E402

NOW = datetime.datetime(2026, 1, 8, 12, 0, tzinfo=datetime.timezone.utc)


def ws(cfg=None):
    root = Path(tempfile.mkdtemp())
    (root / "_tools").mkdir()
    (root / "_tools" / "project.json").write_text(json.dumps(cfg or {}), encoding="utf-8")
    os.environ["PROJECT_ROOT"] = str(root)
    os.environ.pop("AGENT_HEADLESS", None)
    project.reset()
    return root


def transcript(path, calls, model="model-x", tools_per_call=1):
    """calls: list of (iso ts, total input-side tokens, output tokens)."""
    lines = []
    for i, (ts, ctx, out) in enumerate(calls):
        entry = {"type": "assistant", "timestamp": ts,
                 "message": {"id": f"m{i}", "model": model,
                             "content": [{"type": "tool_use"}] * tools_per_call,
                             "usage": {"input_tokens": 10, "cache_creation_input_tokens": 0,
                                       "cache_read_input_tokens": ctx - 10, "output_tokens": out}}}
        lines.append(json.dumps(entry))
        lines.append(json.dumps(entry))  # one API call split over two entries: counted once
    lines.append("garbage line")
    Path(path).write_text("\n".join(lines) + "\n", encoding="utf-8")
    return Path(path)


class ContextHookTests(unittest.TestCase):
    def hook(self, tpath, session="s1", extra=None):
        data = {"session_id": session, "transcript_path": str(tpath), "hook_event_name": "PostToolUse"}
        data.update(extra or {})
        buf = io.StringIO()
        with redirect_stdout(buf):
            context_hook.main([], json.dumps(data))
        return json.loads(buf.getvalue()) if buf.getvalue() else None

    def test_warns_at_50_then_75_once_each(self):
        root = ws({"context": {"window": 1000, "warn_at": [50, 75]}, "paths": {"handoff": "H.md"}})
        t = root / "t.jsonl"
        transcript(t, [("2026-01-01T10:00:00Z", 300, 5)])
        self.assertIsNone(self.hook(t))
        transcript(t, [("2026-01-01T10:00:00Z", 300, 5), ("2026-01-01T10:01:00Z", 550, 5)])
        out = self.hook(t)
        hso = out["hookSpecificOutput"]
        self.assertEqual(hso["hookEventName"], "PostToolUse")
        self.assertIn("55%", hso["additionalContext"])
        self.assertIn("H.md", hso["additionalContext"])
        self.assertIsNone(self.hook(t))   # no repeat
        transcript(t, [("2026-01-01T10:02:00Z", 800, 5)])
        self.assertIn("80%", self.hook(t)["hookSpecificOutput"]["additionalContext"])
        self.assertIsNone(self.hook(t))

    def test_prompt_event_name_is_kept(self):
        root = ws({"context": {"window": 1000}})
        t = transcript(root / "t.jsonl", [("2026-01-01T10:00:00Z", 900, 5)])
        out = self.hook(t, extra={"hook_event_name": "UserPromptSubmit"})
        self.assertEqual(out["hookSpecificOutput"]["hookEventName"], "UserPromptSubmit")

    def test_skips_subagents_and_headless(self):
        root = ws({"context": {"window": 1000}})
        t = transcript(root / "t.jsonl", [("2026-01-01T10:00:00Z", 900, 5)])
        self.assertIsNone(self.hook(t, extra={"agent_id": "a1"}))
        os.environ["AGENT_HEADLESS"] = "1"
        try:
            self.assertIsNone(self.hook(t))
        finally:
            os.environ.pop("AGENT_HEADLESS", None)

    def test_missing_transcript_raises_for_wrapper_to_swallow(self):
        ws({"context": {"window": 1000}})
        with self.assertRaises(OSError):
            self.hook(Path("nope.jsonl"))


class BudgetGuardTests(unittest.TestCase):
    def reading(self, five, week, mins_old=5, resets=None):
        r = {"ts": (NOW - datetime.timedelta(minutes=mins_old)).isoformat(), "five_hour": five, "seven_day": week}
        if resets:
            r["week_resets"] = resets
        return r

    def test_decisions(self):
        ws()
        reset = (NOW + datetime.timedelta(days=3.5)).isoformat()   # half the week gone
        costs = {"maker": 20, "critic": 3}
        d = lambda r, a, **k: budget_guard.decide(r, a, at=NOW, costs=costs, **k)[0]
        self.assertEqual(d(None, "maker"), "allow")                                        # no reading
        self.assertEqual(d(self.reading(10, 10, mins_old=90), "maker"), "allow")          # stale
        self.assertEqual(d(self.reading(80, 10), "maker"), "deny")                        # 80 + 20 > 95
        self.assertEqual(d(self.reading(80, 10), "critic"), "allow" if 80 < 65 else "warn")
        self.assertEqual(d(self.reading(10, 96), "critic"), "deny")                       # weekly cap
        self.assertEqual(d(self.reading(10, 80, resets=reset), "maker"), "deny")          # 80 > 50 + 10, heavy
        self.assertEqual(d(self.reading(10, 80, resets=reset), "critic"), "allow")        # light agents pass
        self.assertEqual(d(self.reading(10, 80, resets=reset), "maker", slack=None), "allow")   # pace off
        self.assertEqual(d(self.reading(10, 80), "maker"), "allow")                       # no reset known: no pace check
        self.assertEqual(d(self.reading(10, 10), "unknown-role"), "allow")
        self.assertEqual(d(self.reading(75, 10), "unknown-role"), "deny")                 # 75 + 25 > 95

    def test_average_costs_from_run_log_and_config(self):
        root = ws({"budget": {"costs": {"critic": 7}}})
        runlog.upsert({"table": "T", "agent": "Name (maker)", "five_hour_before": 10, "five_hour_after": 14, "key": "a"})
        runlog.upsert({"table": "T", "agent": "maker", "five_hour_before": 20, "five_hour_after": 25, "key": "b"})
        runlog.upsert({"table": "T", "agent": "maker", "five_hour_before": 90, "five_hour_after": 3, "key": "c"})  # reset
        costs = budget_guard.average_costs()
        self.assertEqual(costs["maker"], 5)       # ceil(avg(4, 5)) = 5
        self.assertEqual(costs["critic"], 7)      # config over built-in table
        self.assertEqual(costs["script-runner"], 3)

    def run_hook(self, event):
        buf = io.StringIO()
        with redirect_stdout(buf):
            budget_guard.main([], json.dumps(event))
        return json.loads(buf.getvalue()) if buf.getvalue() else None

    def write_reading(self, root, five, week):
        p = root / "_meta" / "usage"
        p.mkdir(parents=True, exist_ok=True)
        r = {"ts": datetime.datetime.now(datetime.timezone.utc).isoformat(), "five_hour": five, "seven_day": week}
        (p / "readings.jsonl").write_text(json.dumps(r) + "\n", encoding="utf-8")

    def test_hook_denies_then_override_allows(self):
        root = ws({"budget": {"role_map": {"programmer": "maker"}}})
        self.write_reading(root, 90, 10)
        ev = {"tool_name": "Agent", "tool_input": {"subagent_type": "programmer"}}
        out = self.run_hook(ev)
        self.assertEqual(out["hookSpecificOutput"]["permissionDecision"], "deny")
        self.assertIn("maker run costs 20%", out["systemMessage"])
        with redirect_stdout(io.StringIO()):
            budget_guard.main(["--allow-for", "30"])
        self.assertIsNone(self.run_hook(ev))
        self.assertTrue((root / "_meta" / "usage" / "override.json").is_file())

    def test_workflow_costs_as_workflow(self):
        root = ws()
        self.write_reading(root, 70, 10)
        out = self.run_hook({"tool_name": "Workflow", "tool_input": {}})
        self.assertIn("workflow run costs 40%", out["systemMessage"])

    def test_warn_level(self):
        root = ws()
        self.write_reading(root, 66, 10)
        out = self.run_hook({"tool_name": "Agent", "tool_input": {"subagent_type": "critic"}})
        self.assertNotIn("permissionDecision", out["hookSpecificOutput"])
        self.assertIn("66%", out["hookSpecificOutput"]["additionalContext"])

    def test_pace_cli_and_costs(self):
        root = ws()
        buf = io.StringIO()
        with redirect_stdout(buf):
            budget_guard.main(["--pace", "off"])
        self.assertIsNone(budget_guard.week_slack())
        with redirect_stdout(buf):
            budget_guard.main(["--pace", "5"])
        self.assertEqual(budget_guard.week_slack(), 5)
        with redirect_stdout(buf):
            budget_guard.main(["--pace", "on"])
            budget_guard.main(["--costs"])
        self.assertEqual(budget_guard.week_slack(), 10)
        self.assertIn("qa-verifier", buf.getvalue())

    def test_fails_open_on_bad_input_and_missing_files(self):
        ws()
        self.assertIsNone(self.run_hook({}))
        buf = io.StringIO()
        with redirect_stdout(buf):
            budget_guard.main([], "not json")
        self.assertEqual(buf.getvalue(), "")


class LogTests(unittest.TestCase):
    def test_log_subagent_row_from_fake_transcript(self):
        root = ws({"runlog": {"phase": "build"}})
        (root / ".claude" / "agents").mkdir(parents=True)
        (root / ".claude" / "agents" / "critic.md").write_text("---\ndescription: Ada, the critic. Checks.\n---\n",
                                                               encoding="utf-8")
        sess = root / "proj" / "sess1"
        (sess / "subagents").mkdir(parents=True)
        main_t = transcript(root / "proj" / "sess1.jsonl", [("2026-01-01T10:00:30Z", 1000, 20),
                                                            ("2026-01-01T11:00:00Z", 5000, 20)])
        sub = transcript(sess / "subagents" / "agent-abc.jsonl",
                         [("2026-01-01T10:00:00Z", 100, 5), ("2026-01-01T10:02:00Z", 300, 7)], tools_per_call=2)
        sub.with_suffix(".meta.json").write_text(json.dumps({"description": "check draft"}), encoding="utf-8")
        p = root / "_meta" / "usage"
        p.mkdir(parents=True)
        (p / "readings.jsonl").write_text(
            json.dumps({"ts": "2026-01-01T09:59:00Z", "five_hour": 10, "seven_day": 20}) + "\n"
            + json.dumps({"ts": "2026-01-01T10:03:00Z", "five_hour": 14, "seven_day": 21}) + "\n", encoding="utf-8")
        with redirect_stdout(io.StringIO()):
            log_subagent.main([], json.dumps({"agent_type": "critic", "agent_transcript_path": str(sub)}))
        rows = runlog.read()
        self.assertEqual(len(rows), 1)
        r = rows[0]
        self.assertEqual((r["table"], r["agent"], r["phase"], r["run"]), ("Subagent runs", "Ada (critic)", "build", "check draft"))
        self.assertEqual((r["final_context"], r["tool_calls"], r["duration_s"]), ("307", "8", "120"))   # tools counted per entry
        self.assertEqual(r["total_processed"], str(105 + 307))
        self.assertEqual((r["five_hour_before"], r["five_hour_after"], r["seven_day_after"]), ("10", "14", "21"))
        self.assertEqual(r["orch_cache_read"], "990")   # only the main call at 10:00:30 is inside the span
        self.assertEqual(r["key"], "agent-abc")
        with redirect_stdout(io.StringIO()):    # stops again: same row updated, not added
            log_subagent.main([], json.dumps({"agent_type": "critic", "agent_transcript_path": str(sub)}))
        self.assertEqual(len(runlog.read()), 1)
        self.assertTrue(main_t.is_file())

    def test_log_subagent_skips_internal_and_missing(self):
        ws()
        log_subagent.main([], json.dumps({"agent_type": "", "agent_transcript_path": "x"}))
        err = io.StringIO()
        sys.stderr, old = err, sys.stderr
        try:
            log_subagent.main([], json.dumps({"agent_type": "critic", "agent_transcript_path": "nope.jsonl"}))
        finally:
            sys.stderr = old
        self.assertIn("run not logged", err.getvalue())
        self.assertEqual(runlog.read(), [])

    def test_log_session_orchestrator_row(self):
        root = ws()
        t = transcript(root / "sessA.jsonl", [("2026-01-01T10:00:00Z", 100, 5), ("2026-01-01T10:10:00Z", 200, 6)])
        log_session.main([], json.dumps({"session_id": "sessA", "transcript_path": str(t)}))
        r = runlog.read()[0]
        self.assertEqual((r["table"], r["key"], r["turns"], r["duration_s"]), ("Orchestrator", "sessA", "2", "600"))
        self.assertEqual(r["orch_output"], "11")
        log_session.main([], json.dumps({"transcript_path": str(t), "agent_id": "sub"}))   # subagent stop skipped
        os.environ["AGENT_HEADLESS"] = "1"
        try:
            log_session.main([], json.dumps({"transcript_path": str(t)}))
        finally:
            os.environ.pop("AGENT_HEADLESS", None)
        self.assertEqual(len(runlog.read()), 1)


class StatuslineTests(unittest.TestCase):
    def test_reading_saved_and_line_shown(self):
        root = ws()
        data = {"session_id": "s", "model": {"display_name": "M"},
                "rate_limits": {"five_hour": {"used_percentage": 12.5},
                                "seven_day": {"used_percentage": 40, "resets_at": 1767225600}}}
        out = statusline.main(json.dumps(data), root)
        self.assertIn("M", out)
        self.assertIn("5h 12.5%", out)
        self.assertIn("week 40%", out)
        statusline.main(json.dumps(data), root)    # same reading: not saved twice
        lines = (root / "_meta" / "usage" / "readings.jsonl").read_text(encoding="utf-8").splitlines()
        self.assertEqual(len(lines), 1)
        rec = json.loads(lines[0])
        self.assertEqual((rec["five_hour"], rec["seven_day"], rec["session"]), (12.5, 40, "s"))
        self.assertTrue(rec["week_resets"].startswith("2026-01-01"))
        self.assertEqual(budget_guard.latest()["five_hour"], 12.5)    # the guard reads what the status line saved
        self.assertEqual(runlog.usage_at(datetime.datetime.now(datetime.timezone.utc))[0], 12.5)

    def test_no_reading_and_no_session(self):
        root = ws()
        self.assertIn("no reading yet", statusline.main("{}", root))
        statusline.main(json.dumps({"rate_limits": {"five_hour": {"used_percentage": 1}}}), root)  # hand test: no session
        self.assertFalse((root / "_meta" / "usage" / "readings.jsonl").exists())


class UsageHelperTests(unittest.TestCase):
    def test_session_transcript_found_by_id(self):
        home = Path(tempfile.mkdtemp())
        t = home / ".claude" / "projects" / "p1" / "abc.jsonl"
        t.parent.mkdir(parents=True)
        t.write_text("", encoding="utf-8")
        self.assertEqual(claude_usage.session_transcript("abc", home), t)
        self.assertIsNone(claude_usage.session_transcript("zzz", home))


if __name__ == "__main__":
    unittest.main()
