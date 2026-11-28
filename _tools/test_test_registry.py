#!/usr/bin/env python3
"""Tests for test_registry.py on temp .gd files (no Godot).

    python -I _tools/test_test_registry.py

Standard library only.
"""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import test_registry as tr  # noqa: E402

RUNNER = '''extends "res://tests/test_b.gd"

const X1_TESTS: Array[String] = [
	"t_x1_only_here",
]

func _run() -> void:
	var tests: Array[String] = [
		# area one: "t_in_a_comment"
		"t_one", "t_two",
		"t_three",   # trailing comment "t_comment_two"
	]
	var only: String = "t_after_list"
'''

TEST_B = '''extends "res://tests/test_a.gd"

func t_two() -> void:
	var s := "func t_in_string()"
	pass

func t_three() -> void:
	pass

func t_probe_user_dir() -> void:
	pass
'''

TEST_A = '''extends "res://tests/test_base.gd"

func t_one() -> void:
	pass
	func t_indented_not_counted():
'''

BASE = '''extends SceneTree

func _helper() -> void:
	pass
'''

RETIRED = '''extends "res://tests/test_base.gd"

func t_retired_one() -> void:
	pass
'''


class Registry(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.game = Path(self.tmp.name) / "game"
        tests = self.game / "tests"
        (tests / "retired").mkdir(parents=True)
        self.runner = tests / "run_tests.gd"
        self.files = {"run_tests.gd": RUNNER, "test_b.gd": TEST_B, "test_a.gd": TEST_A, "test_base.gd": BASE,
                      "retired/test_old.gd": RETIRED, "test_outside.gd": 'extends SceneTree\n\nfunc t_not_chained() -> void:\n\tpass\n'}
        for name, text in self.files.items():
            (tests / name).write_text(text, encoding="utf-8")

    def tearDown(self):
        self.tmp.cleanup()

    def write(self, name, text):
        (self.game / "tests" / name).write_text(text, encoding="utf-8")

    def test_chain_follows_extends(self):
        names = [p.name for p in tr.chain_files(self.runner, self.game)]
        self.assertEqual(names, ["run_tests.gd", "test_b.gd", "test_a.gd", "test_base.gd"])

    def test_registered_reads_only_the_tests_list(self):
        self.assertEqual(tr.registered_tests(self.runner), ["t_one", "t_two", "t_three"])

    def test_defined_skips_strings_indent_probes_and_unchained(self):
        self.assertEqual(sorted(tr.defined_tests(self.runner, self.game)), ["t_one", "t_three", "t_two"])

    def test_clean_tree_passes(self):
        self.assertEqual(tr.check(self.runner, self.game), ([], []))

    def test_unlisted_function_is_reported(self):
        self.write("test_a.gd", TEST_A + "\nfunc t_new_unlisted() -> void:\n\tpass\n")
        self.assertEqual(tr.check(self.runner, self.game), (["t_new_unlisted"], []))

    def test_listed_name_without_function_is_reported(self):
        self.write("run_tests.gd", RUNNER.replace('"t_three",', '"t_three", "t_gone",'))
        self.assertEqual(tr.check(self.runner, self.game), ([], ["t_gone"]))

    def test_deleted_list_entry_is_reported(self):
        self.write("run_tests.gd", RUNNER.replace('"t_one", ', ""))
        self.assertEqual(tr.check(self.runner, self.game), (["t_one"], []))

    def test_retired_file_in_chain_is_not_counted(self):
        self.write("test_base.gd", 'extends "res://tests/retired/test_old.gd"\n')
        self.assertEqual(tr.check(self.runner, self.game), ([], []))

    def test_fixed_fps_const_read_one_or_multi_line_and_not_registered(self):   # G3
        self.assertEqual(tr.fixed_fps_tests(self.runner), [])   # absent: nothing changes
        one = RUNNER.replace("func _run", 'const FIXED_FPS_TESTS: Array[String] = ["t_two", "t_one"]   # "t_c"\n\nfunc _run')
        self.write("run_tests.gd", one)
        self.assertEqual(tr.fixed_fps_tests(self.runner), ["t_two", "t_one"])
        self.assertEqual(tr.registered_tests(self.runner), ["t_one", "t_two", "t_three"])
        multi = RUNNER.replace("func _run", 'const FIXED_FPS_TESTS: Array[String] = [\n\t"t_three",   # "t_x"\n\t"t_one",\n]\n\nfunc _run')
        self.write("run_tests.gd", multi)
        self.assertEqual(tr.fixed_fps_tests(self.runner), ["t_three", "t_one"])
        self.assertEqual(tr.check(self.runner, self.game), ([], []))
        self.write("run_tests.gd", RUNNER.replace("func _run", "const FIXED_FPS_TESTS: Array[String] = []\n\nfunc _run"))
        self.assertEqual(tr.fixed_fps_tests(self.runner), [])
        self.assertEqual(tr.fixed_fps_tests(self.runner.with_name("nope.gd")), [])

    def test_no_list_raises(self):
        self.write("run_tests.gd", 'extends "res://tests/test_b.gd"\n')
        with self.assertRaises(ValueError):
            tr.registered_tests(self.runner)


if __name__ == "__main__":
    unittest.main()
