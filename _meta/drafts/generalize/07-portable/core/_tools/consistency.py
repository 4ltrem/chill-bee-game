#!/usr/bin/env python3
"""Check that the docs agree with the files they describe. Exit 1 on any mismatch.

    python -I _tools/consistency.py

Runs in the pre-commit floor, so a commit where a doc contradicts its source of truth is refused. It checks
facts a script can verify; the end-of-day doc audit covers meaning. Only the checks that hold for any repo
are here (the ones tied to one project's scripts were left out); each is switched by project.json
`consistency.checks` ({"generated": true, "roster": true, "map": true}):
  - generated: every generated section is up to date (_tools/sync_docs.py)
  - roster: every role definition in `paths.roles` has a roster row in `consistency.roster_file` (a table row
    whose cells link its file), every roster link points at a definition that exists, and the route table
    `consistency.route_doc` (default AGENTS.md) mentions every definition's path. When a roster row and the
    definition's frontmatter both name a model, the two must agree.
  - map: every top-level file or folder git tracks (no dot entries) has a row in each map table listed in
    `consistency.map_docs` ([[file, "## Heading"], ...], default the route doc's "## Where things live"), unless
    it is in `consistency.map_exempt`. A row's first cell names it by a link `[x](path)` or a backticked `path`.
A check whose doc is absent is skipped, not failed. History (dated logs, run folders, session logs, proposals)
is not checked: it records what was true when written. Standard library only.
"""
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402
import sync_docs  # noqa: E402

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

DEFAULT_CHECKS = {"generated": True, "roster": True, "map": True}
DEFAULT_EXEMPT = ["README.md", "CLAUDE.md", "AGENTS.md", "GEMINI.md", "LICENSE", "CONTEXT.md"]


def enabled(name):
    return bool((project.get("consistency.checks", DEFAULT_CHECKS) or {}).get(name, DEFAULT_CHECKS[name]))


def lines(path):
    return path.read_text(encoding="utf-8").splitlines()


def roles(root):
    return {s: sync_docs.role(s, root) for s in sync_docs.role_slugs(root)}


def check_roster(root, defs):
    roster_rel = project.get("consistency.roster_file", "_meta/team.md")
    route_rel = project.get("consistency.route_doc", "AGENTS.md")
    folder = project.get("paths.roles", "roles")
    problems, roster = [], {}
    team = root / roster_rel
    if team.is_file():
        for n, line in enumerate(lines(team), 1):
            if not line.startswith("|"):
                continue
            for slug in re.findall(r"\]\((?:[^)]*/)?" + re.escape(folder.rstrip("/").split("/")[-1])
                                   + r"/([\w.-]+?)\.md\)", line):
                roster[slug] = (n, line)
        for slug, a in defs.items():
            if slug not in roster:
                problems.append(f"{roster_rel}: no roster row links {folder}/{slug}.md ({a['name']})")
                continue
            n, line = roster[slug]
            model = a["model"].lower()
            if model:
                cells = [c.strip().lower() for c in line.strip("|").split("|")]
                known = {d["model"].lower() for d in defs.values() if d["model"]}
                shown = [k for k in known if k in cells]
                if shown and model not in shown:
                    problems.append(f"{roster_rel}:{n}: {slug} listed as {shown[0]}, but its definition has model: {model}")
        for slug, (n, _) in roster.items():
            if slug not in defs:
                problems.append(f"{roster_rel}:{n}: row links a missing definition {folder}/{slug}.md")
    route = root / route_rel
    if route.is_file():
        text = route.read_text(encoding="utf-8")
        for slug, a in defs.items():
            if f"{folder}/{slug}.md" not in text:
                problems.append(f"{route_rel}: no route mentions {folder}/{slug}.md ({a['name']})")
    return problems


def tracked_top(root):
    """Top-level names git tracks (no dot entries), or None outside a git checkout."""
    try:
        p = subprocess.run(["git", "-C", str(root), "ls-files"], capture_output=True, text=True, encoding="utf-8")
    except OSError:
        return None
    if p.returncode or not p.stdout.strip():
        return None
    return sorted({l.split("/", 1)[0] for l in p.stdout.splitlines() if l and not l.startswith(".")})


def check_map(root, names=None):
    """Every top-level tracked file and folder has a row in each map table: a doc that maps the repo falls
    behind by omission, which no other check sees."""
    names = tracked_top(root) if names is None else names
    exempt = set(project.get("consistency.map_exempt", DEFAULT_EXEMPT))
    maps = project.get("consistency.map_docs", [[project.get("consistency.route_doc", "AGENTS.md"),
                                                 "## Where things live"]])
    problems = []
    for doc, heading in maps:
        path = root / doc
        if not names or not path.is_file():
            continue
        whole = path.read_text(encoding="utf-8")
        if heading not in whole:
            problems.append(f"{doc}: no '{heading}' section to hold the map")
            continue
        table = whole.split(heading, 1)[1].split("\n## ", 1)[0]
        listed = set()
        for first in re.findall(r"^\|([^|]+)\|", table, re.M):
            for p in re.findall(r"\]\(([^)]+)\)|`([^`]+)`", first):
                listed.add((p[0] or p[1]).lstrip("./").split("/", 1)[0])
        problems += [f"{doc}: {heading.lstrip('# ')} has no row for `{n}` (add one, or add it to "
                     "project.json consistency.map_exempt if it is deliberately left out)" for n in names
                     if n not in listed and n not in exempt]
    return problems


def check(root=None):
    root = root or project.root()
    problems = []
    if enabled("generated"):
        problems += sync_docs.sync(check=True, root=root)
    if enabled("roster"):
        problems += check_roster(root, roles(root))
    if enabled("map"):
        problems += check_map(root)
    return problems


def main(argv=None):
    problems = check()
    for p in problems:
        print(p)
    if problems:
        print(f"{len(problems)} doc mismatch(es); fix the docs (or run python -I _tools/sync_docs.py)")
        return 1
    print("docs agree with the files they describe")
    return 0


if __name__ == "__main__":
    sys.exit(main())
