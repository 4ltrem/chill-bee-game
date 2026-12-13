"""Tests for run_lock.py: python -I _tools/test_run_lock.py (temp dirs only, never the real lock)."""
import contextlib
import io
import os
import sys
import tempfile
import time
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import run_lock  # noqa: E402


def make_lock(root, age_s=0):
    path = os.path.join(root, run_lock.LOCK)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as fh:
        fh.write("x")
    t = time.time() - age_s
    os.utime(path, (t, t))


def refuse(root):
    """(exit code or None, printed text) of refuse_if_live."""
    out = io.StringIO()
    code = None
    with contextlib.redirect_stdout(out):
        try:
            run_lock.refuse_if_live("godot_run", root)
        except SystemExit as e:
            code = e.code
    return code, out.getvalue()


class RunLockTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = self.tmp.name
        self._old = os.environ.pop("CHILLBEE_HEADLESS", None)

    def tearDown(self):
        os.environ.pop("CHILLBEE_HEADLESS", None)
        if self._old is not None:
            os.environ["CHILLBEE_HEADLESS"] = self._old
        self.tmp.cleanup()

    def test_fresh_lock_refuses(self):
        make_lock(self.root)
        code, text = refuse(self.root)
        self.assertEqual(code, 1)
        self.assertIn("goal run owns game/", text)

    def test_stale_lock_passes(self):
        make_lock(self.root, run_lock.STALE + 60)
        self.assertEqual(refuse(self.root)[0], None)

    def test_no_lock_passes(self):
        self.assertEqual(refuse(self.root)[0], None)

    def test_headless_child_passes(self):
        make_lock(self.root)
        os.environ["CHILLBEE_HEADLESS"] = "1"
        self.assertEqual(refuse(self.root)[0], None)

    def test_lock_live(self):
        self.assertFalse(run_lock.lock_live(self.root))
        make_lock(self.root)
        self.assertTrue(run_lock.lock_live(self.root))


if __name__ == "__main__":
    unittest.main()
