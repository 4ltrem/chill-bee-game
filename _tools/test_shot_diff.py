#!/usr/bin/env python3
"""Tests for shot_diff.py on small generated images in a temp folder.

    python -I _tools/test_shot_diff.py
"""
import contextlib
import io
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))  # -I leaves the script's folder off sys.path
import shot_diff  # noqa: E402
from shot_diff import Image  # noqa: E402  (shot_diff finds Pillow under -I)


def run(a, b, *extra):
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        code = shot_diff.main([str(a), str(b), *extra])
    return code, out.getvalue()


class ShotDiffTest(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.a, self.b = self.tmp / "a", self.tmp / "b"
        (self.a / "sub").mkdir(parents=True)
        (self.b / "sub").mkdir(parents=True)

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def img(self, folder, rel, color=(10, 20, 30), size=(10, 10), block=None):
        im = Image.new("RGB", size, color)
        if block:
            im.paste(block[1], block[0])
        im.save(folder / rel)

    def test_mean_abs_diff(self):
        self.assertEqual(shot_diff.mean_abs_diff(b"\x00\x0a", b"\x04\x00"), 7.0)
        self.assertEqual(shot_diff.mean_abs_diff(b"", b""), 0.0)

    def test_identical_exit_0(self):
        self.img(self.a, "x.png")
        self.img(self.b, "x.png")
        self.img(self.a, "sub/y.png")
        self.img(self.b, "sub/y.png")
        code, out = run(self.a, self.b)
        self.assertEqual(code, 0)
        self.assertIn("shot_diff: 2 compared, 0 over 2, 0 only-in-A, 0 only-in-B", out)

    def test_changed_block_over_limit(self):
        self.img(self.a, "x.png")
        self.img(self.b, "x.png", block=((0, 0, 10, 5), (255, 255, 255)))
        code, out = run(self.a, self.b)
        self.assertEqual(code, 1)
        self.assertIn("over 2:", out)
        self.assertIn("  x.png", out)
        self.assertIn("1 over 2", out)
        code, _ = run(self.a, self.b, "--limit", "255")
        self.assertEqual(code, 0)

    def test_small_change_under_limit(self):
        self.img(self.a, "x.png")
        self.img(self.b, "x.png", block=((0, 0, 1, 1), (11, 21, 31)))
        code, _ = run(self.a, self.b)
        self.assertEqual(code, 0)

    def test_missing_file_exit_1(self):
        self.img(self.a, "only_a.png")
        self.img(self.b, "only_b.png")
        code, out = run(self.a, self.b)
        self.assertEqual(code, 1)
        self.assertIn("only in A:", out)
        self.assertIn("only in B:", out)
        self.assertIn("0 compared, 0 over 2, 1 only-in-A, 1 only-in-B", out)

    def test_size_mismatch_fails(self):
        self.img(self.a, "x.png", size=(10, 10))
        self.img(self.b, "x.png", size=(12, 10))
        code, out = run(self.a, self.b)
        self.assertEqual(code, 1)
        self.assertIn("size mismatch:", out)


if __name__ == "__main__":
    unittest.main()
