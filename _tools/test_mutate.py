#!/usr/bin/env python3
"""Tests for mutate.py's main() with a fake suite runner and a fake clock: no Godot, nothing touched in the repo.

    python -I _tools/test_mutate.py

Each test builds a throwaway game folder and mutations.json, replaces godot_run.run_suite (the one call
that starts Godot) with a fake that advances a fake clock, and stubs live.event. The pure helpers
(verdict, changed_since) are tested in test_generate.py. Standard library only.
"""
import contextlib
import io
import json
import os
import shutil
import sys
import tempfile
import types
import unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))  # -I leaves the script's folder off sys.path
import mutate  # noqa: E402


class BudgetTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="test-mutate-")
        self.root = os.path.join(self.tmp, "game")
        os.makedirs(os.path.join(self.root, "scripts"))
        Path(self.root, "scripts", "a.gd").write_text("var x = AAA + BBB + CCC\n", encoding="utf-8")
        self.mfile = os.path.join(self.tmp, "mutations.json")
        Path(self.mfile).write_text(json.dumps([
            {"name": f"m{k}", "file": "scripts/a.gd", "find": k * 3, "replace": "0",
             "expect": [f"t_{k.lower()}"], "suite": "unit"} for k in "ABC"]), encoding="utf-8")

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def run_main(self, budget, setup_secs=1000, mutation_secs=60, baseline=None):
        clock = [0.0]

        def fake_run_sharded(copy, logdir, n, env=None):   # the baseline: setup takes far longer than the budget
            self.assertEqual((n, env), (mutate.BASELINE_SHARDS, {"CB_ONLY": "t_a,t_b,t_c", "CB_TIME_SCALE": "6"}))
            clock[0] += setup_secs
            return baseline or {"status": "PASS", "fails": []}

        def fake_run_suite(suite, copy, logdir, timeout, env=None, log_name=""):
            clock[0] += mutation_secs
            return {"status": "FAIL", "fails": [f"FAIL {env['CB_ONLY']} expected"]}

        out = io.StringIO()
        with mock.patch.object(mutate, "time", types.SimpleNamespace(time=lambda: clock[0])), \
                mock.patch.object(mutate.godot_run, "run_suite", side_effect=fake_run_suite) as rs, \
                mock.patch.object(mutate.godot_run, "run_sharded", side_effect=fake_run_sharded) as sh, \
                mock.patch.object(mutate.live, "event"), \
                contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            code = mutate.main(["--file", self.mfile, "--root", self.root] + ([] if budget is None else ["--budget", str(budget)]))
        return code, out.getvalue(), sh.call_count + rs.call_count

    def test_baseline_timeout_marks_only_unreported_tests_red(self):
        # 12/13: a timed-out baseline marked every expected test red, so every mutation read BROKEN
        code, out, _ = self.run_main(budget=None, baseline={"status": "TIMEOUT", "fails": ["FAIL  t_b  TIMEOUT"]})
        self.assertIn("CAUGHT  mA: failed: t_a", out)
        self.assertIn("BROKEN  mB: already failing without the mutation: t_b", out)
        self.assertIn("CAUGHT  mC: failed: t_c", out)

    def test_missing_file_is_broken_not_a_crash(self):
        # 12/13: a mutation on a deleted script (quick_buy.gd) raised FileNotFoundError and ended the run
        rows = json.loads(Path(self.mfile).read_text(encoding="utf-8"))
        rows[0]["file"] = "scripts/gone.gd"
        Path(self.mfile).write_text(json.dumps(rows), encoding="utf-8")
        code, out, _ = self.run_main(budget=None)
        self.assertIn("BROKEN  mA: file not found: scripts/gone.gd", out)
        self.assertIn("CAUGHT  mC: failed: t_c", out)
        self.assertEqual(code, 1)

    def test_budget_starts_after_setup_and_first_mutation_always_runs(self):
        # setup (1000 s) is far past the 100 s budget; the budget counts from after it:
        # m1 starts at 0 s, m2 at 60 s (< 100), m3 at 120 s is SKIPPED
        code, out, calls = self.run_main(budget=100)
        self.assertIn("CAUGHT  mA: failed: t_a", out)
        self.assertIn("CAUGHT  mB: failed: t_b", out)
        self.assertIn("SKIPPED (budget) mC", out)
        self.assertIn("mutate: 2 of 2 caught, 1 SKIPPED (budget)", out)
        self.assertEqual((code, calls), (0, 3))   # baseline + 2 mutations
        # a zero budget still starts the first mutation, so every retry makes progress
        code, out, calls = self.run_main(budget=0)
        self.assertIn("CAUGHT  mA: failed: t_a", out)
        self.assertIn("mutate: 1 of 1 caught, 2 SKIPPED (budget)", out)
        self.assertEqual((code, calls), (0, 2))
        self.assertEqual(Path(self.root, "scripts", "a.gd").read_text(encoding="utf-8"), "var x = AAA + BBB + CCC\n")


if __name__ == "__main__":
    unittest.main()
