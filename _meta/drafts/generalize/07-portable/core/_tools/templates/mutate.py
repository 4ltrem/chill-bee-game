#!/usr/bin/env python3
"""TEMPLATE: prove the tests catch real faults. Apply each named mutation to a copy, run the tests it names, and
expect them to fail.

    python -I _tools/templates/mutate.py [NAME ...] [--file tests/mutations.json]

mutations.json: [{"name", "file", "find", "replace", "expect": [test names]}]. A mutation is CAUGHT when every
test in `expect` fails, MISSED when one passes, BROKEN when `find` is not in the file or an expected test was
already red before the mutation (a red test catches nothing). Kept from the original: the verdict logic and the
copy-apply-restore loop. Emptied: the engine's test runner; it now runs project.json tests.command with the
names joined by commas in the environment variable TEST_ONLY, and reads PASS/FAIL lines (tests.pass_line /
tests.fail_line). Long runs go to the script-runner. Standard library only.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project  # noqa: E402

ROOT = project.ROOT


def run_tests(folder, names):
    cmd = project.get("tests.command", [])
    if not cmd:
        raise SystemExit("mutate: set tests.command in _tools/project.json first")
    p = subprocess.run(cmd, cwd=folder, capture_output=True, text=True, encoding="utf-8", errors="replace",
                       env={**os.environ, "TEST_ONLY": ",".join(names)})
    out = p.stdout + p.stderr
    failed = set(re.findall(project.get("tests.fail_line", r"^FAIL (\S+)"), out, re.M))
    passed = set(re.findall(project.get("tests.pass_line", r"^PASS (\S+)"), out, re.M))
    return passed, failed


def verdict(m, passed, failed, red_before):
    expect = set(m.get("expect", []))
    if expect & red_before:
        return "BROKEN (already red: " + ", ".join(sorted(expect & red_before)) + ")"
    return "CAUGHT" if expect and expect <= failed else "MISSED (" + ", ".join(sorted(expect & passed)) + " passed)"


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    path = Path(argv[argv.index("--file") + 1]) if "--file" in argv else ROOT / "tests" / "mutations.json"
    wanted = [a for a in argv if not a.startswith("--") and a != str(path)]
    mutations = [m for m in json.loads(path.read_text(encoding="utf-8")) if not wanted or m["name"] in wanted]
    expected = sorted({t for m in mutations for t in m.get("expect", [])})
    _, red_before = run_tests(ROOT, expected)
    bad = 0
    for m in mutations:
        scratch = project.path("paths.throwaway", "reports/_runs")   # inside the repo (repo-only rule)
        scratch.mkdir(parents=True, exist_ok=True)
        work = Path(tempfile.mkdtemp(prefix="mutate-", dir=scratch))
        try:
            skip = project.get("paths.throwaway", "reports/_runs").split("/")[0]
            shutil.copytree(ROOT, work / "copy", ignore=shutil.ignore_patterns(".git", skip, "__pycache__"))
            target = work / "copy" / m["file"]
            text = target.read_text(encoding="utf-8")
            if m["find"] not in text:
                print(f"BROKEN {m['name']}: `find` occurs 0 times in {m['file']}")
                bad += 1
                continue
            target.write_text(text.replace(m["find"], m["replace"], 1), encoding="utf-8")
            passed, failed = run_tests(work / "copy", m.get("expect", []))
            v = verdict(m, passed, failed, red_before)
            print(f"{v.split(' ')[0]:7} {m['name']}: {v}")
            bad += not v.startswith("CAUGHT")
        finally:
            shutil.rmtree(work, ignore_errors=True)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
