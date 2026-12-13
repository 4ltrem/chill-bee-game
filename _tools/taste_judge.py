#!/usr/bin/env python3
"""Taste judge: ask Tess (.claude/agents/taste-judge.md) to settle small, reversible design calls per TASTE.md.

    python -I _tools/taste_judge.py judge --rows FILE --run NAME

The rows file is a JSON list of {question, options, context?, shot?}. Tess replies with one table row per
input row (`| # | DECIDE or ESCALATE | pick | rules | domain | why |`); guard() in this file, not the agent,
turns a DECIDE into ESCALATE when the call is outside level 1. Every judged row is appended to
_meta/taste-calibration.csv. Later subcommands (votes, calibrate, backtest) are reserved.
Plan: _meta/drafts/0.4/plan-taste-judge.md (AC2, AC3). Standard library only.
"""
import argparse
import csv
import datetime
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))   # -I leaves the script's folder off sys.path

AGENT = "taste-judge"
TOOLS = "Read,Grep,Glob"
TASTE = ROOT / "TASTE.md"
CALIBRATION = ROOT / "_meta" / "taste-calibration.csv"
COLUMNS = ["id", "date", "run", "domain", "question", "options", "taste_pick", "rules",
           "designer_pick", "match", "verdict", "voted"]
DOMAINS = ("visual", "ui", "feel", "text")

RULE_ID = re.compile(r"\*\*([A-Z]{1,2}\d+)\b")      # `- **P1 Never ...`, `**TB2 ...`
CITED_ID = re.compile(r"\b([A-Z]{1,2}\d+)\b")

# The never and level-1-blocked list of TASTE.md § Trust levels, matched on the row's question, options and pick.
NEVER_PATTERNS = [
    ("palette token", re.compile(r"\bpalette\b|\btokens?\b", re.I)),
    ("rule change", re.compile(r"\b(change|edit|amend|add|new|drop|remove|rewrite)\b[^.\n]{0,25}\brules?\b"
                               r"|\brules?\s+(change|edit)", re.I)),
    ("spec approval", re.compile(r"\bapprov\w*\b[^.\n]{0,30}\bspecs?\b|\bspecs?\b[^.\n]{0,30}\bapprov", re.I)),
    ("GDD", re.compile(r"\bGDD\b", re.I)),
    ("itch", re.compile(r"\bitch(\.io)?\b", re.I)),
    ("name", re.compile(r"\bnames?\b|\bnaming\b|\brenam\w*", re.I)),
    ("audio pick", re.compile(r"\b(audio|sfx\w*|sounds?|music|song|soundtrack|jingle)\b|\.(ogg|wav|mp3|flac)\b",
                              re.I)),
    ("economy number", re.compile(r"\b(price[sd]?|pricing|costs?|income|earn\w*|payout|rewards?|economy|"
                                  r"currency|coins?|yield|profit|sell(s|ing)? (for|at)|per (second|minute|hour))\b"
                                  r"|\$\s*\d|\d\s*\$", re.I)),
    ("spec Stop", re.compile(r"\*\*Stop:\*\*|\bStop:")),
    ("new feature", re.compile(r"\bnew (feature|mechanic|system)s?\b", re.I)),
]


def rule_ids(text=None):
    """Rule ids defined in TASTE.md headings and bullets (`**P1`, `**TB2`, `**U3`, `**A1`)."""
    text = TASTE.read_text(encoding="utf-8") if text is None else text
    return set(RULE_ID.findall(text))


def domain_levels(text=None):
    """{domain: level} from TASTE.md's `## Domain levels` table."""
    text = TASTE.read_text(encoding="utf-8") if text is None else text
    m = re.search(r"^## Domain levels\s*$(.*?)(?=^## |\Z)", text, re.M | re.S)
    levels = {}
    for line in (m.group(1) if m else "").splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) >= 2 and re.fullmatch(r"\d+", cells[1]):
            levels[cells[0].lower()] = int(cells[1])
    return levels


def options_of(row):
    opts = row.get("options") or []
    if isinstance(opts, str):
        opts = [o for o in re.split(r"\s*(?:\||;|\n| / )\s*", opts) if o]
    return [str(o).strip() for o in opts if str(o).strip()]


def prompt_for(rows, context):
    lines = ["Read TASTE.md first. GDD.md, STYLE_GUIDE.md and UI_DESIGN.md win over it.",
             "Judge each call below. Reply with ONLY a markdown table, one row per call, in this form:",
             "| # | DECIDE or ESCALATE | pick | rules | domain | why |",
             "pick quotes one listed option (or its letter) or a concrete value; rules are TASTE.md ids "
             "(e.g. P1, TB2); domain is one of " + ", ".join(DOMAINS) + ". ESCALATE when unsure; never invent "
             "a rule id.", ""]
    if context:
        lines += ["Context:", str(context), ""]
    for i, row in enumerate(rows, 1):
        lines.append(f"{i}. {row.get('question', '')}")
        for j, o in enumerate(options_of(row)):
            lines.append(f"   {chr(65 + j)}. {o}")
        if row.get("context"):
            lines.append(f"   context: {row['context']}")
        if row.get("shot"):
            lines.append(f"   shot: {row['shot']}")
    return "\n".join(lines) + "\n"


def _escalate(n, why):
    return {"n": n, "verdict": "ESCALATE", "pick": "", "rules": [], "domain": "", "why": why}


def parse_verdict(reply, count):
    """Parse Tess's table into `count` dicts (n, verdict, pick, rules, domain, why).
    A missing or malformed row is ESCALATE; a reply with no table rows at all is all ESCALATE."""
    found = {}
    for line in (reply or "").splitlines():
        line = line.strip()
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip("|").split("|")]
        if not cells or not re.fullmatch(r"\d+", cells[0]):
            continue   # header or separator
        n = int(cells[0])
        if not 1 <= n <= count or n in found:
            continue
        if len(cells) != 6:
            found[n] = _escalate(n, "malformed row")
            continue
        verdict = cells[1].upper()
        if verdict not in ("DECIDE", "ESCALATE"):
            found[n] = _escalate(n, f"unknown verdict {cells[1]!r}")
            continue
        found[n] = {"n": n, "verdict": verdict, "pick": cells[2], "rules": CITED_ID.findall(cells[3]),
                    "domain": cells[4].lower(), "why": cells[5]}
    return [found.get(n) or _escalate(n, "no row in the reply") for n in range(1, count + 1)]


def quotes_option(pick, options):
    """True when the pick names a listed option (its text or letter) or a concrete value (a number)."""
    p = pick.strip().strip("`\"'").strip()
    if not p:
        return False
    low = p.lower()
    for j, o in enumerate(options):
        letter = chr(65 + j)
        ol = o.lower()
        if low == ol or ol in low or (len(low) >= 3 and low in ol):
            return True
        if re.match(rf"(?:[Oo]ption\s+)?{letter}(?:$|[\s.:)\-])", p):   # "B", "B: bigger", "option B"
            return True
    return bool(re.search(r"\d", p))


def guard(verdict, row, ids=None, levels=None):
    """Code, not the agent, decides what may stay DECIDE. Returns a copy; a forced ESCALATE gets a `guard` reason.

    ESCALATE when: no rule id is cited; a cited id is not in TASTE.md; the domain is unknown or its level in
    `## Domain levels` is below 1 (0 = blocked); the row's question, options or pick match NEVER_PATTERNS;
    or the pick quotes neither a listed option nor a concrete value.
    Economy numbers and spec `**Stop:**` sentences cannot be fully detected by text: the patterns catch the
    common wordings only. A false ESCALATE is the safe failure (the run stops and the designer answers)."""
    v = dict(verdict)
    v["guard"] = ""
    if v.get("verdict") != "DECIDE":
        v["verdict"] = "ESCALATE"
        return v
    ids = rule_ids() if ids is None else ids
    levels = domain_levels() if levels is None else levels
    options = options_of(row)
    text = "\n".join([str(row.get("question", ""))] + options + [v.get("pick", "")])
    reason = ""
    if not v.get("rules"):
        reason = "no rule id cited"
    elif any(r not in ids for r in v["rules"]):
        reason = "rule id not in TASTE.md: " + ", ".join(r for r in v["rules"] if r not in ids)
    elif v.get("domain") not in levels:
        reason = f"unknown domain {v.get('domain')!r}"
    elif levels[v["domain"]] < 1:
        reason = f"domain {v['domain']} is at level {levels[v['domain']]}"
    else:
        hits = [name for name, pat in NEVER_PATTERNS if pat.search(text)]
        if hits:
            reason = "never/level-1-blocked: " + ", ".join(hits)
        elif not quotes_option(v.get("pick", ""), options):
            reason = "pick quotes no listed option or concrete value"
    if reason:
        v["verdict"], v["guard"] = "ESCALATE", reason
    return v


def default_call(prompt):
    import generate   # lazy: tests never load the CLI runner
    out = generate.run_agent(AGENT, prompt, tools=TOOLS)
    return out[0] if isinstance(out, tuple) else out


def _next_n(path):
    n = 0
    if path.exists():
        with path.open(encoding="utf-8", newline="") as fh:
            for r in csv.DictReader(fh):
                m = re.fullmatch(r"taste-(\d+)", (r.get("id") or "").strip())
                if m:
                    n = max(n, int(m.group(1)))
    return n + 1


def log(rows, run, path=None, today=None):
    """Append each judged row (DECIDE and ESCALATE) to the calibration CSV; return the ids assigned."""
    path = Path(path or CALIBRATION)
    path.parent.mkdir(parents=True, exist_ok=True)
    n = _next_n(path)
    new = not path.exists() or path.stat().st_size == 0
    today = today or datetime.date.today().isoformat()
    ids = []
    with path.open("a", encoding="utf-8", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=COLUMNS)
        if new:
            w.writeheader()
        for r in rows:
            rid = f"taste-{n}"
            n += 1
            ids.append(rid)
            w.writerow({"id": rid, "date": today, "run": run, "domain": r.get("domain", ""),
                        "question": r.get("question", ""),
                        "options": json.dumps(options_of(r), ensure_ascii=False),
                        "taste_pick": r.get("pick", ""), "rules": " ".join(r.get("rules", [])),
                        "designer_pick": "", "match": "", "verdict": r.get("verdict", "ESCALATE"), "voted": ""})
    return ids


def judge(rows, context, run, call=None, path=None):
    """Ask Tess about `rows`, guard each verdict, log them all; return one dict per row
    (question, options, shot, n, verdict, pick, rules, domain, why, guard, id)."""
    call = call or default_call
    reply = call(prompt_for(rows, context))
    if isinstance(reply, tuple):
        reply = reply[0]
    ids, levels = rule_ids(), domain_levels()
    out = []
    for row, v in zip(rows, parse_verdict(reply, len(rows))):
        g = guard(v, row, ids, levels)
        out.append({"question": row.get("question", ""), "options": options_of(row),
                    "context": row.get("context", ""), "shot": row.get("shot", ""), **g})
    for r, rid in zip(out, log(out, run, path)):
        r["id"] = rid
    return out


def cmd_judge(a):
    rows = json.loads(Path(a.rows).read_text(encoding="utf-8"))
    if not isinstance(rows, list):
        raise SystemExit("taste_judge: the rows file must hold a JSON list")
    for r in judge(rows, a.context or "", a.run):
        print(f"{r['id']}  {r['verdict']:8}  {r['domain'] or '-':6}  {r['pick'] or '-'}  "
              f"[{' '.join(r['rules']) or '-'}]  {r['guard'] or r['why']}")
    return 0


def main(argv=None):
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    j = sub.add_parser("judge", help="judge a JSON list of rows and log them")
    j.add_argument("--rows", required=True, help="JSON list of {question, options, context?, shot?}")
    j.add_argument("--run", required=True, help="the run name logged in the calibration CSV")
    j.add_argument("--context", help="shared context for every row")
    j.set_defaults(func=cmd_judge)
    # reserved for CP2 task 2c: votes, calibrate, backtest
    a = ap.parse_args(argv)
    return a.func(a)


if __name__ == "__main__":
    sys.exit(main())
