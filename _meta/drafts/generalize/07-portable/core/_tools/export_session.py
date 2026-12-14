#!/usr/bin/env python3
"""Copy an AI-tool session transcript into the workspace, for analysis and episodic memory.

    python -I _tools/export_session.py [SESSION_ID | --all]

The core knows no tool's transcript format. It reads sessions through a small "transcript source" module
(`import claude_transcripts` by default; project.json `sessions.transcript_source` names another module, or
"none"). The source offers:

    sessions(root) -> list of {id, path, start, end}      (start/end: ISO timestamps or None)
    messages(path) -> iterable of {role, text, ts}
    calls(path)    -> list of (ts, usage dict)
    answers(path)  -> list of {ts, text}                   (structured question answers)
    extras(root, session) -> list of (relative name, Path) (optional: files that belong with a session,
                                                            e.g. subagent transcripts)

When no source is installed or configured this prints one line and exits 0 (an optional step must not fail
the end-of-day routine). SESSION_ID defaults to the most recently ended session; --all exports every session
not yet exported or changed since its export (a fresh session in a second terminal or after a restart is a
new session, so this catches them all). Each is copied unchanged to <paths.sessions>/<date>-<first 8 of id>/
session.jsonl, with a manifest.json summarising it. Transcripts hold everything the session read: the
sessions folder is gitignored and end_of_day.py's never-staged guard keeps it out of commits.
Standard library only.
"""
import datetime
import importlib
import json
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass


def load_source():
    """The transcript source module, or None when none is configured or installed."""
    name = project.get("sessions.transcript_source", "claude_transcripts")
    if not name or name == "none":
        return None
    try:
        return importlib.import_module(name)
    except ImportError:
        return None


def no_source_message(tool):
    return (f"{tool}: no transcript source (the adapter module `claude_transcripts` is not installed, or "
            "project.json sessions.transcript_source is none); skipping")


def sessions_dir():
    return project.path("paths.sessions", "_meta/sessions")


def summarise(path, info=None):
    info = info or {}
    n = 0
    with open(path, encoding="utf-8", errors="replace") as f:
        for n, _ in enumerate(f, 1):
            pass
    return {"file": Path(path).name, "bytes": Path(path).stat().st_size, "lines": n,
            "first_timestamp": info.get("start"), "last_timestamp": info.get("end")}


def stale(session):
    """True when the session has no export yet, or its transcript changed after the last export."""
    for copy in sessions_dir().glob(f"*-{session['id'][:8]}/session.jsonl"):
        return Path(session["path"]).stat().st_mtime > copy.stat().st_mtime
    return True


def export(src, session):
    root = project.root()
    sid = session["id"]
    started = session.get("start") or datetime.date.today().isoformat()
    dest = sessions_dir() / f"{started[:10]}-{sid[:8]}"
    dest.mkdir(parents=True, exist_ok=True)
    shutil.copy2(session["path"], dest / "session.jsonl")
    manifest = {"session_id": sid, "exported": datetime.datetime.now().isoformat(timespec="seconds"),
                "source": str(session["path"]), "session": summarise(dest / "session.jsonl", session),
                "extras": []}
    extras = getattr(src, "extras", None)
    for name, path in (extras(root, session) if extras else []):
        target = dest / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(path, target)
        manifest["extras"].append(name)
    (dest / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8", newline="\n")
    s = manifest["session"]
    print(f"exported {sid} -> {dest.relative_to(root).as_posix()}/: {s['lines']:,} entries, "
          f"{s['bytes'] / 1e6:.1f} MB, {len(manifest['extras'])} extra file(s)")


def main(argv=None):
    args = list(sys.argv[1:] if argv is None else argv)
    src = load_source()
    if src is None:
        print(no_source_message("export_session"))
        return 0
    found = list(src.sessions(project.root()))
    if not found:
        print("export_session: the transcript source lists no sessions for this workspace; nothing to export")
        return 0
    found.sort(key=lambda s: s.get("end") or s.get("start") or "")
    if args == ["--all"]:
        todo = [s for s in found if stale(s)]
        for s in todo:
            export(src, s)
        print(f"{len(todo)} session(s) exported; every other session's export is current")
        return 0
    if args:
        match = [s for s in found if s["id"] == args[0]]
        if not match:
            print(f"export_session: no session {args[0]} in the transcript source")
            return 1
        export(src, match[0])
    else:
        export(src, found[-1])
    return 0


if __name__ == "__main__":
    sys.exit(main())
