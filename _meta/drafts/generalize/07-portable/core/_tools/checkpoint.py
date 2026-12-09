#!/usr/bin/env python3
"""Commit work in progress on the current branch, with the last test run's counts in the message (04-learnings §F, L1).

    python -I _tools/checkpoint.py "what changed" [--dry-run] [path ...]

Paths default to project.json `checkpoint.paths` (default ["."]: everything changed). The subject starts with
the version read from `checkpoint.version_file` by `checkpoint.version_regex` (one group; "wip" when there is
none). It refuses on a detached HEAD, while the run lock (`guard.run_lock.path`, or `checkpoint.lock_file`) is
fresh (a build loop owns the tree then), and when a path in the never-commit list (`end_of_day.never_staged`)
would be staged. Never pushes: a push needs the owner's yes.

Test counts, so a WIP commit never says "green" from a stale run (04-learnings §A, L47):
  - `checkpoint.count_command` (list): run it; its output is matched by `checkpoint.count_regex` (two groups:
    passed, failed; default "(\\d+) passed\\D+(\\d+) failed"); or
  - `checkpoint.test_log_glob` (e.g. "reports/_runs/*/unit.log"): each log's lines matching
    `checkpoint.pass_regex` / `checkpoint.fail_regex` (default ^PASS\\s+(\\S+) / ^FAIL\\s+(\\S+), group 1 = test name)
    give each test's newest result; a log that matches `checkpoint.partial_regex` (a filtered run) says nothing
    about the whole suite, so the newest full log is the base and every newer partial log is laid over it.
With neither set, the message says "no test run". The commit message ends with `commit.attribution` when set.
Standard library only.
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402


def git(*args, root=None):
    p = subprocess.run(["git", *args], cwd=root or project.root(), capture_output=True, text=True, encoding="utf-8")
    return p.returncode, (p.stdout + p.stderr).strip()


def counts_from_logs(root):
    glob = project.get("checkpoint.test_log_glob", "")
    if not glob:
        return None
    pass_re = re.compile(project.get("checkpoint.pass_regex", r"^PASS\s+(\S+)"), re.M)
    fail_re = re.compile(project.get("checkpoint.fail_regex", r"^FAIL\s+(\S+)"), re.M)
    partial = project.get("checkpoint.partial_regex", "")
    logs = sorted(root.glob(glob), key=lambda p: (p.parent.name, p.name))
    texts = [(log, log.read_text(encoding="utf-8", errors="replace")) for log in logs]
    full = [i for i, (_, t) in enumerate(texts) if not (partial and re.search(partial, t, re.M))]
    if not full:
        return None   # a partial run says nothing about the suite
    results = {}
    for _, text in texts[full[-1]:]:
        for m in pass_re.finditer(text):
            results[m.group(1)] = "PASS"
        for m in fail_re.finditer(text):
            results[m.group(1)] = "FAIL"
    newer = len(texts) - 1 - full[-1]
    source = texts[full[-1]][0].relative_to(root).as_posix() + (f" + {newer} newer partial run(s)" if newer else "")
    failed = sum(1 for v in results.values() if v == "FAIL")
    return (len(results) - failed, failed, source)


def counts_from_command(root):
    cmd = project.get("checkpoint.count_command") or []
    if not cmd:
        return None
    try:
        p = subprocess.run(cmd, cwd=root, capture_output=True, text=True, encoding="utf-8", errors="replace",
                           timeout=1800)
    except (OSError, subprocess.SubprocessError):
        return None
    m = re.search(project.get("checkpoint.count_regex", r"(\d+) passed\D+(\d+) failed"), p.stdout + p.stderr)
    return (int(m.group(1)), int(m.group(2)), " ".join(cmd)[:60]) if m else None


def test_counts(root=None):
    """(passed, failed, source) or None."""
    root = root or project.root()
    return counts_from_command(root) or counts_from_logs(root)


def version(root=None):
    """The version string the regex finds in the version file; `wip` when there is none."""
    root = root or project.root()
    rel = project.get("checkpoint.version_file", "")
    f = root / rel if rel else None
    m = re.search(project.get("checkpoint.version_regex", r"(\d+\.\d+)"), f.read_text(encoding="utf-8"), re.M) \
        if f and f.is_file() else None
    return m.group(1) if m else "wip"


def message(ver, note, counts, attribution=None):
    state = (f"WIP, {counts[1]} test fails" if counts[1] else "tests green") if counts else "WIP, no test run"
    body = f"Last test run: {counts[0]} passed, {counts[1]} failed ({counts[2]}).\n\n" if counts else ""
    attribution = project.get("commit.attribution", "") if attribution is None else attribution
    return f"{ver} checkpoint: {note} ({state})\n\n{body}{attribution}".rstrip() + "\n"


def main(argv=None, root=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("note")
    ap.add_argument("paths", nargs="*")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args(argv)
    root = root or project.root()
    code, branch = git("symbolic-ref", "--short", "HEAD", root=root)   # also names a branch with no commit yet
    if code or not branch:
        print("checkpoint: detached HEAD, not on a branch; refused")
        return 2
    lock = project.get("checkpoint.lock_file") or project.get("guard.run_lock.path", "")
    if lock and (root / lock).exists():
        print(f"checkpoint: a build run is live ({lock}); it commits its own checkpoints; refused")
        return 2
    paths = a.paths or [p for p in project.get("checkpoint.paths", ["."]) if (root / p).exists()]
    msg = message(version(root), a.note, test_counts(root))
    _, changed = git("status", "--porcelain", "--", *paths, root=root)
    if not changed:
        print("checkpoint: nothing to commit in " + ", ".join(paths))
        return 0
    print(changed + "\n\n" + msg)
    if a.dry_run:
        return 0
    code, out = git("add", "--", *paths, root=root)
    if not code:
        import end_of_day   # the never-staged list lives there; lazy so this script stays usable alone
        bad = end_of_day.never_staged(git("diff", "--cached", "--name-only", root=root)[1].splitlines())
        if bad:
            git("reset", "-q", "--", *paths, root=root)   # leave the index as it was found
            print("checkpoint: refused, never-commit paths would be staged: " + ", ".join(bad[:5]))
            return 2
        code, out = git("commit", "-m", msg, root=root)
    print(out.splitlines()[0] if out else "")
    return code


if __name__ == "__main__":
    sys.exit(main())
