#!/usr/bin/env python3
"""Read _tools/project.json: the one place every domain name lives.

    import project; cfg = project.load(); project.get("guard.run_owned", [])
    python -I _tools/project.py KEY            print one value (dotted key) as JSON

A missing file or key gives the default, so a tool never fails because a setting is not filled yet.
Standard library only.
"""
import json
import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
FILE = TOOLS / "project.json"
_cache = {}


def load(path=None):
    """The whole config as a dict ({} if the file is missing or unreadable)."""
    p = Path(path) if path else FILE
    key = str(p)
    if key not in _cache:
        try:
            _cache[key] = json.loads(p.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            _cache[key] = {}
    return _cache[key]


def get(dotted, default=None, cfg=None):
    """One value by dotted key, e.g. get("guard.run_owned", [])."""
    node = load() if cfg is None else cfg
    for part in dotted.split("."):
        if not isinstance(node, dict) or part not in node:
            return default
        node = node[part]
    return node


def path(dotted, default, cfg=None):
    """A repo-relative path setting as an absolute Path."""
    return ROOT / get(dotted, default, cfg)


def persona(role, cfg=None):
    """The persona name for a role, or the role name when none is set."""
    return get(f"roles.{role}", "", cfg) or role


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(2)
    print(json.dumps(get(sys.argv[1]), indent=1))
