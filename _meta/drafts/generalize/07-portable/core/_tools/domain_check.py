#!/usr/bin/env python3
"""Check the measurable rules of the project's guide over a folder: the script half of the refine loop's evaluator.

    python -I _tools/domain_check.py [--root DIR] [--guide FILE] [--shots DIR] [--only RULE,...] [--json FILE]

Measure first, judge second: everything a number can settle is a script row here, so the critic only judges what a
script cannot measure, and the loop cannot pass by persuasion (04-learnings §A). Each rule is a function registered
with `@rule(id, description)`; it reads the folder (and the render folder, if any) and adds rows to the Report:

    rule ID | where (file:line) | finding (the measured value) | Fix

A row is blocking unless added with `minor=True` (advisory: listed, never fails the run). A Fix that needs a creative
choice (two or more acceptable answers, or a new token) ends with "(owner)" and lists the options, option A being
the one that fits the current guide; refine_loop.py sends the refiner option A and logs the choice (a row with no
option A stops the loop for the owner).

The registry starts with one neutral example rule (X1, long lines) so the plumbing runs end to end; replace it with
the project's own rules. Rule settings live in project.json under `domain_check.*`; a rule whose settings are unset
does nothing. Prints the table and exits 1 if any row is blocking, else 0 (2 on a usage error). `--json` writes the
rows ([{rule, where, finding, fix, minor, owner}]) that refine_loop.py reads. Known-bad fixtures that every rule must
catch: critic_fixtures/README.md. Standard library only.
"""
import argparse
import fnmatch
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

RULES = {}   # id -> {"fn", "description"}, in registration order (the table's sort order)


def rule(rid, description):
    """Register a check: `fn(ctx, report)` where ctx = {root, guide, guide_text, shots, settings}."""
    def wrap(fn):
        RULES[rid] = {"fn": fn, "description": description}
        return fn
    return wrap


class Report:
    def __init__(self, root):
        self.root, self.rows = Path(root), []

    def add(self, rule_id, path, line, finding, fix, minor=False):
        p = Path(path)
        try:
            where = p.resolve().relative_to(self.root.resolve()).as_posix()
        except ValueError:
            where = p.as_posix()
        self.rows.append({"rule": rule_id, "where": f"{where}:{line}", "finding": finding, "fix": fix,
                          "minor": minor, "owner": fix.endswith("(owner)")})


def files(root, globs):
    """Files under root matching any glob (relative to root; `**/` also matches no folder)."""
    root, out = Path(root), []
    for p in sorted(root.rglob("*")):
        name = p.relative_to(root).as_posix() if p.is_file() else None
        if name and any(fnmatch.fnmatch(name, g) or fnmatch.fnmatch(name, g.replace("**/", "")) for g in globs or []):
            out.append(p)
    return out


# ---- rules ---------------------------------------------------------------------------------
# One neutral example. Settings: domain_check.x1 = {"files": ["**/*.md"], "max": 120}. A project replaces it.

@rule("X1", "lines in the configured files are at most `max` characters")
def long_lines(ctx, rep):
    s = ctx["settings"].get("x1") or {}
    if not s.get("files"):
        return
    limit = int(s.get("max", 120))
    for f in files(ctx["root"], s["files"]):
        for i, line in enumerate(f.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if len(line) > 2 * limit:
                rep.add("X1", f, i, f"line is {len(line)} characters > {limit}", f"wrap the line under {limit}")
            elif len(line) > limit:   # a near miss has two acceptable answers: the loop takes A
                rep.add("X1", f, i, f"line is {len(line)} characters > {limit}",
                        f"A: wrap the line under {limit}; B: raise domain_check.x1.max to {len(line)} (owner)")


# ---- runner --------------------------------------------------------------------------------

def run(root, guide=None, shots=None, only=None):
    """Every registered rule (or `only` those ids) over root; rows sorted by rule order, then place."""
    root = Path(root)
    guide_text = Path(guide).read_text(encoding="utf-8") if guide and Path(guide).is_file() else ""
    ctx = {"root": root, "guide": guide, "guide_text": guide_text, "shots": Path(shots) if shots else None,
           "settings": project.get("domain_check", {}) or {}}
    rep = Report(root)
    for rid, r in RULES.items():
        if only and rid not in only:
            continue
        r["fn"](ctx, rep)
    order = {rid: i for i, rid in enumerate(RULES)}
    rep.rows.sort(key=lambda r: (order.get(r["rule"], 999), r["where"]))
    return rep.rows


def table(rows):
    lines = ["| # | Rule | Where | Finding | Fix |", "|---|---|---|---|---|"]
    for i, r in enumerate(rows, 1):
        fix = r["fix"] + (" (minor)" if r["minor"] else "")
        lines.append(f"| {i} | {r['rule']} | `{r['where']}` | {r['finding']} | {fix} |")
    return "\n".join(lines)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", default=str(project.root() / (project.get("refine.target") or ".")),
                    help="the folder to check (or a fixture folder)")
    ap.add_argument("--guide", default=str(project.root() / (project.get("refine.guide") or
                                                             project.get("project.source_of_truth", "SPEC.md"))))
    ap.add_argument("--shots", help="a render folder some rules read")
    ap.add_argument("--only", help="comma list of rule ids")
    ap.add_argument("--json", help="also write the rows as JSON here")
    ap.add_argument("--list", action="store_true", help="list the registered rules and exit")
    a = ap.parse_args(argv)
    if a.list:
        for rid, r in RULES.items():
            print(f"{rid}: {r['description']}")
        return 0
    if not Path(a.root).is_dir():
        print(f"domain_check: no folder {a.root}")
        return 2
    only = {x.strip() for x in a.only.split(",")} if a.only else None
    rows = run(Path(a.root), a.guide, a.shots, only)
    blocking = [r for r in rows if not r["minor"]]
    if a.json:
        Path(a.json).write_text(json.dumps(rows, indent=1, ensure_ascii=False), encoding="utf-8")
    if rows:
        print(table(rows))
    print(f"\ndomain_check: {'FAIL' if blocking else 'PASS'}, {len(blocking)} blocking row(s), "
          f"{sum(r['owner'] for r in rows)} for the owner, {len(rows) - len(blocking)} advisory")
    return 1 if blocking else 0


if __name__ == "__main__":
    sys.exit(main())
