#!/usr/bin/env python3
"""The enforcement floor: the checks every commit passes, whatever agent tool (or person) made it.

    python -I _tools/floor.py pre-commit      called by .githooks/pre-commit
    python -I _tools/floor.py ci              called by CI (ci.example.yml)

Runs, in order: every `_tools/*.py` compiles (a broken hook script would fail silently at run time), then each
command in project.json `checks.pre_commit` (or `checks.ci`), from the repo root with `python -I`. Stops at the
first failure and exits 1 with that check's output. Ported from the original workspace's .githooks/pre-commit,
whose compile step was inline interpreter code; here it is this script. Standard library only.
"""
import py_compile
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import project  # noqa: E402

ROOT = project.ROOT


def compiles():
    bad = []
    for f in sorted((ROOT / "_tools").rglob("*.py")):
        try:
            py_compile.compile(str(f), doraise=True, cfile=None)
        except py_compile.PyCompileError as e:
            bad.append(f"{f.relative_to(ROOT).as_posix()}: {e.msg.strip().splitlines()[-1]}")
    return bad


def main(argv):
    phase = argv[0] if argv else "pre-commit"
    bad = compiles()
    if bad:
        print("floor: a script in _tools/ does not compile:\n  " + "\n  ".join(bad), file=sys.stderr)
        return 1
    key = "checks.ci" if phase == "ci" else "checks.pre_commit"
    for cmd in project.get(key, []):
        p = subprocess.run([sys.executable, "-I", *cmd], cwd=ROOT, capture_output=True, text=True,
                           encoding="utf-8", errors="replace")
        if p.returncode != 0:
            print((p.stdout + p.stderr).strip(), file=sys.stderr)
            print(f"floor: {' '.join(cmd)} failed (above)", file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
