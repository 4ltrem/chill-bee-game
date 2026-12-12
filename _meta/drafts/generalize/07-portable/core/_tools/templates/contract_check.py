#!/usr/bin/env python3
"""TEMPLATE: when two builders share names (code looks up what assets define, events need listeners), every name
one side looks up exists on the other side (a floor check).

    python -I _tools/templates/contract_check.py

Why: two makers working in parallel drifted apart; a lookup of a renamed name failed only at run time. The
original parsed an engine's scripts and scene files; that parsing is emptied. Fill LOOKUPS (where names are used)
and DEFINITIONS (where they are declared). Add it to project.json checks.pre_commit once filled. Standard library only.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LOOKUPS = []        # [(glob, regex with one group = the name looked up)], e.g. [("src/**/*.ts", r'getById\("(\w+)"\)')]
DEFINITIONS = []    # [(glob, regex with one group = the name defined)], e.g. [("assets/**/*.html", r'id="(\w+)"')]


def names(rules, root):
    out = {}
    for glob, rx in rules:
        for p in root.glob(glob):
            for n, line in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
                for m in re.finditer(rx, line):
                    out.setdefault(m.group(1), f"{p.relative_to(root).as_posix()}:{n}")
    return out


def check(root=ROOT):
    defined = names(DEFINITIONS, root)
    return [f"contract: {where} looks up `{name}`, which nothing defines"
            for name, where in sorted(names(LOOKUPS, root).items()) if name not in defined]


def main():
    problems = check()
    for p in problems:
        print(p)
    if not LOOKUPS:
        print("contract: template not filled (LOOKUPS empty); nothing checked")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
