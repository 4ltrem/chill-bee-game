#!/usr/bin/env python3
"""Smoke tests for the three ported loops: they load with no Claude-only extras, read their roles from
project.json, and start agents only through runner.run.

    python -I _tools/test_loops.py

The loops' full original suites (test_generate.py, test_goal_agent.py) were domain-bound and are not ported yet
(06-gaps.md, Machinery).
"""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate  # noqa: E402
import goal_agent  # noqa: E402
import runner  # noqa: E402
import style_loop  # noqa: E402


class LoopsTest(unittest.TestCase):
    def setUp(self):
        self.calls = []

        def fake(role, prompt, caps, max_turns, name, key):
            self.calls.append((role, caps, max_turns))
            return "VERDICT: PASS", {"tokens": 1, "turns": 1, "cmd": "fake", "subtype": "", "seconds": 0,
                                     "session_id": None, "model": ""}
        runner.BACKENDS["fake"] = fake
        self.old = runner.project.get
        runner.project.get = lambda k, d=None, cfg=None: "fake" if k == "agent_tool" else self.old(k, d, cfg)

    def tearDown(self):
        runner.project.get = self.old
        del runner.BACKENDS["fake"]

    def test_roles_come_from_config(self):
        self.assertEqual(generate.WRITER, generate.project.get("loops.generate.maker", "maker"))
        self.assertEqual(goal_agent.CRITIC, goal_agent.project.get("loops.goal.critic", "critic"))
        self.assertEqual(style_loop.CRITIC, style_loop.project.get("loops.style.critic", "critic"))

    def test_goal_agent_routes_through_runner(self):
        goal_agent.run_agent(goal_agent.CRITIC, "look", max_turns=5)
        goal_agent.run_agent(goal_agent.PROGRAMMER, "build", max_turns=9)
        self.assertEqual(self.calls[0], (goal_agent.CRITIC, ["read", "search"], 5))
        self.assertIn("write", self.calls[1][1])

    def test_style_loop_routes_through_runner(self):
        reply, _ = generate.run_agent(style_loop.CRITIC, "judge")
        self.assertEqual(reply, "VERDICT: PASS")

    def test_style_loop_refuses_without_a_render_command(self):
        if style_loop.RENDER:
            self.skipTest("render_command is set in this project")
        with self.assertRaises(style_loop.LoopError):
            style_loop.render(runner.ROOT, runner.ROOT / "reports" / "_runs" / "test-render")

    def test_budget_gate_is_open_without_the_extra(self):
        if goal_agent.budget_guard is not None:
            self.skipTest("the Claude Code budget extra is installed")
        self.assertTrue(goal_agent.budget_ok("maker")[0])


if __name__ == "__main__":
    unittest.main(verbosity=1)
