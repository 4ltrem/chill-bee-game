"""One-off: split _meta/learnings.md into one record per learning in _meta/learnings/.

    python -I _meta/drafts/learnings-split/split_learnings.py

Frontmatter comes from the A7 audit: Appendix A (date, what broke, noticed, prevention) and the
section 6.1 cause table. Relative links are re-rooted one folder down. Writes nothing outside
_meta/learnings/. Standard library only.
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SRC = ROOT / "_meta" / "learnings.md"
AUDIT = ROOT / "_meta" / "drafts" / "a7" / "audit.md"
OUT = ROOT / "_meta" / "learnings"
NOTICED = {"D": "designer", "C": "check", "O": "orchestrator"}


def q(s):
    return json.dumps(s, ensure_ascii=False)


def slug(title):
    title = re.sub(r"\s*\(D\d+[^)]*\)", "", title)
    words = re.findall(r"[a-z0-9]+", title.lower().replace("'", ""))
    return "-".join(words[:7])


audit = AUDIT.read_text(encoding="utf-8")
rows = {}
for m in re.finditer(r"^\| (L\d+) \| [\d-]+ \| (.+?) \| (\S+) \| (.+?) \|$", audit, re.M):
    rows[m.group(1)] = (m.group(2).replace("**", ""), NOTICED.get(m.group(3), "unknown"), m.group(4))
causes = {}
sec = audit[audit.index("### 6.1"):audit.index("### 6.2")]
for m in re.finditer(r"^\| ([^|]+?) \| ((?:L\d+,? ?)+) \| \d+ \|$", sec, re.M):
    for lid in re.findall(r"L\d+", m.group(2)):
        causes[lid] = m.group(1)

text = SRC.read_text(encoding="utf-8")
parts = re.split(r"^(?=## L\d+ · )", text, flags=re.M)[1:]
OUT.mkdir(exist_ok=True)
for part in parts:
    head, body = part.split("\n", 1)
    m = re.match(r"## (L(\d+)) · (\d{4}-\d\d-\d\d) · (.+)$", head)
    lid, num, day, title = m.group(1), int(m.group(2)), m.group(3), m.group(4).strip()
    short, noticed, prev = rows[lid]
    kind = prev.split()[0].strip("(:").lower()
    body = re.sub(r"\]\((?!https?:|#|\.\./|/)([^)]+)\)", r"](../\1)", body).rstrip() + "\n"
    front = "\n".join([
        "---",
        f"id: {lid}",
        f"title: {q(f'{lid} · {title}')}",
        f"description: {q(short)}",
        f"date: {day}",
        f"cause: {q(causes[lid])}",
        f"noticed: {noticed}",
        f"prevention: {kind}",
        f"status: {q(prev.replace('**', ''))}",
        "---",
    ])
    name = f"L{num:02d}-{slug(title)}.md"
    (OUT / name).write_text(f"{front}\n\n# {lid} · {day} · {title}\n\n{body}", encoding="utf-8", newline="\n")
print(f"wrote {len(parts)} records to {OUT.relative_to(ROOT).as_posix()}/")
