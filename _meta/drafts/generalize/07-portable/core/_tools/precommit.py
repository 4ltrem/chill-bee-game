#!/usr/bin/env python3
"""Run the floor checks: every command in project.json `checks.pre_commit` (or `checks.ci` with --ci).

    python -I _tools/precommit.py          # called by .git/hooks/pre-commit
    python -I _tools/precommit.py --ci     # the CI job (pre_commit list, then the ci list)

A command's first word `python` is replaced by the interpreter running this script, so the same list works
where Python is called python3 or py. Stops at nothing: every check runs, then exit 1 if any failed.
A check whose script is missing is reported and skipped (a fresh install may not have every tool yet).
Standard library only.
"""
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import project  # noqa: E402


def run(cmds):
    root = project.root()
    failed = []
    for cmd in cmds:
        cmd = list(cmd)
        if cmd and cmd[0] in ("python", "python3", "py"):
            cmd[0] = sys.executable
        script = next((c for c in cmd[1:] if c.endswith(".py")), None)
        if script and not (root / script).is_file():
            print(f"precommit: skip {' '.join(cmd[1:])} (script missing)")
            continue
        r = subprocess.run(cmd, cwd=root)
        if r.returncode != 0:
            failed.append(" ".join(cmd[1:]))
    for f in failed:
        print(f"precommit: FAILED {f}", file=sys.stderr)
    return 1 if failed else 0


def main(argv):
    cmds = list(project.get("checks.pre_commit", []) or [])
    if "--ci" in argv:
        cmds += list(project.get("checks.ci", []) or [])
    return run(cmds)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
