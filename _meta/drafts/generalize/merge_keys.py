#!/usr/bin/env python3
"""Build helper for session 3 (not part of the package): merge 07-portable/_keys/*.json and project.py
DEFAULTS into core/_tools/project.reference.json (every key, deep-merged), and the _keys/*.md notes into
core/_tools/PROJECT_KEYS.md.   python -I _meta/drafts/generalize/merge_keys.py
"""
import json
import sys
from pathlib import Path

PKG = Path(__file__).resolve().parent / "07-portable"
KEYS = Path(__file__).resolve().parent / "keys"   # the porting groups' fragments (moved out of the package)
sys.path.insert(0, str(PKG / "core" / "_tools"))
import project  # noqa: E402


def merge(base, over, where, clashes):
    for k, v in over.items():
        if isinstance(v, dict) and isinstance(base.get(k), dict):
            merge(base[k], v, f"{where}.{k}", clashes)
        else:
            if k in base and base[k] != v and base[k] is not None and v is not None:
                clashes.append(f"{where}.{k}: {base[k]!r} vs {v!r}")
            if v is not None or k not in base:
                base[k] = v


def main():
    data = json.loads(json.dumps(project.DEFAULTS))
    clashes = []
    for f in sorted(KEYS.glob("*.json")):
        merge(data, json.loads(f.read_text(encoding="utf-8")), f.stem, clashes)
    out = PKG / "core" / "_tools" / "project.reference.json"
    out.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8", newline="\n")
    notes = ["# project.json keys\n",
             "Every key a script reads, by group. `project.reference.json` holds each with its default; copy only the "
             "keys you change into `project.json`.\n"]
    for f in sorted(KEYS.glob("*.md")):
        notes.append("\n" + f.read_text(encoding="utf-8").strip() + "\n")
    (PKG / "core" / "_tools" / "PROJECT_KEYS.md").write_text("".join(notes), encoding="utf-8", newline="\n")
    print(f"wrote {out.name}; {len(clashes)} clashes")
    for c in clashes:
        print("  " + c)


if __name__ == "__main__":
    main()
