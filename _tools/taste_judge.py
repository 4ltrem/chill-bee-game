#!/usr/bin/env python3
"""Taste judge: ask Tess (.claude/agents/taste-judge.md) to settle small, reversible design calls per TASTE.md.

    python -I _tools/taste_judge.py judge --rows FILE --run NAME

The rows file is a JSON list of {question, options, context?, shot?}. Tess replies with one table row per
input row (`| # | DECIDE or ESCALATE | pick | rules | domain | why |`); guard() in this file, not the agent,
turns a DECIDE into ESCALATE when the call is outside level 1. Every judged row is appended to
_meta/taste-calibration.csv.

    python -I _tools/taste_judge.py votes [--page PAGE]          # a Design Votes section per unvoted DECIDE row
    python -I _tools/taste_judge.py calibrate [--votes-dir DIR]  # designer_pick/match from the votes; hit rates
    python -I _tools/taste_judge.py backtest FIXTURE             # replay past stops (run=backtest); hit rate

Every subcommand takes --csv to use another calibration CSV. Backtest rows never count toward level 2.
Plan: _meta/drafts/0.4/plan-taste-judge.md (AC2-AC5, AC8). Standard library only.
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
           "designer_pick", "match", "verdict", "voted", "shot"]   # `shot` last: older files without it still read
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


# A `changed` row (goal_agent: a fix round changed a visual number) is kept only by a pick that names keep.
UNDO = re.compile(r"\bundo\b|\bold value\b|^\s*(?:option\s+)?B\b", re.I)
KEEP = re.compile(r"^\s*(?:option\s+)?A\b|\bkeep\b", re.I)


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
    or the pick quotes neither a listed option nor a concrete value; or the row has `changed: True` (a fix round
    changed a visual number) and the pick does not name keep (A / "keep"): undo is always the designer's.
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
        elif row.get("changed") and (UNDO.search(v.get("pick", "")) or not KEEP.search(v.get("pick", ""))):
            reason = "undoing a changed value is the designer's"
    if reason:
        v["verdict"], v["guard"] = "ESCALATE", reason
    return v


def default_call(prompt, run="taste judge"):
    """The CLI path: one Tess call, logged to _meta/agent-runs.csv (callers passing their own `call` log it themselves)."""
    import generate   # lazy: tests never load the CLI runner
    out = generate.run_agent(AGENT, prompt, tools=TOOLS)
    if isinstance(out, tuple):
        generate.log_runs(f"taste {run}", [(AGENT, 1, out[1])], table="Style loop")
        return out[0]
    return out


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
    fields = COLUMNS if new else read_rows(path)[0]   # an older file keeps its own header (no `shot` column)
    with path.open("a", encoding="utf-8", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=fields, extrasaction="ignore")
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
                        "designer_pick": "", "match": "", "verdict": r.get("verdict", "ESCALATE"), "voted": "",
                        "shot": r.get("shot") or ""})
    return ids


def judge(rows, context, run, call=None, path=None):
    """Ask Tess about `rows`, guard each verdict, log them all; return one dict per row
    (question, options, shot, n, verdict, pick, rules, domain, why, guard, id)."""
    call = call or (lambda p: default_call(p, run))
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
    for r in judge(rows, a.context or "", a.run, path=a.csv):
        print(f"{r['id']}  {r['verdict']:8}  {r['domain'] or '-':6}  {r['pick'] or '-'}  "
              f"[{' '.join(r['rules']) or '-'}]  {r['guard'] or r['why']}")
    return 0


# ---- CP2 task 2c: votes, calibrate, backtest (AC4, AC5, AC8) ----

PAGE = ROOT / "game" / "reports" / "votes" / "design-votes.html"          # votes_server.py PAGE
VOTES_DIR = ROOT / "game" / "reports" / "votes" / "design-votes-db" / "votes"   # votes_server.py DB_DIR
BACKTEST = "backtest"
SHOT_IN_TEXT = re.compile(r"(?:[\w.\-]+[/\\])+[\w.\-]+\.(?:png|jpe?g|webp)\b", re.I)


def read_rows(path=None):
    """(fieldnames, rows) of the calibration CSV; ([], []) when it does not exist yet."""
    path = Path(path or CALIBRATION)
    if not path.exists():
        return list(COLUMNS), []
    with path.open(encoding="utf-8", newline="") as fh:
        rd = csv.DictReader(fh)
        return list(rd.fieldnames or COLUMNS), list(rd)


def write_rows(fields, rows, path=None):
    path = Path(path or CALIBRATION)
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=fields)
        w.writeheader()
        w.writerows(rows)


def update_rows(changes, path=None):
    """changes: {id: {column: value}}; rewrites the CSV with those cells set."""
    fields, rows = read_rows(path)
    for r in rows:
        r.update(changes.get(r.get("id", ""), {}))
    write_rows(fields, rows, path)


def row_options(row):
    try:
        opts = json.loads(row.get("options") or "[]")
    except json.JSONDecodeError:
        opts = options_of({"options": row.get("options", "")})
    return [str(o) for o in opts] if isinstance(opts, list) else []


def pick_letter(pick, options):
    """The option letter a pick names (`B`, `option B`, `B: ...`, or the option's text); "" when none.
    A row with no options has one card, A, holding the pick's value."""
    p = (pick or "").strip().strip("`\"'").strip()
    if not p:
        return ""
    if not options:
        return "A"
    m = re.match(r"(?:[Oo]ption\s+)?([A-Z])(?:$|[\s.:)\-])", p)
    if m and ord(m.group(1)) - 65 < len(options):
        return m.group(1)
    low = p.lower()
    for j, o in enumerate(options):
        ol = o.lower()
        if low == ol or ol in low or (len(low) >= 3 and low in ol):
            return chr(65 + j)
    return ""


def row_shot(row, root=None):
    """The row's `shot` column, else a shot path its question or options name; it must exist under the repo.
    None otherwise (a text-only card)."""
    root = Path(root or ROOT)
    if row.get("shot"):
        p = Path(row["shot"]) if Path(row["shot"]).is_absolute() else root / row["shot"]
        if p.is_file():
            return str(p)
    for m in SHOT_IN_TEXT.finditer("\n".join([row.get("question", "")] + row_options(row))):
        p = root / m.group(0)
        if p.is_file():
            return str(p)
    return None


def taste_section(row, root=None):
    import compare_page as cp
    n, opts = row["id"], row_options(row)
    cards_opts = opts or [row.get("taste_pick", "")]
    pick, rules = pick_letter(row.get("taste_pick", ""), opts), row.get("rules", "").strip()
    shot = row_shot(row, root)
    cards = []
    for j, o in enumerate(cards_opts):
        letter = chr(65 + j)
        lines = [cp.esc(o)]
        pill = None
        if letter == pick:
            pill = ("taste pick", True)
            lines.append(f"Rules: <code>{cp.esc(rules or '-')}</code>")
        cards.append(cp.vote_card(f"{n}-{letter.lower()}", f"{letter}: {cp.short(o)}", shot, lines, pill,
                                  meta={"question": n, "option": letter}))
    return {"eyebrow": f"Taste pick &middot; {cp.esc(row.get('run', ''))} &middot; {cp.esc(row.get('domain', '') or '-')}",
            "h2": row.get("question", ""),
            "text": f"Tess decided this call ({cp.esc(n)}, rules {cp.esc(rules or '-')}) and the run went on with "
                    f"{cp.esc(pick or row.get('taste_pick', ''))}. Vote yes on the option you would pick: "
                    "yes on the taste pick confirms it, yes on another reverses it.", "cards": cards}


def votes(path=None, page=None, root=None, today=None):
    """Put one Design Votes section on the page per unvoted DECIDE row; mark those rows `voted`. Returns their ids.
    A row already marked, or whose cards are already on the page (`data-id="taste-<n>-`), is skipped."""
    import compare_page as cp
    page = Path(page or PAGE)
    fields, rows = read_rows(path)
    text = page.read_text(encoding="utf-8")
    todo = [r for r in rows if r.get("verdict") == "DECIDE" and r.get("run") != BACKTEST and not r.get("voted")
            and re.fullmatch(r"taste-\d+", r.get("id", "")) and f'data-id="{r["id"]}-' not in text]
    if not todo:
        return []
    link0 = cp.LINK_MODE
    cp.LINK_MODE = True   # shots link as /f/<repo path> for votes_server.py, as `compare_page.py add` does
    try:
        secs = [taste_section(r, root) for r in todo]
        cp.cmd_add(str(page), str(page), secs, "Taste picks to confirm",
                   "Calls an unattended run settled with TASTE.md (<code>taste_judge.py</code>). Your vote is the "
                   "calibration data: <code>taste_judge.py calibrate</code> reads it.")
    finally:
        cp.LINK_MODE = link0
    today = today or datetime.date.today().isoformat()
    ids = {r["id"] for r in todo}
    for r in rows:
        if r.get("id") in ids:
            r["voted"] = today
    write_rows(fields, rows, path)
    return [r["id"] for r in todo]


def read_votes(rid, votes_dir=None):
    """{letter: vote} from the vote mirror files <votes_dir>/<rid>-<letter>.json."""
    out = {}
    for f in sorted(Path(votes_dir or VOTES_DIR).glob(f"{rid}-*.json")):
        m = re.fullmatch(re.escape(rid) + r"-([a-z])", f.stem)
        if not m:
            continue
        try:
            v = json.loads(f.read_text(encoding="utf-8")).get("vote", "")
        except (json.JSONDecodeError, OSError, AttributeError):
            continue
        out[m.group(1).upper()] = v
    return out


def calibrate(path=None, votes_dir=None):
    """Fill designer_pick and match from the votes; return {domain: {live, hits, backtest, bt_hits}}.
    A single `yes` card is the designer's pick. No `yes` but `no` on the taste pick's card: match no, designer_pick
    `none`. No vote files, only maybes, or two yes cards: the row is left as it is."""
    fields, rows = read_rows(path)
    for r in rows:
        if r.get("run") == BACKTEST or not re.fullmatch(r"taste-\d+", r.get("id", "")):
            continue
        vs = read_votes(r["id"], votes_dir)
        yes = [k for k, v in vs.items() if v == "yes"]
        pick = pick_letter(r.get("taste_pick", ""), row_options(r))
        if len(yes) == 1:
            r["designer_pick"] = yes[0]
            if r.get("verdict") == "DECIDE":
                r["match"] = "yes" if yes[0] == pick else "no"
        elif not yes and pick and vs.get(pick) == "no":
            r["designer_pick"] = "none"
            if r.get("verdict") == "DECIDE":
                r["match"] = "no"
    write_rows(fields, rows, path)
    return tally(rows)


def tally(rows):
    """Per-domain counts of calibrated DECIDE rows; backtest rows go to their own columns, never to `live`."""
    out = {}
    for r in rows:
        if r.get("verdict") != "DECIDE" or r.get("match") not in ("yes", "no"):
            continue
        d = out.setdefault(r.get("domain") or "-", {"live": 0, "hits": 0, "backtest": 0, "bt_hits": 0})
        hit = r["match"] == "yes"
        if r.get("run") == BACKTEST:
            d["backtest"] += 1
            d["bt_hits"] += hit
        else:
            d["live"] += 1
            d["hits"] += hit
    return out


def eligible(d):
    """TASTE.md § Trust levels: at least 20 live calibrated calls at 85% or more."""
    return d["live"] >= 20 and d["hits"] >= 0.85 * d["live"]


def _rate(hits, n):
    return f"{100 * hits / n:.0f}%" if n else "-"


def cmd_votes(a):
    ids = votes(a.csv, a.page)
    print(f"{len(ids)} taste pick section(s) added to {a.page or PAGE}" + (": " + ", ".join(ids) if ids else ""))
    return 0


def cmd_calibrate(a):
    t = calibrate(a.csv, a.votes_dir)
    print("| domain | live calls | hit rate | eligible for level 2 | backtest calls | backtest hit rate |")
    print("|---|---|---|---|---|---|")
    for dom in sorted(set(DOMAINS) | set(t)):
        d = t.get(dom, {"live": 0, "hits": 0, "backtest": 0, "bt_hits": 0})
        print(f"| {dom} | {d['live']} | {_rate(d['hits'], d['live'])} | {'yes' if eligible(d) else 'no'} | "
              f"{d['backtest']} | {_rate(d['bt_hits'], d['backtest'])} |")
    return 0


def backtest(fixture, call=None, path=None):
    """Replay the fixture's past stops through judge() with run=backtest, then record the designer's known
    answers (designer_pick, match). Returns the judged rows, each with designer_pick, match and expect_ok."""
    data = json.loads(Path(fixture).read_text(encoding="utf-8"))
    rows = data["rows"]
    out = judge([{k: r[k] for k in ("question", "options", "context", "shot") if k in r} for r in rows],
                data.get("context", ""), BACKTEST, call=call, path=path)
    changes = {}
    for src, r in zip(rows, out):
        r["key"], r["designer_pick"] = src.get("key", ""), src.get("designer_pick", "")
        r["match"] = ""
        if r["verdict"] == "DECIDE":
            r["match"] = "yes" if pick_letter(r["pick"], r["options"]) == r["designer_pick"] else "no"
        r["expect_ok"] = src.get("expect") in (None, r["verdict"])
        changes[r["id"]] = {"designer_pick": r["designer_pick"], "match": r["match"]}
    update_rows(changes, path)
    return out


def cmd_backtest(a):
    out = backtest(a.fixture, path=a.csv)
    for r in out:
        print(f"{r['id']}  {r['key']:22}  {r['verdict']:8}  pick {r['pick'] or '-'}  designer {r['designer_pick']}  "
              f"match {r['match'] or '-'}  [{' '.join(r['rules']) or '-'}]{'' if r['expect_ok'] else '  EXPECTED ESCALATE'}")
    dec = [r for r in out if r["verdict"] == "DECIDE"]
    hits = sum(r["match"] == "yes" for r in dec)
    print(f"backtest: {len(dec)} DECIDE of {len(out)}, hit rate {_rate(hits, len(dec))} ({hits}/{len(dec)}); "
          f"{sum(not r['expect_ok'] for r in out)} expected ESCALATE decided. Backtest rows never count toward level 2.")
    return 1 if any(not r["expect_ok"] for r in out) else 0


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
    v = sub.add_parser("votes", help="one Design Votes section per unvoted DECIDE row")
    v.add_argument("--page", help=f"the vote page (default {PAGE.relative_to(ROOT)})")
    c = sub.add_parser("calibrate", help="fill designer_pick/match from the votes; print per-domain hit rates")
    c.add_argument("--votes-dir", help=f"the vote mirror files (default {VOTES_DIR.relative_to(ROOT)})")
    b = sub.add_parser("backtest", help="replay a fixture's past stops (calls Tess once) and score them")
    b.add_argument("fixture")
    for p in (j, v, c, b):
        p.add_argument("--csv", help=f"the calibration CSV (default {CALIBRATION.relative_to(ROOT)})")
    v.set_defaults(func=cmd_votes)
    c.set_defaults(func=cmd_calibrate)
    b.set_defaults(func=cmd_backtest)
    a = ap.parse_args(argv)
    return a.func(a)


if __name__ == "__main__":
    sys.exit(main())
