#!/usr/bin/env python3
"""TEMPLATE: a slice map of the code for an agent brief, so builders read the map, not every file.

    python -I _tools/templates/code_map.py --for WORD[,WORD...] [ROOT]

goal_agent.py calls render_for(root, words) -> text (capped by the caller). Shape kept from the original, which
listed scripts' signals, functions, exports, config keys and scene nodes for an engine's file formats; that
parsing is emptied. Fill DECL with your language's declaration pattern and FILES with your source globs.
Standard library only.
"""
import re
import sys
from pathlib import Path

FILES = ["**/*.py"]   # your source globs
DECL = re.compile(r"^\s*(?:def|class)\s+(\w+)")   # your language's declarations


def render_for(root, words, **_):
    words = [w.lower() for w in words]
    out = []
    for pattern in FILES:
        for p in sorted(Path(root).glob(pattern)):
            try:
                lines = p.read_text(encoding="utf-8", errors="replace").splitlines()
            except OSError:
                continue
            hits = [f"  {n}: {m.group(1)}" for n, line in enumerate(lines, 1) for m in [DECL.match(line)]
                    if m and any(w in m.group(1).lower() for w in words)]
            if hits:
                out.append(f"{p.relative_to(root).as_posix()}\n" + "\n".join(hits))
    return "\n".join(out) + "\n"


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    if "--for" not in argv:
        print(__doc__)
        return 2
    words = argv[argv.index("--for") + 1].split(",")
    rest = [a for a in argv if a not in ("--for", argv[argv.index("--for") + 1])]
    print(render_for(Path(rest[0]) if rest else Path.cwd(), words))
    return 0


if __name__ == "__main__":
    sys.exit(main())
