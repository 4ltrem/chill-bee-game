#!/usr/bin/env python3
"""Tests for runlog.py and context_guard.py. Run: python -I core/_tools/test_usage.py (from 07-portable/).
Each test builds its own temp workspace and points PROJECT_ROOT at it. Standard library only."""
import datetime
import io
import json
import os
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import context_guard  # noqa: E402
import project  # noqa: E402
import runlog  # noqa: E402


def ws(cfg=None):
    root = Path(tempfile.mkdtemp())
    (root / "_tools").mkdir()
    (root / "_tools" / "project.json").write_text(json.dumps(cfg or {}), encoding="utf-8")
    os.environ["PROJECT_ROOT"] = str(root)
    os.environ.pop("AGENT_HEADLESS", None)
    project.reset()
    return root


def utc(h, m=0):
    return datetime.datetime(2026, 1, 1, h, m, tzinfo=datetime.timezone.utc)


class RunlogTests(unittest.TestCase):
    def test_upsert_appends_then_replaces_by_key(self):
        root = ws()
        runlog.upsert({"table": "T", "run": "a", "key": "k1", "total_processed": 5})
        runlog.upsert({"table": "T", "run": "b", "key": "k2"})
        runlog.upsert({"table": "T", "run": "a2", "key": "k1", "total_processed": 9})
        rows = runlog.read()
        self.assertEqual([r["run"] for r in rows], ["a2", "b"])
        self.assertEqual(rows[0]["total_processed"], "9")
        self.assertTrue((root / "_meta" / "agent-runs.csv").is_file())

    def test_paths_come_from_project_json(self):
        root = ws({"paths": {"runlog_csv": "logs/runs.csv"}})
        runlog.upsert({"table": "T", "key": "x"})
        self.assertTrue((root / "logs" / "runs.csv").is_file())

    def test_usage_at_before_and_after(self):
        root = ws()
        p = root / "_meta" / "usage"
        p.mkdir(parents=True)
        lines = [{"ts": "2026-01-01T10:00:00Z", "five_hour": 10, "seven_day": 20},
                 {"ts": "2026-01-01T12:00:00Z", "five_hour": 30, "seven_day": 25}]
        (p / "readings.jsonl").write_text("\n".join(json.dumps(x) for x in lines) + "\nnot json\n", encoding="utf-8")
        self.assertEqual(runlog.usage_at(utc(11)), (10, 20))
        self.assertEqual(runlog.usage_at(utc(11), after=True), (30, 25))
        self.assertEqual(runlog.usage_at(utc(13), after=True), (30, 25))  # nothing newer: latest
        self.assertEqual(runlog.usage_at(utc(9)), (None, None))
        self.assertEqual(runlog.usage_at(None), (None, None))

    def test_orchestrator_sums_span(self):
        calls = [(utc(10), {"input_tokens": 1, "output_tokens": 2, "cache_read_input_tokens": 100}),
                 (utc(12), {"input_tokens": 10, "cache_creation_input_tokens": 5}),
                 (None, {"input_tokens": 999})]
        self.assertEqual(runlog.orchestrator(calls)["orch_input"], 11)
        o = runlog.orchestrator(calls, utc(11), utc(13))
        self.assertEqual((o["orch_input"], o["orch_cache_write"], o["orch_cache_read"]), (10, 5, 0))

    def test_calibrate_and_report(self):
        ws()
        runlog.upsert({"table": "Sub", "start": "2026-01-01T10:30:00Z", "final_context": 10, "total_processed": 1000,
                       "key": "s1"})
        runlog.upsert({"table": "Orchestrator", "start": "2026-01-01T10:00:00Z", "key": "sess"})
        p = runlog.readings_path()
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(json.dumps({"ts": "2026-01-01T09:00:00Z", "five_hour": 1, "seven_day": 10}) + "\n"
                     + json.dumps({"ts": "2026-01-01T13:00:00Z", "five_hour": 5, "seven_day": 12}) + "\n",
                     encoding="utf-8")
        calls = {"sess": [(utc(10, 15), {"input_tokens": 500, "output_tokens": 500})]}
        c = runlog.calibrate("2026-01-01T09:00:00Z", "2026-01-01T13:00:00Z", session_calls=calls.get)
        self.assertEqual((c["runs"], c["subagent_total"], c["orchestrator"]["orch_input"]), (1, 1000, 500))
        self.assertIn("2,000 tokens / 2% = 1,000 per 1% weekly", runlog.report(c))
        flat = runlog.calibrate("2026-01-01T09:00:00Z", "2026-01-01T13:00:00Z")  # no call provider: no orch cols
        self.assertEqual(flat["orchestrator"]["orch_input"], 0)

    def test_cli_calibrate_runs(self):
        ws()
        buf = io.StringIO()
        with redirect_stdout(buf):
            runlog.main(["--calibrate", "2026-01-01T00:00:00Z"])
        self.assertIn("nothing to calibrate", buf.getvalue())


class ContextGuardTests(unittest.TestCase):
    def test_decide_pure(self):
        self.assertIsNone(context_guard.decide(40, 100, [], (50, 75)))
        self.assertEqual(context_guard.decide(60, 100, [], (50, 75)), 50)
        self.assertEqual(context_guard.decide(80, 100, [], (50, 75)), 75)
        self.assertEqual(context_guard.decide(80, 100, [50], (50, 75)), 75)
        self.assertIsNone(context_guard.decide(80, 100, [50, 75], (50, 75)))

    def test_warns_once_at_50_and_75(self):
        root = ws({"context": {"window": 1000, "warn_at": [50, 75]}, "paths": {"handoff": "HANDOFF.md"}})
        self.assertIsNone(context_guard.warning(400, session="s"))
        w50 = context_guard.warning(550, session="s")
        self.assertIn("55%", w50)
        self.assertIn("HANDOFF.md", w50)
        self.assertIn("fresh session", w50)
        self.assertIsNone(context_guard.warning(600, session="s"))   # no repeat
        w75 = context_guard.warning(800, session="s")
        self.assertIn("80%", w75)
        self.assertIsNone(context_guard.warning(900, session="s"))
        self.assertIsNotNone(context_guard.warning(550, session="other"))  # per session
        state = json.loads((root / "_meta" / "usage" / "context-guard.json").read_text(encoding="utf-8"))
        self.assertEqual(state["s"], [50, 75])

    def test_jump_to_80_marks_both_warned(self):
        ws({"context": {"window": 1000}})
        self.assertIn("80%", context_guard.warning(800, session="j"))
        self.assertIsNone(context_guard.warning(800, session="j"))

    def test_cli_prints_text_or_nothing(self):
        ws({"context": {"window": 1000}})
        buf = io.StringIO()
        with redirect_stdout(buf):
            context_guard.main(["--used", "100", "--session", "c"])
            context_guard.main(["--used", "760", "--window", "1000", "--session", "c"])
        self.assertEqual(buf.getvalue().count("Context is at"), 1)
        self.assertIn("76%", buf.getvalue())
        buf = io.StringIO()
        with redirect_stdout(buf):
            context_guard.main(["--used", "760", "--session", "c"])   # repeat
        self.assertEqual(buf.getvalue(), "")

    def test_headless_is_skipped(self):
        ws({"context": {"window": 1000}})
        os.environ["AGENT_HEADLESS"] = "1"
        try:
            buf = io.StringIO()
            with redirect_stdout(buf):
                context_guard.main(["--used", "900", "--session", "h"])
            self.assertEqual(buf.getvalue(), "")
        finally:
            os.environ.pop("AGENT_HEADLESS", None)

    def test_fails_open_on_bad_input(self):
        root = ws({"context": {"window": 1000}})
        buf = io.StringIO()
        with redirect_stdout(buf):
            context_guard.main([])                      # nothing given
            context_guard.main(["--used", "900"])         # no session
        self.assertEqual(buf.getvalue(), "")
        with self.assertRaises(ValueError):               # main raises; the __main__ wrapper turns it into exit 0
            context_guard.main(["--used", "abc", "--session", "b"])
        # corrupt state file: treated as empty, no crash
        store = root / "_meta" / "usage" / "context-guard.json"
        store.parent.mkdir(parents=True, exist_ok=True)
        store.write_text("{broken", encoding="utf-8")
        self.assertIsNotNone(context_guard.warning(900, session="b"))
        store.write_text("[1, 2]", encoding="utf-8")
        self.assertIsNotNone(context_guard.warning(900, session="b2"))
        self.assertIsNone(context_guard.warning(900, window=-1, session="z"))

    def test_script_exits_zero_on_bad_input(self):
        import subprocess
        root = ws()
        env = dict(os.environ, PROJECT_ROOT=str(root))
        r = subprocess.run([sys.executable, "-I", str(Path(__file__).resolve().parent / "context_guard.py"),
                            "--used", "abc", "--session", "s"], capture_output=True, text=True, env=env)
        self.assertEqual((r.returncode, r.stdout), (0, ""))
        self.assertIn("context_guard", r.stderr)


if __name__ == "__main__":
    unittest.main()
