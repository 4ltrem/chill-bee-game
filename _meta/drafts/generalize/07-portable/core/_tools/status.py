#!/usr/bin/env python3
"""Where the workspace stands, from git and (when configured) the loop boards, test runs, handoff and live state.

    python -I _tools/status.py              # the plain summary for the terminal
    python -I _tools/status.py --markdown   # the same facts as a block to paste into the session handoff

It prints facts only: branch and sync with origin, uncommitted work by folder, the last commits, and then each
section whose source is configured and present; a section whose path is not configured is skipped:
  - goal runs     `status.goal_boards_glob` (e.g. "reports/goal/*/blackboard.md"): each board's front-matter
                  `result:`; a board waiting for the owner shows its newest `status.waiting_heading` section
  - test runs     `status.test_runs_glob` (folders, newest by name) + `status.test_total_regex` (two groups:
                  count, failed; default "(\\d+) passed, (\\d+) failed") over each folder's *.log
  - STOP lines    lines of the handoff (`paths.handoff`) matching `status.stop_pattern` (default "^\\*\\*STOP")
  - next decision `status.decision_glob` (default "<paths.sessions>/*/decisions.md") headings
                  "### <status.decision_prefix><n>" (default D)
  - usage         last JSON line of `status.usage_file` (e.g. "_meta/usage/readings.jsonl"): its numeric fields
  - running now   live.py's live.json
The judgement in the handoff (what to do next, what the owner said) stays hand-written. Read-only; standard
library only.
"""
import argparse
import collections
import datetime
import json
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import live  # noqa: E402
import project  # noqa: E402


def git(*args, root=None):
    try:
        p = subprocess.run(["git", *args], cwd=root or project.root(), capture_output=True, text=True,
                           encoding="utf-8", errors="replace", timeout=30)
        return p.stdout.strip() if p.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired):
        return ""


def front(path):
    """A board's front matter as a dict."""
    try:
        text = path.read_text(encoding="utf-8")
    except OSError:
        return {}
    m = re.match(r"---\n(.*?)\n---", text, re.S)
    return dict(l.split(":", 1) for l in m.group(1).splitlines() if ":" in l) if m else {}


def uncommitted(root=None):
    """{top folder: count} of changed and untracked paths; folders in `status.deep_folders` split one level more."""
    deep = set(project.get("status.deep_folders", ["_meta"]) or [])
    counts = collections.Counter()
    for line in git("status", "--porcelain", "-uall", root=root).splitlines():
        path = line[3:].strip().strip('"').split(" -> ")[-1]
        top = path.split("/")[0] if "/" in path else "(root)"
        if top in deep and path.count("/") >= 2:
            top = "/".join(path.split("/")[:2])
        counts[top] += 1
    return counts


def goal_runs(root=None):
    root = root or project.root()
    glob = project.get("status.goal_boards_glob", "")
    if not glob:
        return None
    heading = re.escape(project.get("status.waiting_heading", "Waiting for the owner"))
    out = []
    for board in sorted(root.glob(glob)):
        f = front(board)
        waiting = ""
        text = board.read_text(encoding="utf-8")
        # the board appends a section per stop: the newest (last) one is the open question
        found = re.findall(rf"^## {heading}\n\n(.+)", text, re.M)
        if found and f.get("result", "").strip().startswith("waiting"):
            waiting = found[-1].strip()[:120]
        out.append((board.parent.name, f.get("result", "?").strip(), waiting))
    return out


def newest_tests(root=None):
    """(folder, {suite: 'PASS 195' ...}) of the newest test-run folder, or None when not configured."""
    root = root or project.root()
    glob = project.get("status.test_runs_glob", "")
    if not glob:
        return None
    runs = sorted(p for p in root.glob(glob) if p.is_dir())
    if not runs:
        return ("none", {})
    d, res = runs[-1], {}
    rx = re.compile(project.get("status.test_total_regex", r"(\d+) passed, (\d+) failed"))
    for log in sorted(d.glob("*.log")):
        m = rx.findall(log.read_text(encoding="utf-8", errors="replace"))
        if m:
            n, failed = m[-1][:2]
            res[log.stem] = f"{'PASS' if failed == '0' else 'FAIL'} {n}" + (f", {failed} failed" if failed != "0" else "")
        else:
            res[log.stem] = "no total"
    return d.relative_to(root).as_posix(), res


def stops(root=None):
    """The handoff's STOP lines, shortened; None when there is no handoff file."""
    f = (root or project.root()) / project.get("paths.handoff", "_meta/memory/session-handoff.md")
    try:
        text = f.read_text(encoding="utf-8")
    except OSError:
        return None
    pat = re.compile(project.get("status.stop_pattern", r"^\*\*STOP"))
    return [re.sub(r"\*\*", "", l).strip()[:140] for l in text.splitlines() if pat.search(l)]


def next_decision(root=None):
    """The next decision ID: the highest '### D<n>' heading in any session's decisions.md, plus one."""
    root = root or project.root()
    prefix = project.get("status.decision_prefix", project.get("decision_page.id_prefix", "D"))
    glob = project.get("status.decision_glob", project.get("paths.sessions", "_meta/sessions") + "/*/decisions.md")
    ids = [int(n) for p in root.glob(glob)
           for n in re.findall(rf"^### {re.escape(prefix)}(\d+)", p.read_text(encoding="utf-8"), re.M)]
    return f"{prefix}{max(ids) + 1}" if ids else f"{prefix}1"


def usage(root=None):
    rel = project.get("status.usage_file", "")
    if not rel:
        return None
    try:
        lines = ((root or project.root()) / rel).read_text(encoding="utf-8").splitlines()
        r = json.loads(lines[-1])
    except (OSError, ValueError, IndexError):
        return "no reading"
    nums = ", ".join(f"{k} {v}" for k, v in r.items() if isinstance(v, (int, float)) and not isinstance(v, bool))
    return f"{nums or 'reading'} (at {str(r.get('ts', '?'))[11:16]}Z)"


def facts(root=None):
    root = root or project.root()
    branch = git("rev-parse", "--abbrev-ref", "HEAD", root=root)
    ab = git("rev-list", "--left-right", "--count", f"origin/{branch}...HEAD", root=root).split()
    sync = f"{ab[1]} ahead, {ab[0]} behind origin/{branch}" if len(ab) == 2 else "no origin branch"
    return {
        "branch": f"{branch or 'no commits yet'} ({sync})",
        "uncommitted": uncommitted(root),
        "commits": git("log", "--oneline", "-5", root=root).splitlines(),
        "goal runs": goal_runs(root),
        "tests": newest_tests(root),
        "stops": stops(root),
        "next decision": next_decision(root),
        "usage": usage(root),
        "running": [f"{r['agent']} {r['mins']}m" + (f" [{r['tag']}]" if r.get("tag") else "")
                    for r in live.running(root)],
    }


def render(f, markdown=False):
    b = "- " if markdown else "  "
    unc = f["uncommitted"]
    lines = [f"{'**Branch:**' if markdown else 'Branch:'} {f['branch']}",
             f"{'**Uncommitted:**' if markdown else 'Uncommitted:'} {sum(unc.values())} path(s)"
             + (": " + ", ".join(f"{k} {v}" for k, v in unc.most_common(8)) if unc else "")]
    lines.append("Last commits:")
    lines += [b + c for c in f["commits"]] or [b + "none"]
    if f["goal runs"] is not None:
        lines.append("Goal runs:")
        lines += [b + f"{run}: {res}" + (f" ({w})" if w else "") for run, res, w in f["goal runs"]] or [b + "none"]
    if f["tests"] is not None:
        folder, tests = f["tests"]
        lines.append(f"Newest test run: {folder}" + (" · " + ", ".join(f"{k} {v}" for k, v in tests.items())
                                                     if tests else ""))
    if f["stops"] is not None:
        lines.append("Open STOPs in the handoff:")
        lines += [b + s for s in f["stops"]] or [b + "none"]
    lines.append(f"Next decision ID: {f['next decision']}" + (f" · Usage: {f['usage']}" if f["usage"] else ""))
    lines.append("Running now: " + (" · ".join(f["running"]) or "nothing"))
    return "\n".join(lines)


def main(argv=None):
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--markdown", action="store_true", help="a block to paste into the session handoff")
    a = ap.parse_args(argv)
    stamp = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
    print((f"**Facts ({stamp}, `_tools/status.py`):**\n\n" if a.markdown else f"Status {stamp}\n")
          + render(facts(), a.markdown))
    return 0


if __name__ == "__main__":
    sys.exit(main())
