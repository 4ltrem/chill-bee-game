#!/usr/bin/env python3
"""Run every _tools/test_*.py at once, one process each, and report each file's result and wall time.

    python -I _tools/py_tests.py                 # all _tools/test_*.py in parallel
    python -I _tools/py_tests.py --only a,b      # only test_a.py and test_b.py (names with or without test_/.py)
    python -I _tools/py_tests.py --selftest      # check this runner on two generated files (one pass, one fail)

Each child runs `python -I _tools/py_tests.py --child <file>` from the repo root, which loads the
test file by path with importlib and runs it through a small unittest runner that times every
test method, so no test file needs editing. The parent prints one line per file (OK/FAIL, wall s)
with its 5 slowest methods, the output of any failing file, and exits 1 if any file fails or
crashes. Plan: _meta/drafts/0.3.2/plan-fast-tests.md, criterion 11, task P1. Standard library only.
"""
import argparse
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
REPO = TOOLS.parent
MARK = "@@PY_TESTS_TIMES@@ "
SLOWEST = 5


class TimedResult(unittest.TextTestResult):
    """TextTestResult that records each test method's wall time."""

    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.times = []
        self._t0 = {}

    def startTest(self, test):
        self._t0[test.id()] = time.perf_counter()
        super().startTest(test)

    def stopTest(self, test):
        super().stopTest(test)
        t0 = self._t0.pop(test.id(), None)
        if t0 is not None:
            self.times.append((test.id(), time.perf_counter() - t0))


def run_child(path):
    """Load one test file by path and run its tests; print the timings on a marker line."""
    path = Path(path).resolve()
    sys.argv = [str(path)]
    spec = importlib.util.spec_from_file_location(path.stem, path)
    mod = importlib.util.module_from_spec(spec)
    sys.modules[path.stem] = mod
    spec.loader.exec_module(mod)
    suite = unittest.defaultTestLoader.loadTestsFromModule(mod)
    runner = unittest.TextTestRunner(stream=sys.stderr, verbosity=1, resultclass=TimedResult)
    result = runner.run(suite)
    slow = sorted(result.times, key=lambda x: -x[1])[:SLOWEST]
    sys.stdout.flush()
    print(MARK + json.dumps({"run": result.testsRun, "slow": slow}), flush=True)
    return 0 if result.wasSuccessful() and result.testsRun > 0 else 1


def is_test_file(path):
    """A test_*.py that never mentions unittest is a tool, not tests (test_registry.py checks run_tests.gd)."""
    return "unittest" in path.read_text(encoding="utf-8", errors="replace")


def find_files(only=None, folder=TOOLS):
    files = [f for f in sorted(Path(folder).glob("test_*.py")) if is_test_file(f)]
    if not only:
        return files
    want = set()
    for name in only.split(","):
        name = name.strip()
        if not name:
            continue
        if not name.startswith("test_"):
            name = "test_" + name
        if not name.endswith(".py"):
            name += ".py"
        want.add(name)
    missing = want - {f.name for f in files}
    if missing:
        raise SystemExit("py_tests: no such test file: " + ", ".join(sorted(missing)))
    return [f for f in files if f.name in want]


def run_all(files):
    """Launch every file at once, wait for all, print a line per file; return (exit code, wall s)."""
    env = dict(os.environ, PYTHONIOENCODING="utf-8")
    t0 = time.perf_counter()
    procs = []
    for f in files:
        p = subprocess.Popen([sys.executable, "-I", str(Path(__file__).resolve()), "--child", str(f)],
                             cwd=str(REPO), env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        procs.append((f, p, time.perf_counter()))
    rows = [None] * len(procs)

    def collect(i, f, p, start):   # one thread per child, so each file's wall time ends when it does
        out, _ = p.communicate()
        rows[i] = (f, p.returncode, time.perf_counter() - start, out.decode("utf-8", errors="replace"))

    threads = [threading.Thread(target=collect, args=(i, *row)) for i, row in enumerate(procs)]
    for t in threads:
        t.start()
    for t in threads:
        t.join()
    wall = time.perf_counter() - t0
    bad = 0
    for f, code, secs, out in rows:
        info, lines = None, []
        for line in out.splitlines():
            if line.startswith(MARK):
                try:
                    info = json.loads(line[len(MARK):])
                except ValueError:
                    pass
            else:
                lines.append(line)
        ok = code == 0 and info is not None
        bad += not ok
        ran = f"{info['run']} tests" if info else "crashed"
        print(f"{'OK  ' if ok else 'FAIL'}  {f.name}  {secs:.1f} s  ({ran}, exit {code})")
        for name, t in (info or {}).get("slow", []):
            print(f"        {t:7.2f} s  {name}")
        if not ok:
            print("    --- output ---")
            for line in lines[-60:]:
                print("    " + line)
    print(f"{len(files) - bad}/{len(files)} files OK, wall {wall:.1f} s")
    return (1 if bad or not files else 0), wall


PASS_FILE = '''import sys, unittest
class T(unittest.TestCase):
    def test_a(self):
        self.assertEqual(1 + 1, 2)
    def test_b(self):
        self.assertTrue(True)
if __name__ == "__main__":
    unittest.main()
'''
FAIL_FILE = '''import unittest
class T(unittest.TestCase):
    def test_ok(self):
        pass
    def test_bad(self):
        self.assertEqual(1, 2, "selftest failure on purpose")
'''


def selftest():
    """Two generated files in a temp folder: one passes, one fails. The run must exit 1 and show both."""
    d = Path(tempfile.mkdtemp(prefix="py_tests_"))
    try:
        (d / "test_pass.py").write_text(PASS_FILE, encoding="utf-8")
        (d / "test_fail.py").write_text(FAIL_FILE, encoding="utf-8")
        code, _ = run_all(find_files(folder=d))
    finally:
        shutil.rmtree(d, ignore_errors=True)
    if code == 1:
        print("selftest: PASS (the failing file gave exit 1)")
        return 0
    print(f"selftest: FAIL (expected exit 1, got {code})")
    return 1


def main(argv=None):
    if hasattr(sys.stdout, "reconfigure"):   # 0.2 T8.1: French/em-dash test output crashed the cp1252 console print
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--only", help="comma-separated test files to run (e.g. generate,goal_agent)")
    ap.add_argument("--selftest", action="store_true", help="check this runner on two generated test files")
    ap.add_argument("--child", help=argparse.SUPPRESS)
    args = ap.parse_args(argv)
    if args.child:
        return run_child(args.child)
    if args.selftest:
        return selftest()
    code, _ = run_all(find_files(args.only))
    return code


if __name__ == "__main__":
    sys.exit(main())
