#!/usr/bin/env python3
"""Build the decision timeline page from every session's decision log.

    python -I _tools/decision_page.py

Reads each <paths.sessions>/<date>-<id>/decisions.md (format: one `### D<n> · <YYYY-MM-DD> · <Topic> ·
<Title>` heading per decision, then `- Label: text` bullets, and a `## Still open` list) and writes
<paths.sessions>/decision-comb.html from the template `decision_page.template` (default
<paths.templates>/decision-page.html; a plain built-in page is used when that file is absent). The template
holds the marker `/*__DATA__*/null`, replaced by the data as JSON. The page is one cumulative timeline across
sessions and machines, newest day first; "Still open" comes from the newest session's log. The ID prefix
(default D) is `decision_page.id_prefix`; the output path is `decision_page.out`. Publishing the page, if the
project does that, is a step of the end-of-day skill, not of this script. Standard library only.
"""
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

FIELD = re.compile(r"^- ([A-Z][\w' -]{0,30}): (.*)$")
FALLBACK = """<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Decisions</title><style>
:root{--bg:#fff;--fg:#1a1a1a;--mute:#666;--line:#ddd}
@media (prefers-color-scheme:dark){:root{--bg:#161616;--fg:#eee;--mute:#999;--line:#333}}
body{background:var(--bg);color:var(--fg);font:16px/1.5 system-ui,sans-serif;max-width:46rem;margin:0 auto;padding:1rem}
h2{margin:1.5rem 0 .5rem;font-size:1rem;color:var(--mute)}article{border-top:1px solid var(--line);padding:.5rem 0}
b{font-weight:600}li{margin:.1rem 0}
</style></head><body><h1>Decisions</h1><main id="m"></main><script>
const D=/*__DATA__*/null;const m=document.getElementById("m");const e=s=>{const d=document.createElement("div");d.textContent=s;return d.innerHTML};
let day="",h="";for(const d of [...D.decisions].reverse()){if(d.date!==day){day=d.date;h+="<h2>"+e(day)+"</h2>"}
h+="<article><b>"+e(d.id)+"</b> ["+e(d.topic)+"] "+e(d.title)+"<ul>"+d.fields.map(f=>"<li><b>"+e(f[0])+":</b> "+e(f[1])+"</li>").join("")+"</ul></article>"}
if(D.open.length)h+="<h2>Still open</h2><ul>"+D.open.map(o=>"<li>"+e(o)+"</li>").join("")+"</ul>";m.innerHTML=h;
</script></body></html>
"""


def prefix():
    return project.get("decision_page.id_prefix", "D")


def heading():
    return re.compile(rf"^### ({re.escape(prefix())}\d+) · (\d{{4}}-\d\d-\d\d) · ([^·]+?) · (.+)$")


def num(did):
    return int(did[len(prefix()):])


def parse(path):
    """(decisions, still-open items) from one decisions.md."""
    decisions, still_open, section, current = [], [], "", None
    head = heading()
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("## "):
            section, current = line[3:].strip().lower(), None
            continue
        m = head.match(line)
        if m:
            did, date, topic, title = (s.strip() for s in m.groups())
            current = {"id": did, "date": date, "topic": topic, "title": title, "fields": [],
                       "session": path.parent.name}
            decisions.append(current)
            continue
        if section.startswith("still open") and line.startswith("- "):
            still_open.append(line[2:].strip())
            continue
        f = FIELD.match(line)
        if f and current:
            current["fields"].append([f.group(1), f.group(2).strip()])
        elif line.startswith("  ") and current and current["fields"]:  # wrapped bullet
            current["fields"][-1][1] += " " + line.strip()
    return decisions, still_open


def letters(topics):
    """One distinct capital letter per topic, from its own name where possible."""
    out, used = {}, set()
    for t in topics:
        pick = next((c.upper() for c in t if c.isalpha() and c.upper() not in used), None)
        pick = pick or next(chr(c) for c in range(65, 91) if chr(c) not in used)
        out[t], _ = pick, used.add(pick)
    return out


def page_path(root):
    return root / project.get("decision_page.out", project.get("paths.sessions", "_meta/sessions") + "/decision-comb.html")


def build(root=None):
    root = root or project.root()
    sessions = root / project.get("paths.sessions", "_meta/sessions")
    logs = sorted(sessions.glob("*/decisions.md"))
    decisions, still_open, newest = [], [], (-1, "")
    for log in logs:
        d, o = parse(log)
        decisions += d
        # the newest session's list wins: newest = highest decision ID (IDs are global and in order;
        # folder names sort by date and then a random session id, so same-day sessions sort wrongly)
        key = (max((num(x["id"]) for x in d), default=-1), log.parent.name)
        if o and key > newest:
            still_open, newest = o, key
    decisions.sort(key=lambda d: (d["date"], num(d["id"])))
    for a, b in zip(decisions, decisions[1:]):
        if num(b["id"]) < num(a["id"]):
            print(f"warning: {b['id']} ({b['date']}) is numbered below {a['id']} ({a['date']}); "
                  "number decisions in date order", file=sys.stderr)
    topics = list(dict.fromkeys(d["topic"] for d in decisions))
    data = {"decisions": decisions, "open": still_open, "sessions": len(logs), "letters": letters(topics)}
    payload = json.dumps(data, ensure_ascii=False).replace("</", "<\\/")
    tpl = root / project.get("decision_page.template", project.get("paths.templates", "_templates") + "/decision-page.html")
    html = (tpl.read_text(encoding="utf-8") if tpl.is_file() else FALLBACK).replace("/*__DATA__*/null", payload)
    out = page_path(root)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(html, encoding="utf-8", newline="\n")
    return data


def main(argv=None):
    data = build()
    days = len({d["date"] for d in data["decisions"]})
    print(f"wrote {page_path(project.root()).relative_to(project.root()).as_posix()}: {len(data['decisions'])} "
          f"decisions over {days} day(s) from {data['sessions']} session(s), {len(data['open'])} still open")
    return 0


if __name__ == "__main__":
    sys.exit(main())
