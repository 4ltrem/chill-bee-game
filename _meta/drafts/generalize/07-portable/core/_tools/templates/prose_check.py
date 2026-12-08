#!/usr/bin/env python3
"""TEMPLATE: the measured rules for prose, checked by script before any critic call (kit: <domain>_check.py).

    python -I _tools/templates/prose_check.py DRAFT.md [--source SPEC.md]

generate.py calls check(text, source_text, n=round) and needs back (verdict, block): verdict "PASS" or "FAIL",
block a Markdown table for the blackboard. A FAIL goes straight back to the maker with no critic call (cheap).
Shape kept from the original voice check; its rules (cited spec sections exist, banned glossary terms, empty
table cells) were domain-specific and are emptied. Add one function per measured rule of your guide, each
returning rows (rule id, where, problem, fix). Ideas: word count per section, banned words, a citation on every
sentence tagged as a fact, reading level. Standard library only.
"""
import re
import sys
from pathlib import Path


def rule_example(text, source):
    """One measured rule: return [(rule, where, problem, fix)]. Replace with your guide's rules."""
    return []


RULES = [rule_example]


def check(text, source, terms=None, n=1):
    rows = [r for rule in RULES for r in rule(text, source)]
    verdict = "FAIL" if rows else "PASS"
    lines = [f"VERDICT: {verdict} (script, round {n})", "", "| # | Rule | Where | Problem | Fix |", "|---|---|---|---|---|"]
    lines += [f"| {i} | {r[0]} | {r[1]} | {r[2]} | {r[3]} |" for i, r in enumerate(rows, 1)]
    return verdict, "\n".join(lines) + "\n"


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    if not argv:
        print(__doc__)
        return 2
    source = Path(argv[argv.index("--source") + 1]).read_text(encoding="utf-8") if "--source" in argv else ""
    verdict, block = check(Path(argv[0]).read_text(encoding="utf-8"), source)
    print(block)
    return 0 if verdict == "PASS" else 1


if __name__ == "__main__":
    sys.exit(main())
