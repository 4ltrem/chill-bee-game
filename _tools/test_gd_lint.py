"""Tests for gd_lint.py: one fixture per pattern plus the legal shapes. Run: python -I _tools/test_gd_lint.py"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gd_lint as gl


def rules(text):
    return [m[0] for _, m in ((n, msg) for n, msg in gl.lint_text(text))]


def letters(text):
    return [msg[0] for _, msg in gl.lint_text(text)]


class T(unittest.TestCase):
    def test_a_dict_default(self):
        self.assertEqual(letters("func f(d: Dictionary = {}) -> void:\n\tpass\n"), ["a"])
        self.assertEqual(letters("static func f(x: int, d: Dictionary = {\"a\": 1}):\n\tpass\n"), ["a"])

    def test_a_legal_dictionaries(self):
        self.assertEqual(letters('const A: Dictionary = {"a": 1}\nvar b: Dictionary = {}\nfunc f(d: Dictionary) -> void:\n\tpass\n'), [])

    def test_b_merged(self):
        self.assertEqual(letters("var x = a.merged(b)\n"), ["b"])

    def test_c_index_as_array(self):
        self.assertEqual(letters('var x = d["list"] as Array[int]\n'), ["c"])

    def test_d_empty_in_dict_literal(self):
        self.assertEqual(letters('var d = {"k": [] as Array[int]}\n'), ["d"])
        self.assertEqual(letters('var d = {\n\t"k": [] as Array[int],\n}\n'), ["d"])

    def test_legal_array_cast(self):
        self.assertEqual(letters("_ui.fit([hive_rect, cen_rect] as Array[Rect2], gap)\n"), [])
        self.assertEqual(letters("var a = [] as Array[int]\n"), [])

    def test_l73_fixed_shape(self):
        fixed = ('func uncap_fork() -> void:\n\tvar a: Array[int] = []\n\tvar d := {}\n'
                 '\td["k"] = a\n\tvar b: Array[int] = []\n\tb.assign(d["k"])\n')
        self.assertEqual(letters(fixed), [])

    def test_comments_and_strings_ignored(self):
        self.assertEqual(letters('# a.merged(b)\nvar s = ".merged("   # func f(d: Dictionary = {})\n'), [])

    def test_exit_codes(self):
        import tempfile
        d = Path(tempfile.mkdtemp())
        (d / "ok.gd").write_text("var x = 1\n", encoding="utf-8")
        (d / "bad.gd").write_text("var x = a.merged(b)\n", encoding="utf-8")
        self.assertEqual(gl.main([str(d / "ok.gd")]), 0)
        self.assertEqual(gl.main([str(d / "bad.gd")]), 1)


if __name__ == "__main__":
    unittest.main()
