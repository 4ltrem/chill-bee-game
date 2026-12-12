"""Approve a spec as the designer (plan-workflow-fixes criterion 7).

python -I _tools/approve_spec.py <spec.md> --designer-said "<quote>"

Sets `status: approved` and adds `approved: <date>` and `designer: "<quote>"` to the
spec's frontmatter. The quote must be the designer's own AskUserQuestion answer,
never a /goal line. Exit 0 on success, 1 on a refusal.
"""
import argparse
import datetime
import re
import sys
from pathlib import Path


def approve(path: Path, quote: str, today: str | None = None) -> str:
    quote = quote.strip()
    if not quote:
        raise ValueError("--designer-said needs the designer's own words")
    if '"' in quote or "\n" in quote:
        raise ValueError("the quote must be one line without double quotes")
    text = path.read_text(encoding="utf-8")
    m = re.match(r"---\r?\n(.*?)\r?\n---\r?\n", text, re.S)
    if not m:
        raise ValueError(f"{path}: no frontmatter")
    nl = "\r\n" if "\r\n" in text[:m.end()] else "\n"
    lines = [ln for ln in m.group(1).splitlines() if not re.match(r"(approved|designer):", ln)]
    date = today or datetime.date.today().isoformat()
    for i, ln in enumerate(lines):
        if re.match(r"status:", ln):
            lines[i] = "status: approved"
            lines[i + 1:i + 1] = [f"approved: {date}", f'designer: "{quote}"']
            break
    else:
        raise ValueError(f"{path}: frontmatter has no status line")
    new = "---" + nl + nl.join(lines) + nl + "---" + nl + text[m.end():]
    path.write_text(new, encoding="utf-8", newline="")
    return date


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("spec")
    ap.add_argument("--designer-said", required=True)
    a = ap.parse_args(argv[1:])
    path = Path(a.spec)
    if not path.is_file():
        print(f"approve_spec: {path} not found")
        return 1
    try:
        date = approve(path, a.designer_said)
    except ValueError as e:
        print(f"approve_spec: {e}")
        return 1
    print(f"approved {path} on {date}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
