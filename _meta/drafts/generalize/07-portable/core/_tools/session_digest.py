#!/usr/bin/env python3
"""Print an exported session's decision material: the owner's own messages and question answers, timestamped.

    python -I _tools/session_digest.py <paths.sessions>/<folder> [<folder> ...] [--out]

For logging a session's decisions after the fact (the end-of-day routine) without reading its whole transcript:
decisions happen in the owner's messages and in answers to structured questions. Each user message is preceded
by the end of the assistant text it answers, since a reply like "1 yes, b" means nothing alone. Timestamps are
UTC as in the transcript. --out writes `digest.txt` beside each transcript instead (gitignored like the
transcript: it holds what the session read).

The transcript format is the source's business (see export_session.py): this reads `messages(path)` and
`answers(path)` from the configured source module. With no source it prints a message and exits 0.
Standard library only.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import export_session  # noqa: E402


def lines(src, transcript):
    """[(utc minute, kind, text)]: user messages (USER, each after the assistant text it answers, ASKED) and
    question answers (ANSWER), in time order."""
    events = [(m.get("ts") or "", i, "msg", m) for i, m in enumerate(src.messages(transcript))]
    answers = getattr(src, "answers", None)
    if answers:
        events += [(a.get("ts") or "", len(events) + i, "ans", a) for i, a in enumerate(answers(transcript))]
    out, said = [], ""
    for ts, _, kind, m in sorted(events, key=lambda e: (e[0], e[1])):
        ts = ts[:16]
        text = (m.get("text") or "").strip()
        if not text:
            continue
        if kind == "ans":
            out.append((ts, "ANSWER", text[:900]))
        elif m.get("role") == "assistant":
            said = text
        elif m.get("role") == "user":
            if said:
                out.append((ts, "ASKED", "..." + said[-900:].replace("\n", " ")))
                said = ""
            out.append((ts, "USER", text[:700]))
    return out


def main(argv=None):
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    args = list(sys.argv[1:] if argv is None else argv)
    src = export_session.load_source()
    if src is None:
        print(export_session.no_source_message("session_digest"))
        return 0
    write = "--out" in args
    for folder in [Path(a) for a in args if a != "--out"]:
        text = "".join(f"[{ts}] {kind}: {t}\n" for ts, kind, t in lines(src, folder / "session.jsonl"))
        if write:
            (folder / "digest.txt").write_text(text, encoding="utf-8")
            print(f"{folder.as_posix()}/digest.txt: {len(text):,} chars")
        else:
            print(f"######## {folder.as_posix()}\n{text}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
