#!/usr/bin/env python3
"""The end-of-day routine's mechanical steps as one script; the decision log, the doc audit's findings, any
publish step and the commit stay in the end-of-day skill, where judgement is needed.

    python -I _tools/end_of_day.py prep     # setup check, then the `prep` steps (export, doc sync), then the
                                            # next decision ID for the decision log
    python -I _tools/end_of_day.py checks   # the `checks` steps (page rebuild, consistency, index, links, ...),
                                            # then the staged-path guard

Each command stops at the first failing step and exits 1 with that step's last lines; on success it prints one
line per step. A step whose script is absent (cmd[0] is a `_tools/*.py` that does not exist) is skipped with a
line saying so, so the same routine runs in a repo with only part of the tool set.

Steps come from project.json `end_of_day.prep` and `end_of_day.checks`: a list of {"label": ..., "cmd":
[...]} (a cmd starting with a .py path runs through `python -I`). Defaults: prep = export_session --all,
sync_docs; checks = decision_page, consistency, index (with `index.folders`), links. Add a test step, e.g.
{"label": "tests", "cmd": ["_tools/py_tests.py"]}, the same way.

Setup check (reports only; the skill fixes it): `end_of_day.hooks_path` (default "" = not checked) must equal
git's core.hooksPath; `end_of_day.memory_setting` ({"file": ..., "key": ..., "suffix": ...}, optional, for a
tool that keeps its memory folder in a settings file) must end with the suffix.

Staged-path guard: `end_of_day.never_staged` (list of regexes) names paths that never get committed
(transcripts, manifests, run folders: they hold everything a session read). The defaults are session.jsonl,
manifest.json, any /subagents/ folder and <paths.sessions>/runs/. The guard prints FAIL if one is staged. Standard library only.
"""
import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402
import status  # noqa: E402

PY = [sys.executable, "-I"]


def sessions():
    return project.get("paths.sessions", "_meta/sessions").rstrip("/")


def never_patterns():
    pats = project.get("end_of_day.never_staged")
    if not pats:
        pats = [r"(^|/)(session\.jsonl|manifest\.json)$", r"/subagents/", "^" + re.escape(sessions()) + "/runs/"]
    return [re.compile(p) for p in pats]


def never_staged(paths):
    """The paths (repo-relative, forward slashes) that must never be committed."""
    pats = never_patterns()
    return [p for p in paths if any(r.search(p) for r in pats)]


def default_steps():
    folders = list(project.get("index.folders", []) or [])
    return {
        "prep": [{"label": "export", "cmd": ["_tools/export_session.py", "--all"]},
                 {"label": "sync_docs", "cmd": ["_tools/sync_docs.py"]}],
        "checks": [{"label": "decision page", "cmd": ["_tools/decision_page.py"]},
                   {"label": "consistency", "cmd": ["_tools/consistency.py"]},
                   {"label": "index", "cmd": ["_tools/index.py", *folders]},
                   {"label": "links", "cmd": ["_tools/links.py"]}],
    }


def steps(phase):
    return project.get(f"end_of_day.{phase}") or default_steps()[phase]


def run(label, cmd):
    """(ok, output) of one step, printed as one line."""
    root = project.root()
    if cmd and str(cmd[0]).endswith(".py"):
        if not (root / cmd[0]).is_file():
            print(f"skip {label}: {cmd[0]} is not installed")
            return True, ""
        cmd = PY + [str(root / cmd[0])] + list(cmd[1:])
    try:
        p = subprocess.run(cmd, cwd=root, capture_output=True, text=True, encoding="utf-8", errors="replace",
                           timeout=1800)
        out, ok = (p.stdout + p.stderr).strip(), p.returncode == 0
    except subprocess.TimeoutExpired:
        out, ok = "timed out after 30 min", False
    except OSError as e:
        out, ok = f"could not start: {e}", False
    last = out.splitlines()[-1] if out else ""
    print(f"{'ok  ' if ok else 'FAIL'} {label}: {last[:160]}", flush=True)
    if not ok:
        print("\n".join(out.splitlines()[-15:]))
    return ok, out


def setup():
    """Step 0: the doc gate and (optionally) the memory folder setting. Reports only; the skill fixes them."""
    problems = []
    hooks = project.get("end_of_day.hooks_path", "")
    if hooks and status.git("config", "--get", "core.hooksPath") != hooks:
        problems.append(f"core.hooksPath is not {hooks} (run: git config core.hooksPath {hooks})")
    mem = project.get("end_of_day.memory_setting") or {}
    if mem.get("file"):
        try:
            local = json.loads((project.root() / mem["file"]).read_text(encoding="utf-8"))
            val = str(local.get(mem.get("key", ""), "")).replace("\\", "/").rstrip("/")
            if not val.lower().endswith(str(mem.get("suffix", "")).lower()):
                problems.append(f"{mem['file']} {mem.get('key')} does not end with {mem.get('suffix')}")
        except (OSError, ValueError):
            problems.append(f"{mem['file']} missing or unreadable ({mem.get('key')})")
    print(("FAIL setup: " + "; ".join(problems)) if problems else "ok   setup: nothing to fix")
    return not problems


def run_steps(phase):
    out = ""
    for s in steps(phase):
        label = s.get("label") or " ".join(map(str, s.get("cmd", [])))[:30]
        ok, out = run(label, list(s.get("cmd", [])))
        if not ok:
            return False
        if label == "export":
            folders = sorted(set(re.findall(r"-> (" + re.escape(sessions()) + r"/[^/\s]+)/", out)))
            print("     export folders: " + (", ".join(folders) or "none new (every export current)"))
    return True


def prep():
    if not setup():
        return 1
    if not run_steps("prep"):
        return 1
    print(f"     next decision ID: {status.next_decision()} (write the decision log, then stage it and run the doc audit)")
    return 0


def staged_guard():
    bad = never_staged(status.git("diff", "--cached", "--name-only").splitlines())
    print(("FAIL staged: never-commit paths staged: " + ", ".join(bad[:5])) if bad
          else "ok   staged: no never-commit path staged")
    return not bad


def checks():
    if not run_steps("checks"):
        return 1
    if not staged_guard():
        return 1
    print("     next: publish the decision page if the project has a publish step, then commit")
    return 0


def main(argv=None):
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("phase", choices=["prep", "checks"])
    a = ap.parse_args(argv)
    return prep() if a.phase == "prep" else checks()


if __name__ == "__main__":
    sys.exit(main())
