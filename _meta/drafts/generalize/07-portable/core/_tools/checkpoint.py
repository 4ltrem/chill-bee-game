"""Commit work in progress on the current branch (`main`), with the last unit run's counts in the message (learnings L1).

    python -I _tools/checkpoint.py "item 14 fix-round edits" [--dry-run] [path ...]

Paths default to the build folders (game/scripts, scenes, materials, tests, specs) and _tools/. The subject starts
with the milestone number from `game/project.godot` (0.2.0 -> 0.2). It refuses on a detached HEAD and while a goal run
holds its lock (the goal agent owns game/ then). Never pushes: origin gets a push only when green, with the designer's
yes (milestone branches dropped, designer 2026-11-21).
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import project  # noqa: E402

ROOT = project.ROOT
DEFAULT_PATHS = project.get("commit.checkpoint_paths", ["_tools"])
LOCK = project.get("guard.run_lock", "_meta/usage/goal-run.lock")
TRAILER = project.get("commit.trailer", "")   # the agent tool's attribution line, if the project wants one


def git(*args, root=None):
    p = subprocess.run(["git", *args], cwd=root or ROOT, capture_output=True, text=True, encoding="utf-8")
    return p.returncode, (p.stdout + p.stderr).strip()


def unit_counts(root=None):
    """(passed, failed, source) from each test's newest result: the newest full-suite unit log, with every newer
    `--only` log laid over it (L47: item 15's WIP commits said "unit green" from the last full run while 3 tests
    that newer `--only` runs had turned red were still failing). None when there is no full run."""
    glob = project.get("tests.log_glob", "")
    if not glob:
        return None   # no test runner set up yet (project.json "tests")
    logs = sorted((root or ROOT).glob(glob), key=lambda p: p.parent.name)
    texts = [(log, log.read_text(encoding="utf-8", errors="replace")) for log in logs]
    full = [i for i, (_, text) in enumerate(texts) if "CB_ONLY: running" not in text]
    if not full:
        return None   # a partial run says nothing about the suite
    results = {}
    for _, text in texts[full[-1]:]:
        for m in re.finditer(r"^(PASS|FAIL)\s+(\S+)", text, re.M):   # the project's runner prints this shape
            results[m.group(2)] = m.group(1)
    newer = len(texts) - 1 - full[-1]
    source = texts[full[-1]][0].relative_to(root or ROOT).as_posix() + (f" + {newer} newer --only run(s)" if newer else "")
    failed = sum(1 for v in results.values() if v == "FAIL")
    return (len(results) - failed, failed, source)


def milestone(root=None):
    """The milestone from commit.version_file / commit.version_regex (group 1); `wip` when there is none."""
    vf, rx = project.get("commit.version_file", ""), project.get("commit.version_regex", "")
    proj = (root or ROOT) / vf if vf else None
    m = re.search(rx, proj.read_text(encoding="utf-8"), re.M) if proj and rx and proj.is_file() else None
    return m.group(1) if m else "wip"


def message(version, note, counts):
    state = (f"WIP, {counts[1]} unit fails" if counts[1] else "unit green") if counts else "WIP, no unit run"
    body = f"Last unit run: {counts[0]} passed, {counts[1]} failed ({counts[2]}).\n\n" if counts else ""
    return f"{version} checkpoint: {note} ({state})\n\n{body}{TRAILER}".rstrip() + "\n"


def main(argv=None, root=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("note")
    ap.add_argument("paths", nargs="*")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args(argv)
    root = root or ROOT
    code, branch = git("symbolic-ref", "--short", "HEAD", root=root)   # also names a branch with no commit yet
    if code or not branch:
        print("checkpoint: detached HEAD, not on a branch; refused")
        return 2
    if (root / LOCK).exists():
        print(f"checkpoint: a goal run is live ({LOCK}); it commits its own checkpoints; refused")
        return 2
    paths = a.paths or [p for p in DEFAULT_PATHS if (root / p).exists()]
    msg = message(milestone(root), a.note, unit_counts(root))
    _, changed = git("status", "--porcelain", "--", *paths, root=root)
    if not changed:
        print("checkpoint: nothing to commit in " + ", ".join(paths))
        return 0
    print(changed + "\n\n" + msg)
    if a.dry_run:
        return 0
    code, out = git("add", "--", *paths, root=root)
    if not code:
        code, out = git("commit", "-m", msg, root=root)
    print(out.splitlines()[0] if out else "")
    return code


if __name__ == "__main__":
    sys.exit(main())
