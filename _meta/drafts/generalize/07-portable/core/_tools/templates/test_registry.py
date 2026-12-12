#!/usr/bin/env python3
"""TEMPLATE: every test function is wired to run, and every wired name has a function (a floor check).

    python -I _tools/templates/test_registry.py

Why: a test that exists but is never run passes forever (04-learnings, theme A "tests that lie"). The original
compared an engine's test runner list with its test functions; that parsing is emptied. Fill the three settings:
where test functions are defined, how they are named, and where the runner lists them. Add it to project.json
checks.pre_commit once filled. Standard library only.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TEST_FILES = []                          # e.g. ["tests/**/*.py"]
TEST_DEF = re.compile(r"^\s*def (test_\w+)")
RUNNER = None                            # e.g. ROOT / "tests" / "run_list.txt"; None = the runner discovers tests itself
RUNNER_NAME = re.compile(r"\b(test_\w+)\b")


def check(root=ROOT):
    defined = {m.group(1) for g in TEST_FILES for p in root.glob(g)
               for line in p.read_text(encoding="utf-8", errors="replace").splitlines() for m in [TEST_DEF.match(line)] if m}
    if RUNNER is None:
        return [], []
    listed = set(RUNNER_NAME.findall(Path(RUNNER).read_text(encoding="utf-8")))
    return sorted(defined - listed), sorted(listed - defined)


def main():
    unwired, missing = check()
    for n in unwired:
        print(f"test_registry: {n} is defined but never run")
    for n in missing:
        print(f"test_registry: {n} is listed but has no function")
    if not TEST_FILES:
        print("test_registry: template not filled (TEST_FILES empty); nothing checked")
    return 1 if unwired or missing else 0


if __name__ == "__main__":
    sys.exit(main())
