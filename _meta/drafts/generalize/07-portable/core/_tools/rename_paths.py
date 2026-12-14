#!/usr/bin/env python3
"""Move folders or files by a mapping file, then rewrite the old paths in the repo's text files.

    python -I _tools/rename_paths.py --move    [MAP]            # git mv each row (a plain move for untracked files)
    python -I _tools/rename_paths.py --rewrite [MAP] [--apply]  # dry run by default: per-file counts only

MAP (default project.json `rename.default_map`, else `<drafts>/naming/moves.tsv`) holds `old<TAB>new` rows,
repo-relative files or folders; `#` lines are comments. Rows run in order, so a file row moves out of a
folder before that folder's own row.

--rewrite is a stated exception to the edit-lines rule (the owner approves each use): a rename touches many
references in many files. It changes only the old-path strings, never anything else: the text is matched as a
whole path (not followed by a letter, digit, `_` or `-`, so `run-1` never matches inside `run-1-r5`), line
endings are kept byte for byte, and a file with no match is not written. It reads tracked and untracked (not
ignored) text files, minus the map itself, `rename.never_rewrite` and this script. Docs often write a short form
of a path; `rename.short_forms` ({"long/prefix/": "short/prefix/"}) makes both forms match. Standard library only.
"""
import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402

TEXT = [".md", ".json", ".py", ".txt", ".html", ".log", ".csv", ".tsv", ".cfg", ".yml", ".yaml", ".toml", ".diff", ".patch"]


def root():
    return project.root()


def default_map():
    return project.get("rename.default_map", project.get("paths.drafts", "_meta/drafts") + "/naming/moves.tsv")


def never(map_rel):
    return {map_rel, "_tools/rename_paths.py", *project.get("rename.never_rewrite", [])}


def git(*args):
    p = subprocess.run(["git", *args], cwd=root(), capture_output=True, text=True, encoding="utf-8")
    return p.returncode, (p.stdout + p.stderr).strip()


def rows(map_path):
    out = []
    for n, line in enumerate(Path(map_path).read_text(encoding="utf-8").splitlines(), 1):
        if line.strip() and not line.startswith("#"):
            old, sep, new = line.partition("\t")
            if not sep or not new.strip():
                sys.exit(f"{map_path}:{n}: expected old<TAB>new")
            out.append((old.strip().rstrip("/"), new.strip().rstrip("/")))
    return out


def move(pairs):
    moved = 0
    for old, new in pairs:
        src, dst = root() / old, root() / new
        if not src.exists():
            print(f"skip (not there): {old}")
            continue
        if dst.exists():
            sys.exit(f"stop: {new} already exists (row {old})")
        tracked = bool(git("ls-files", "--", old)[1])
        if new.startswith(old + "/"):   # a folder into its own subfolder: through a temporary name
            tmp = src.with_name(src.name + ".moving")
            step(old, tmp.relative_to(root()).as_posix(), tracked)
            old, src = tmp.relative_to(root()).as_posix(), tmp
        dst.parent.mkdir(parents=True, exist_ok=True)
        step(old, new, tracked)
        moved += 1
    print(f"moved {moved} of {len(pairs)} rows")


def step(old, new, tracked):
    if tracked:
        code, out = git("mv", "--", old, new)
        if code:
            sys.exit(f"git mv {old} {new} failed: {out}")
    else:
        shutil.move(str(root() / old), str(root() / new))


def short(path):
    """The form a doc writes, when `rename.short_forms` names one for this path's prefix."""
    for long, brief in (project.get("rename.short_forms", {}) or {}).items():
        if path.startswith(long):
            return brief + path[len(long):]
    return path


def pattern(pairs):
    keys = sorted({short(o) for o, _ in pairs}, key=len, reverse=True)
    return re.compile(r"(?<![\w-])(" + "|".join(re.escape(k) for k in keys) + r")(?![\w-])")


def files(map_rel):
    _, tracked = git("ls-files", "-z")
    _, other = git("ls-files", "-z", "--others", "--exclude-standard")
    names = [n for n in (tracked + "\0" + other).split("\0") if n]
    exts = {e.lower() for e in (project.get("rename.text_extensions") or TEXT)}
    skip = never(map_rel)
    return sorted({n for n in names if Path(n).suffix.lower() in exts and n not in skip and (root() / n).is_file()})


def rewrite(pairs, apply, map_rel):
    if not pairs:
        print("nothing to rewrite: the map has no rows")
        return
    to = {short(o): short(n) for o, n in pairs}
    rx = pattern(pairs)
    total, touched = 0, 0
    for name in files(map_rel):
        raw = (root() / name).read_bytes()
        try:
            text = raw.decode("utf-8")
        except UnicodeDecodeError:
            continue
        new, n = rx.subn(lambda m: to[m.group(1)], text)
        if n:
            total, touched = total + n, touched + 1
            print(f"{n:4} {name}")
            if apply:
                (root() / name).write_bytes(new.encode("utf-8"))   # same bytes outside the matches: LF/CRLF kept
    print(f"{'rewrote' if apply else 'would rewrite'} {total} path(s) in {touched} file(s)")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("map", nargs="?", default=None)
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--move", action="store_true")
    g.add_argument("--rewrite", action="store_true")
    ap.add_argument("--apply", action="store_true", help="with --rewrite: write the files (default: dry run)")
    a = ap.parse_args(argv)
    map_rel = a.map or default_map()
    if not (root() / map_rel).is_file():
        print(f"rename_paths: no map file at {map_rel}; give one with old<TAB>new rows")
        return 1
    pairs = rows(root() / map_rel)
    if a.move:
        move(pairs)
    else:
        rewrite(pairs, a.apply, map_rel)
    return 0


if __name__ == "__main__":
    sys.exit(main())
