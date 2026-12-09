#!/usr/bin/env python3
"""Print the code map: what each source file offers, so an agent reads one slice instead of grepping every file
(04-learnings C5: agents re-discover the codebase every run; one run spent most of its turns on that grep).

    python -I _tools/code_map.py [--root .] [--for NAME[,NAME...]] [--dirs src,lib]

Per file: its first comment line (or Python docstring line), then each list the language's extractors find
(classes, functions with their signatures, exports, constants...). `--for` keeps only the files that name or declare
any of the given words (a function, class, constant or file name): the goal loop passes a goal's names, so a brief
carries one slice. Standard library only; read-only; exit code 0.

Extractors are regexes per file extension, in project.json `code_map`:
  dirs        folders under the root to scan (default: the ones of src, lib, app that exist, else the root)
  skip_dirs   folder names never entered (default: tests, node_modules, __pycache__, .git, dist, build, _runs)
  languages   {".ext": {"comment": "#", "docstring": true,
                        "lists": {"Label": "regex with group 1 = the name and an optional group 2 = a signature"}}}
              Each regex is matched per line (re.M). Python and JavaScript/TypeScript are built in; a project
              entry for the same extension replaces the built-in one, so a new language is one config block.
"""
import argparse
import os
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402

LANGUAGES = {
    ".py": {"comment": "#", "docstring": True, "lists": {
        "Classes": r"^class\s+(\w+)(\([^)]*\))?",
        "Functions": r"^(?:async\s+)?def\s+([A-Za-z]\w*)\s*(\([^)]*\))",
        "Constants": r"^([A-Z][A-Z0-9_]{2,})\s*="}},
    ".js": {"comment": "//", "docstring": False, "lists": {
        "Classes": r"^(?:export\s+)?class\s+(\w+)",
        "Functions": r"^(?:export\s+)?(?:async\s+)?function\s*\*?\s*(\w+)\s*(\([^)]*\))",
        "Arrow functions": r"^(?:export\s+)?const\s+(\w+)\s*=\s*(?:async\s*)?(\([^)]*\))\s*=>",
        "Exports": r"^export\s+(?:default\s+)?(?:const|let|var|function|class)\s+(\w+)"}},
}
LANGUAGES[".mjs"] = LANGUAGES[".ts"] = LANGUAGES[".js"]
SKIP_DEFAULT = ["tests", "node_modules", "__pycache__", ".git", "dist", "build", "_runs"]


def languages():
    out = dict(LANGUAGES)
    out.update(project.get("code_map.languages", {}) or {})
    return out


def header_line(text, lang):
    """The first line of the file's leading comment block (or Python docstring), without the comment mark."""
    mark = lang.get("comment", "#")
    lines = text.splitlines()
    for i, line in enumerate(lines):
        s = line.strip()
        if s.startswith("#!") or not s:
            continue
        if s.startswith(mark):
            return s.lstrip(mark).strip()
        if lang.get("docstring") and s[:3] in ('"""', "'''"):
            body = s[3:].strip().rstrip('"\'')
            return body or (lines[i + 1].strip() if i + 1 < len(lines) else "")
        break
    return ""


def file_entry(path, lang):
    with open(path, encoding="utf-8", errors="replace") as fh:
        text = fh.read()
    lists = {}
    for label, rx in lang.get("lists", {}).items():
        items = []
        for m in re.finditer(rx, text, re.M):
            name = m.group(1) + (re.sub(r"\s+", " ", m.group(2)) if m.lastindex and m.lastindex >= 2 and m.group(2) else "")
            if name not in items:
                items.append(name)
        if items:
            lists[label] = items
    return {"file": os.path.basename(path), "path": path, "about": header_line(text, lang), "lists": lists}


def matches(entry, words):
    hay = " ".join([entry["file"]] + [x for v in entry["lists"].values() for x in v])
    return any(re.search(r"\b" + re.escape(w) + r"\b", hay) for w in words)


def render_entries(entries, root=None):
    out = ["## Files", ""]
    for e in entries:
        rel = os.path.relpath(e["path"], root).replace(os.sep, "/") if root else e["file"]
        out += [f"### `{rel}`", ""]
        if e["about"]:
            out.append(e["about"])
        for label, items in e["lists"].items():
            out.append(f"- {label}: " + ", ".join(f"`{x}`" for x in items))
        out.append("")
    return out


def scan(root, dirs=None):
    """[entry] for every source file of a configured language under the scanned folders, sorted by path."""
    langs, skip = languages(), set(project.get("code_map.skip_dirs", SKIP_DEFAULT))
    dirs = dirs or project.get("code_map.dirs") or [d for d in ("src", "lib", "app") if os.path.isdir(os.path.join(root, d))] or ["."]
    entries = []
    for d in dirs:
        for dirpath, subdirs, files in os.walk(os.path.join(root, d)):
            subdirs[:] = sorted(x for x in subdirs if x not in skip)
            for f in sorted(files):
                lang = langs.get(os.path.splitext(f)[1].lower())
                if lang:
                    entries.append(file_entry(os.path.join(dirpath, f), lang))
    return sorted(entries, key=lambda e: e["path"])


def render_for(root, words, scripts=True, nodes=False, dirs=None):
    """The map as Markdown, sliced to `words` when given (the goal loop puts this in a step's briefs).
    `nodes` is accepted for callers written for projects with scene files and ignored here."""
    entries = scan(root, dirs)
    if words:
        entries = [e for e in entries if matches(e, words)]
    out = ["# Code map" + (f" for {', '.join(words)}" if words else ""), "",
           "Generated by `python -I _tools/code_map.py`; do not edit.", ""]
    if scripts:
        out += render_entries(entries, root)
    return "\n".join(out)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--root", default=str(project.ROOT))
    ap.add_argument("--for", dest="words", default="", help="comma-separated names to slice on")
    ap.add_argument("--dirs", default="", help="comma-separated folders under the root (default: from project.json)")
    args = ap.parse_args(argv)
    words = [w.strip() for w in args.words.split(",") if w.strip()]
    dirs = [d.strip() for d in args.dirs.split(",") if d.strip()] or None
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass
    print(render_for(args.root, words, dirs=dirs))
    return 0


if __name__ == "__main__":
    sys.exit(main())
