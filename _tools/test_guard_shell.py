"""Tests for guard_shell.py rules 6 (goal-run lock, via run_lock) and 9 (designer-only approval):
python -I _tools/test_guard_shell.py (temp repo only)."""
import os
import sys
import tempfile
import time
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import guard_shell  # noqa: E402
import run_lock  # noqa: E402


class GuardTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.repo = self.tmp.name
        self._old = os.environ.pop("CHILLBEE_HEADLESS", None)

    def tearDown(self):
        os.environ.pop("CHILLBEE_HEADLESS", None)
        if self._old is not None:
            os.environ["CHILLBEE_HEADLESS"] = self._old
        self.tmp.cleanup()

    def lock(self, age=0):
        p = os.path.join(self.repo, run_lock.LOCK)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "w") as fh:
            fh.write("x")
        os.utime(p, (time.time() - age, time.time() - age))

    def edit(self, rel, new, old="x"):
        return guard_shell.decide("Edit", {"file_path": os.path.join(self.repo, rel), "old_string": old,
                                           "new_string": new}, repo=self.repo)

    def test_shared_lock_constants(self):
        self.assertEqual(guard_shell.LOCK, run_lock.LOCK)
        self.assertEqual(guard_shell.STALE, run_lock.STALE)

    def test_rule8_blocks_approved_edit(self):
        r = self.edit("game/specs/0.5.md", "status: approved")
        self.assertIn("approve_spec.py", r)
        self.assertIn("AskUserQuestion", r)

    def test_rule8_blocks_write(self):
        r = guard_shell.decide("Write", {"file_path": os.path.join(self.repo, "game/specs/0.5.md"),
                                         "content": "---\nstatus: approved\n---\n"}, repo=self.repo)
        self.assertIn("designer-only-approval", r)

    def test_unrelated_spec_edit_passes(self):
        self.assertIsNone(self.edit("game/specs/0.5.md", "status: draft"))
        self.assertIsNone(self.edit("game/specs/0.5.md", "a line about approved things"))

    def test_other_file_passes(self):
        self.assertIsNone(self.edit("_meta/drafts/note.md", "status: approved"))

    def test_rule6_fresh_lock_blocks(self):
        self.lock()
        self.assertIn("goal-run-owns-game", self.edit("game/scripts/a.gd", "y"))

    def test_rule6_stale_lock_and_headless_pass(self):
        self.lock(run_lock.STALE + 60)
        self.assertIsNone(self.edit("game/scripts/a.gd", "y"))
        self.lock()
        os.environ["CHILLBEE_HEADLESS"] = "1"
        self.assertIsNone(self.edit("game/scripts/a.gd", "y"))


if __name__ == "__main__":
    unittest.main()
