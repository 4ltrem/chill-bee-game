#!/usr/bin/env python3
"""Rewrite the generated sections of the docs from their source of truth.

    python -I _tools/sync_docs.py           rewrite every generated section
    python -I _tools/sync_docs.py --check   change nothing; exit 1 if any section is out of date

A generated section sits between two markers in a Markdown file:

    <!-- generated: roles-table (python -I _tools/sync_docs.py; do not edit by hand) -->
    ...
    <!-- /generated: roles-table -->

Facts that live in code or config are written here instead of being copied by hand, so a doc cannot drift
from them. Generators are registered in project.json `sync_docs.generators`, {name: "module:function"}: the
module is imported from `_tools/`, the function takes the repo root and returns the section text (ending in a
newline). Two are built in: `roles-table` (each role's model, tools and summary from its definition's
frontmatter in `paths.roles`) and `run-summary` (the run log CSV's summary, when runlog.py is present).
Files that hold sections: project.json `sync_docs.docs`; unset, every .md file outside dot-folders and
node_modules that contains a marker. consistency.py runs the same check; the facts that cannot be generated
are checked there. Standard library only.
"""
import importlib
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

BLOCK = re.compile(r"(<!-- generated: ([\w-]+)[^>]*-->\n)(.*?)(<!-- /generated: \2 -->)", re.S)
SKIP_DIRS = {"node_modules", ".git"}


def role(slug, root=None):
    """name, description, model, tools and a one-sentence summary from a role definition's frontmatter."""
    root = root or project.root()
    text = (root / project.get("paths.roles", "roles") / f"{slug}.md").read_text(encoding="utf-8")
    front = text.split("\n---", 1)[0] if text.startswith("---") else ""
    field = lambda k: (re.search(rf"^{k}:\s*(.+)$", front, re.M) or [None, ""])[1].strip().strip("\"'")
    desc = field("description")
    summary = re.split(r"(?<=\.)\s", desc, maxsplit=1)[0] if desc else ""
    return {"slug": slug, "name": field("name") or slug, "description": desc, "summary": summary,
            "model": field("model"), "tools": field("tools")}


def role_slugs(root=None):
    folder = (root or project.root()) / project.get("paths.roles", "roles")
    skip = {n.lower() for n in project.get("consistency.role_exempt", ["context", "readme", "_index"])}
    # files starting with "_" are templates (roles/_template.md), not roles
    return sorted(p.stem for p in folder.glob("*.md")
                  if p.stem.lower() not in skip and not p.stem.startswith("_")) if folder.is_dir() else []


def roles_table(root=None):
    folder = project.get("paths.roles", "roles")
    rows = ["| Role | Model | Tools | What it does |", "|---|---|---|---|"]
    for slug in role_slugs(root):
        a = role(slug, root)
        rows.append(f"| **{a['name']}** ([definition]({folder}/{slug}.md)) | {a['model'] or '-'} | "
                    f"{a['tools'] or '-'} | {a['summary']} |")
    return "\n".join(rows) + "\n"


def run_summary(root=None):
    """Per task type: runs, and averages of each measure, by agent and phase, from the run log CSV."""
    import runlog   # the usage tools' module; its absence is handled in generators()
    rows = runlog.read(root)
    avg = lambda vals: f"{round(sum(vals) / len(vals)):,}" if vals else "-"
    ints = lambda group, k: [int(float(r[k])) for r in group if r.get(k)]
    out = [f"{len(rows)} runs in the run log CSV. Averages by agent and phase; "
           "each measure averages only the runs that have it (- where none do).", ""]
    for table in dict.fromkeys(r["table"] for r in rows):
        group = [r for r in rows if r["table"] == table]
        out += [f"**{table}** ({len(group)} run{'s' if len(group) != 1 else ''})", "",
                "| Agent | Phase | Runs | Final context | Total processed | Duration |", "|---|---|---|---|---|---|"]
        for key in dict.fromkeys((r["agent"] or r["run"], r["phase"]) for r in group):
            g = [r for r in group if (r["agent"] or r["run"], r["phase"]) == key]
            secs = ints(g, "duration_s")
            out.append(f"| {key[0]} | {key[1]} | {len(g)} | {avg(ints(g, 'final_context'))} | "
                       f"{avg(ints(g, 'total_processed'))} | {avg(secs) + ' s' if secs else '-'} |")
        if len(g) != len(group):  # more than one agent: the whole table's average too
            secs = ints(group, "duration_s")
            out.append(f"| **All** | | **{len(group)}** | **{avg(ints(group, 'final_context'))}** | "
                       f"**{avg(ints(group, 'total_processed'))}** | {avg(secs) + ' s' if secs else '-'} |")
        out.append("")
    return "\n".join(out)


def generators():
    """{name: callable(root)}: the built-ins plus the ones project.json registers as 'module:function'."""
    gens = {"roles-table": roles_table}
    try:
        import runlog  # noqa: F401
        gens["run-summary"] = run_summary
    except ImportError:
        pass
    for name, spec in (project.get("sync_docs.generators", {}) or {}).items():
        mod, _, fn = str(spec).partition(":")
        try:
            gens[name] = getattr(importlib.import_module(mod), fn)
        except (ImportError, AttributeError) as e:
            raise SystemExit(f"sync_docs: generator '{name}' = '{spec}' cannot be loaded: {e}")
    return gens


def doc_files(root):
    listed = project.get("sync_docs.docs")
    if listed:
        return [root / d for d in listed]
    found = []
    for p in sorted(root.rglob("*.md")):
        parts = p.relative_to(root).parts[:-1]
        if any(x.startswith(".") or x in SKIP_DIRS for x in parts):
            continue
        try:
            if "<!-- generated:" in p.read_text(encoding="utf-8", errors="replace"):
                found.append(p)
        except OSError:
            pass
    return found


def sync(check=False, root=None):
    """Rewrite (or, with check, only compare) every generated section; return the stale ones."""
    root = root or project.root()
    gens = generators()
    stale = []
    for path in doc_files(root):
        if not path.is_file():
            continue
        doc = path.relative_to(root).as_posix()
        text = path.read_text(encoding="utf-8")

        def fill(m):
            name = m.group(2)
            if name not in gens:
                raise SystemExit(f"{doc}: unknown generated section '{name}' "
                                 "(register it in project.json sync_docs.generators)")
            new = gens[name](root)
            if new != m.group(3):
                stale.append(f"{doc}: generated section '{name}' is out of date")
            return m.group(1) + new + m.group(4)

        updated = BLOCK.sub(fill, text)
        if not check and updated != text:
            path.write_text(updated, encoding="utf-8", newline="\n")
    return stale


def main(argv=None):
    check = "--check" in (sys.argv[1:] if argv is None else argv)
    stale = sync(check)
    for line in stale:
        print(line)
    if check and stale:
        print("run: python -I _tools/sync_docs.py")
        return 1
    if not check:
        print(f"rewrote {len(stale)} section(s)" if stale else "generated sections already up to date")
    return 0


if __name__ == "__main__":
    sys.exit(main())
