#!/usr/bin/env python3
"""Run the doc-auditor role on the staged changes and print its audit.

    git add -A
    python -I _tools/doc_audit.py [--since REF]

Builds the change set (`git diff --cached`, against REF if given, otherwise against HEAD), leaves out history
that records what was true at the time (`doc_audit.history_excludes`: pathspecs such as run folders, session
logs, dated notes, fixtures, the run log), writes it to <doc_audit.run_dir>/<date>-doc-audit/ (default
<paths.sessions>/runs/) and runs the auditor role headless through `agent_runner.run("doc-auditor", ...)`
(`doc_audit.auditor` names another role id), so it works the same in any session and any tool. The call's usage
is kept beside the diff as usage.json and, when runlog.py is present, logged to the run log under
`doc_audit.log_table` ("Doc audits"). Prints the `DOC AUDIT:` block; exit 0 if CLEAN, 1 if there are findings
or the audit could not finish. Costly and networked: for end-of-day or CI, not for pre-commit.
Standard library only.
"""
import argparse
import datetime
import json
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402


def git(*args):
    out = subprocess.run(["git", *args], cwd=project.root(), capture_output=True, text=True, encoding="utf-8")
    if out.returncode:
        sys.exit(f"git {' '.join(args)} failed: {out.stderr.strip()}")
    return out.stdout


def history():
    default = [project.get("paths.sessions", "_meta/sessions"), project.get("paths.runlog_md", "_meta/agent-runs.md")]
    return project.get("doc_audit.history_excludes", default) or []


def log_run(usage, note, root):
    """Best effort: one row in the run log when runlog.py is installed. Never fails the audit."""
    try:
        import runlog
        usage = usage or {}
        runlog.upsert({"table": project.get("doc_audit.log_table", "Doc audits"), "run": note,
                       "agent": project.get("doc_audit.auditor", "doc-auditor"), "phase": "audit",
                       "start": usage.get("start"), "end": usage.get("end"), "model": usage.get("model"),
                       "turns": usage.get("turns"), "duration_s": usage.get("seconds"),
                       "total_processed": usage.get("tokens"), "key": usage.get("session_id")}, root)
    except Exception:
        pass


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--since", default="HEAD", help="compare the staged tree with this commit (default HEAD)")
    a = ap.parse_args(argv)
    root = project.root()
    pathspec = ["--", "."] + [f":(exclude){h}" for h in history()]
    stat = git("diff", "--cached", "--stat=120", a.since, *pathspec)
    diff = git("diff", "--cached", a.since, *pathspec)
    if not diff.strip():
        print("DOC AUDIT: CLEAN\n(no staged changes outside history)")
        return 0
    base = root / project.get("doc_audit.run_dir", project.get("paths.sessions", "_meta/sessions") + "/runs")
    folder = base / f"{datetime.date.today()}-doc-audit"
    folder.mkdir(parents=True, exist_ok=True)
    (folder / "stat.txt").write_text(stat, encoding="utf-8")
    (folder / "diff.txt").write_text(diff, encoding="utf-8")
    rel = folder.relative_to(root).as_posix()
    name = project.get("project.name") or "this project"
    prompt = (f"End-of-day doc audit for {name}: the staged changes since `{a.since}`. History is "
              f"excluded on purpose; do not audit it.\n\nRead the changed-file list first: `{rel}/stat.txt`.\n"
              f"Then the diff ({len(diff.splitlines()):,} lines), in parts if long: `{rel}/diff.txt`.\n\n"
              f"Many files may be new, so their whole text is the diff. Reply with only your audit block.")
    print(f"auditing {len(stat.splitlines()) - 1} changed file(s)...", flush=True)
    import agent_runner   # lazy: the loop runner is only needed once there is something to audit
    auditor = project.get("doc_audit.auditor", "doc-auditor")
    try:
        reply, usage = agent_runner.run(auditor, prompt, cwd=str(root))
    except agent_runner.AgentError as e:
        print(f"doc audit failed: {e}")
        return 1
    (folder / "usage.json").write_text(json.dumps(usage, default=str, indent=1), encoding="utf-8")
    log_run(usage, f"doc audit since {a.since}", root)
    m = re.search(r"DOC AUDIT:.*", reply, re.S)
    block = "\n".join(l for l in (m.group(0) if m else reply).splitlines() if not l.strip().startswith("```"))
    (folder / "audit.md").write_text(block + "\n", encoding="utf-8")
    print(block)
    return 0 if block.startswith("DOC AUDIT: CLEAN") else 1


if __name__ == "__main__":
    sys.exit(main())
