#!/usr/bin/env python3
"""Tests for runner.py: capability names, backend choice, the usage contract, and generate.run_agent's seam.

    python -I _tools/test_runner.py
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate  # noqa: E402
import runner  # noqa: E402


class RunnerTest(unittest.TestCase):
    def test_capabilities_accept_both_spellings(self):
        self.assertEqual(runner.capabilities("Bash,Read,Grep,Glob,Write,Edit"), ["shell", "read", "search", "write", "edit"])
        self.assertEqual(runner.capabilities("web-fetch, web-search"), ["web-fetch", "web-search"])

    def test_unknown_backend_raises(self):
        with self.assertRaises(runner.AgentError):
            runner.run("maker", "x", backend="nope")

    def test_fake_backend_through_the_seam(self):
        seen = {}

        def fake(role, prompt, caps, max_turns, name, key):
            seen.update(role=role, prompt=prompt, caps=caps, max_turns=max_turns)
            return "reply", {"tokens": 7, "turns": 1, "cmd": "fake", "subtype": "", "seconds": 0, "session_id": None, "model": ""}
        runner.BACKENDS["fake"] = fake
        old = runner.project.get
        runner.project.get = lambda k, d=None, cfg=None: "fake" if k == "agent_tool" else old(k, d, cfg)
        try:
            text, usage = generate.run_agent("critic", "judge this", tools="Read,Grep", max_turns=3)
        finally:
            runner.project.get = old
            del runner.BACKENDS["fake"]
        self.assertEqual(text, "reply")
        self.assertEqual(seen, {"role": "critic", "prompt": "judge this", "caps": ["read", "search"], "max_turns": 3})
        for key in ("tokens", "turns", "cmd", "max_turns", "subtype", "seconds", "start", "end", "model"):
            self.assertIn(key, usage)

    def test_manual_backend_saves_the_prompt_and_stops(self):
        with self.assertRaises(runner.AgentError) as ctx:
            runner.run("researcher", "find sources", backend="manual")
        self.assertIn("prompts/", str(ctx.exception).replace("\\", "/"))
        path = runner.ROOT / str(ctx.exception).split(" is in ")[1].split(":")[0]
        self.assertEqual(path.read_text(encoding="utf-8"), "find sources")
        path.unlink()

    def test_role_text_strips_frontmatter(self):
        roles = runner.project.path("paths.roles", "roles")
        if not (roles / "maker.md").is_file():
            self.skipTest("no roles folder next to _tools/")
        self.assertFalse(runner.role_text("maker").startswith("---"))


if __name__ == "__main__":
    unittest.main(verbosity=1)
