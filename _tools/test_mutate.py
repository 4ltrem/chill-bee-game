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

    def run_main(self, budget, setup_secs=1000, mutation_secs=60):
        clock = [0.0]

        def fake_run_suite(suite, copy, logdir, timeout, env=None, log_name=""):
            if log_name.endswith("baseline"):   # the baseline: setup takes far longer than the budget
                clock[0] += setup_secs
                return {"status": "PASS", "fails": []}
            clock[0] += mutation_secs
            return {"status": "FAIL", "fails": [f"FAIL {env['CB_ONLY']} expected"]}

        out = io.StringIO()
        with mock.patch.object(mutate, "time", types.SimpleNamespace(time=lambda: clock[0])), \
                mock.patch.object(mutate.godot_run, "run_suite", side_effect=fake_run_suite) as rs, \
                mock.patch.object(mutate.live, "event"), \
                contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            code = mutate.main(["--file", self.mfile, "--root", self.root, "--budget", str(budget)])
        return code, out.getvalue(), rs.call_count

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

    def test_lint_flags_a_find_that_is_not_there_once(self):
        """Trace item 1 (0.3.5): three mutations had an extra tab in `find`; --lint finds that in a second, no Godot."""
        ms = [{"name": "ok", "file": "scripts/a.gd", "find": "AAA"}, {"name": "tab", "file": "scripts/a.gd", "find": "\tBBB"},
              {"name": "twice", "file": "scripts/a.gd", "find": " + "}, {"name": "gone", "file": "scripts/b.gd", "find": "x"}]
        rows = dict(mutate.lint(ms, self.root))
        self.assertEqual(sorted(rows), ["gone", "tab", "twice"])
        self.assertIn("occurs 0 times", rows["tab"])
        self.assertIn("occurs 2 times", rows["twice"])
        out = io.StringIO()
        with mock.patch.object(mutate.godot_run, "run_suite") as rs, contextlib.redirect_stdout(out):
            code = mutate.main(["--file", self.mfile, "--root", self.root, "--lint"])
        self.assertEqual((code, rs.call_count), (0, 0))                     # the three fixture mutations are fine
        self.assertIn("mutate --lint: 3 of 3 ok", out.getvalue())
        Path(self.mfile).write_text(json.dumps(ms), encoding="utf-8")
        with mock.patch.object(mutate.godot_run, "run_suite") as rs, contextlib.redirect_stdout(io.StringIO()) as o:
            code = mutate.main(["--file", self.mfile, "--root", self.root, "--lint"])
        self.assertEqual((code, rs.call_count), (1, 0))
        self.assertIn("LINT FAIL tab: `find` occurs 0 times", o.getvalue())


if __name__ == "__main__":
    unittest.main()
