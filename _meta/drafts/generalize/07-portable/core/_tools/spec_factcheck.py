#!/usr/bin/env python3
"""Fact-check a spec's claims about how the product behaves today, before agents build from it.

    python -I _tools/spec_factcheck.py <spec.md>             # claims -> read-only agent -> factcheck.md
    python -I _tools/spec_factcheck.py <spec.md> --no-agent  # print the claims only, no agent call

A spec's `## Changes` (and contract lines) state existing behaviour as fact: "like the rest of the info row", "as in
1.2", "stays", "unchanged". One such claim was wrong, the code said otherwise, and nobody checked (04-learnings B6:
check a spec statement against the approved reference before building on it). This script pulls each such sentence
(with its item), sends only those to one read-only agent call (the `factcheck.agent` role, which checks statements
against code), and writes `<factcheck.report_dir>/<version>/factcheck.md`: one row per claim, TRUE / UNTRUE / UNCLEAR
with the file:line read, or NEW for a sentence that only describes the change.

The goal loop's build run refuses to start unless that file matches the spec's current text (`spec_hash`) and every
row is TRUE or NEW (`gate()`): fix an UNTRUE claim in the spec (then re-run this), and settle an UNCLEAR one by
editing the spec or by changing the row's verdict to TRUE by hand after checking it (the owner's call). A spec edited
mid-build keeps the verdict each unchanged sentence had before the build changed the code it describes; only new or
reworded sentences go to the agent. Standard library only, plus `generate.run_agent`, and `runlog` / `budget_guard`
when the package has them (without them nothing is logged and no budget is checked).

Settings (project.json `factcheck`): agent (default "doc-auditor"), report_dir (default "reports/factcheck"),
code_dirs (the folders the agent reads; default ["src"]), claim_regex, max_turns (default 40), log_table.
"""
import argparse
import hashlib
import re
import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))  # -I leaves the script's folder off sys.path
import project  # noqa: E402
import spec_lint  # noqa: E402  (item_sentences reads the spec the way the goal loop does)

ROOT = project.ROOT
# Phrases that state existing behaviour. A sentence with one of them is a claim about today's product.
CLAIM_DEFAULT = (r"\blike the\b|\bas in \d|\bas today\b|\bas before\b|\bunchanged\b|\bstays?\b|\bstill\b|\bonly\b|"
                 r"\bnever\b|\bToday\b|\bkeeps?\b|\balready\b|\bcurrently\b|\bexisting\b")
VERDICT_ROW = re.compile(r"^\|\s*(\d+)\s*\|\s*(TRUE|UNTRUE|UNCLEAR|NEW)\s*\|([^|]*)\|(.*)\|\s*$", re.M)
ROW = re.compile(r"^\|\s*\d+\s*\|\s*(TRUE|UNTRUE|UNCLEAR|NEW)\s*\|(.*?)\|(.*?)\|\s*([^|]*?)\s*\|\s*(.*?)\s*\|\s*$", re.M)


def agent():
    return project.get("factcheck.agent", "doc-auditor")


def claim_re():
    return re.compile(project.get("factcheck.claim_regex") or CLAIM_DEFAULT, re.I)


def spec_hash(spec_path):
    return hashlib.sha1(Path(spec_path).read_text(encoding="utf-8").encode("utf-8")).hexdigest()[:12]


def version_of(spec_path):
    m = re.match(r"[\d.]+[a-z]?", Path(spec_path).stem)
    return m.group(0) if m else Path(spec_path).stem


def claims(spec_path):
    """[(item, sentence)] for every Changes or contract sentence that states existing behaviour, deduplicated."""
    rx, seen, out = claim_re(), set(), []
    for item, _where, s in spec_lint.item_sentences(spec_path):
        if rx.search(s) and (item, s) not in seen:
            seen.add((item, s))
            out.append((item, s))
    return out


def prompt(spec_path, rows):
    listed = "\n".join(f"{i}. (item {item}) {s}" for i, (item, s) in enumerate(rows, 1))
    dirs = ", ".join(f"`{d}`" for d in project.get("factcheck.code_dirs", ["src"]))
    return (f"Fact-check these sentences from the spec `{Path(spec_path).as_posix()}`. Each one states how the "
            f"product behaves today (before this spec is built). Do not judge the spec's new changes: only whether the "
            f"part about the current product is true of the code now in {dirs}. "
            f"Read the code; quote nothing longer than a line. Reply with only this table, one row "
            f"per sentence, in order, no other text:\n\n| # | Verdict | Evidence | Why |\n|---|---|---|---|\n\n"
            f"Verdict is TRUE or UNTRUE for a claim about the current product; NEW when the sentence only describes "
            f"what this spec adds or changes (nothing about today's product to check); UNCLEAR when the code doesn't "
            f"settle it. Evidence is the `file:line` you read (blank for NEW). Why is one short sentence.\n\n{listed}\n")


def parse_reply(reply, n):
    """{number: (verdict, evidence, why)} for rows 1..n; a missing row is UNCLEAR (the agent said nothing on it)."""
    got = {int(m.group(1)): (m.group(2), m.group(3).strip(), m.group(4).strip()) for m in VERDICT_ROW.finditer(reply)}
    return {i: got.get(i, ("UNCLEAR", "", "no row in the reply")) for i in range(1, n + 1)}


def cell_text(t):
    """A claim as its table cell holds it (no pipes, no newlines)."""
    return str(t).replace("|", "/").replace("\n", " ")


def earlier_verdicts(path):
    """{(item, claim cell): (verdict, evidence, why)} from an existing fact-check file."""
    if not path.is_file():
        return {}
    return {(m.group(4), m.group(5)): (m.group(1), m.group(2).strip(), m.group(3).strip())
            for m in ROW.finditer(path.read_text(encoding="utf-8"))}


def render(spec_path, rows, verdicts, note=""):
    cell = cell_text
    head = (f"---\nspec: {Path(spec_path).name}\nspec_hash: {spec_hash(spec_path)}\nclaims: {len(rows)}\n"
            f"untrue: {sum(v[0] == 'UNTRUE' for v in verdicts.values())}\n"
            f"unclear: {sum(v[0] == 'UNCLEAR' for v in verdicts.values())}\n---\n"
            f"# Fact-check: {Path(spec_path).name}\n\n"
            f"Written by `_tools/spec_factcheck.py`. The goal loop builds only when every row is TRUE or NEW and "
            f"`spec_hash` matches the spec. Fix an UNTRUE claim in the spec and re-run; settle an UNCLEAR one in the "
            f"spec, or set its verdict to TRUE by hand once checked.{note}\n\n"
            f"| # | Verdict | Evidence | Why | Item | Claim |\n|---|---|---|---|---|---|\n")
    return head + "".join(f"| {i} | {v[0]} | {cell(v[1])} | {cell(v[2])} | {item} | {cell(s)} |\n"
                          for i, ((item, s), v) in enumerate(zip(rows, verdicts.values()), 1))


def report_path(spec_path, root=None):
    return (root or ROOT) / project.get("factcheck.report_dir", "reports/factcheck") / version_of(spec_path) / "factcheck.md"


def gate(spec_path, root=None):
    """(ok, message) for the goal loop: the fact-check exists for this exact spec text and has only TRUE rows."""
    path = report_path(spec_path, root)
    rel = path.relative_to(root or ROOT).as_posix()
    fix = f"run `python -I _tools/spec_factcheck.py {Path(spec_path).as_posix()}`"
    if not path.is_file():
        return False, f"no fact-check of the spec's claims yet ({rel}); {fix} first"
    text = path.read_text(encoding="utf-8")
    m = re.search(r"^spec_hash: (\w+)", text, re.M)
    if not m or m.group(1) != spec_hash(spec_path):
        return False, f"{rel} is for an older text of the spec; {fix} again"
    bad = [(int(r.group(1)), r.group(2)) for r in re.finditer(r"^\|\s*(\d+)\s*\|\s*(UNTRUE|UNCLEAR)\s*\|", text, re.M)]
    if bad:
        return False, (f"{rel} has " + ", ".join(f"#{i} {v}" for i, v in bad) + ": fix an UNTRUE claim in the spec "
                       f"and re-run the fact-check; settle an UNCLEAR one in the spec, or set its verdict to TRUE by "
                       f"hand once checked (the owner's call)")
    return True, f"{rel}: every claim TRUE or NEW"


def ask(spec_path, rows):
    """One agent call (after the budget guard when there is one); returns (verdicts, note). Logged when runlog exists."""
    import generate as g
    try:
        import budget_guard
        if not budget_guard.overridden():
            verdict, msg = budget_guard.decide(budget_guard.latest(), agent())
            if verdict == "deny":
                raise SystemExit(f"spec_factcheck: {msg}")
    except ImportError:
        pass
    reply, u = g.run_agent(agent(), prompt(spec_path, rows), tools="Read,Grep,Glob",
                           max_turns=int(project.get("factcheck.max_turns", 40)))
    g.log_runs(f"spec fact-check {Path(spec_path).name}", [(agent(), 1, u)],
               table=project.get("factcheck.log_table", g.LOG_TABLE))
    tokens = u.get("tokens")
    return parse_reply(reply, len(rows)), (f" {agent()}: {tokens:,} tokens, {u.get('turns')} turns." if tokens is not None
                                           else f" {agent()}: usage not reported.")


def main(argv=None):
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("spec")
    ap.add_argument("--no-agent", action="store_true", help="print the claims only")
    a = ap.parse_args(argv)
    path = Path(a.spec)
    if not path.is_file():
        path = ROOT / project.get("spec.dir", "specs") / a.spec
    rows = claims(path)
    if a.no_agent:
        for i, (item, s) in enumerate(rows, 1):
            print(f"{i:3}. (item {item}) {s}")
        print(f"{len(rows)} claims")
        return 0
    kept = earlier_verdicts(report_path(path))
    new = [r for r in rows if (str(r[0]), cell_text(r[1])) not in kept]
    fresh, verdicts = {}, {}
    if rows and not new:
        note = " Every claim kept its earlier verdict."
    elif rows:
        got, note = ask(path, new)
        fresh = dict(zip(new, got.values()))
    else:
        note = " No claims found: nothing to check."
    if rows:   # a mid-build spec edit re-checks only its new sentences; the rest keep the verdict they had
        verdicts = {i: fresh[r] if r in new else kept[(str(r[0]), cell_text(r[1]))] for i, r in enumerate(rows, 1)}
        if len(new) < len(rows):
            note += f" {len(rows) - len(new)} unchanged claims kept their earlier verdicts; {len(new)} checked now."
    out = report_path(path)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(render(path, rows, verdicts, note), encoding="utf-8")
    ok, msg = gate(path)
    print(f"spec_factcheck: {len(rows)} claims; {msg}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
