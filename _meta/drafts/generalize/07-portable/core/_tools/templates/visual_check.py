#!/usr/bin/env python3
"""TEMPLATE: the measured look rules, checked by script before the critic sees the renders (kit: <domain>_check.py).

    python -I _tools/templates/visual_check.py PRODUCT_FOLDER --guide STYLE_GUIDE.md [--shots DIR]

style_loop.py calls run(product_folder, guide_path, shots=dir) -> rows and table(rows) -> Markdown. Each row is a
dict: rule, where, finding, fix, minor (bool). A row that is not minor blocks the round.
Shape kept from the original style check; its rules (palette distance per material, touch-target sizes, font
sizes over 3D scene files) were engine-specific and are emptied. Add one function per measured rule of your guide
(palette tokens from the guide, sizes from your layout files, minimum contrast...). Standard library only.
"""
import sys
from pathlib import Path


def rule_example(root, guide_text, shots):
    """One measured rule: return [{"rule", "where", "finding", "fix", "minor"}]. Replace with yours."""
    return []


RULES = [rule_example]


def run(root, guide, shots=None, **_):
    guide_text = Path(guide).read_text(encoding="utf-8") if guide and Path(guide).is_file() else ""
    return [r for rule in RULES for r in rule(Path(root), guide_text, shots)]


def table(rows):
    out = ["| # | Rule | Where | Finding | Fix |", "|---|---|---|---|---|"]
    out += [f"| {i} | {r['rule']}{' (minor)' if r['minor'] else ''} | `{r['where']}` | {r['finding']} | {r['fix']} |"
            for i, r in enumerate(rows, 1)]
    return "\n".join(out) + "\n"


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    if not argv:
        print(__doc__)
        return 2
    guide = argv[argv.index("--guide") + 1] if "--guide" in argv else ""
    shots = argv[argv.index("--shots") + 1] if "--shots" in argv else None
    rows = run(argv[0], guide, shots=shots)
    print(table(rows) if rows else "no measured rule failed")
    return 1 if any(not r["minor"] for r in rows) else 0


if __name__ == "__main__":
    sys.exit(main())
