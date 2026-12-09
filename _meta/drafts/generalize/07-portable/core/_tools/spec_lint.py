#!/usr/bin/env python3
"""Lint a spec before agents build from it: the spec-consistency rule, as a script. No agent call.

    python -I _tools/spec_lint.py <spec.md> [--item N]   # FAIL lines exit 1; REVIEW pairs are printed
    python -I _tools/spec_lint.py --staged               # the specs staged for commit (pre-commit gate)

Spec shape (the same one the goal loop builds from): a `## Changes` section of numbered items
(`1. **Title** text...`) and a `## Contract` section of owner bullets (`- **Owner (`folder/`):**`) whose indented
lines are that owner's checks, each naming one item ("item 2: ..."). The owner whose lines are tests is
`spec.test_owner` (default "Tests"); `spec.owners` limits which bullets count as owners (empty: any).

Findings:
  FAIL    a test line names several items. A line tied to many items waits on all of them and a fix can't be traced
          to one change (04-learnings H2: every change item needs a named owner line). Keep one item per line.
  WARN    a test line names no item and ties on keywords between items. Name its item. Also: a Changes sentence that
          says a size, speed or area changes but names no quantity (a `key`, a node or a number) for its test.
  REVIEW  two items' sentences meet on the same view and share a subject word, and one of them restricts it (never,
          only, not, hidden...) while the other asserts something there: the shape of a spec that contradicts itself
          (04-learnings B6: check a spec number against the approved reference). A person reads each pair; it doesn't fail.
  REVIEW  (cover) one item covers the screen (a full-height sheet, an overlay) and another shows something timed or
          passing (a toast, "for 4 s", a timer, a flash): say whether the timed thing waits or draws on top.
`--item N` keeps only the REVIEW pairs touching item N: run it right after writing an item.

The domain words are config, with neutral defaults: `spec_lint.views` {name: regex} (the places an item can restrict),
`spec_lint.generic` (words too common to count as a shared subject), `spec_lint.cover`, `spec_lint.timed`,
`spec_lint.answered` (regexes). With no views configured the restrict-vs-assert REVIEW is skipped; the FAIL/WARN
engine needs no config. Standard library only. Tests: python -I _tools/test_loops.py
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402

RESTRICT = re.compile(r"\b(never|only|not|no|cannot|can't|shouldn't|doesn't|don't|hidden|hide|without|unless)\b", re.I)
STOP = {"the", "and", "for", "that", "this", "with", "from", "into", "when", "then", "than", "are", "was", "were", "has",
        "have", "its", "not", "but", "all", "any", "each", "one", "two", "new", "item", "items", "test", "tests", "only",
        "same", "way", "view", "views", "spec", "which", "while", "will", "can", "also", "just", "does", "doesn"}
GENERIC_DEFAULT = ["screen", "button", "show", "shows", "phase", "stage", "still", "again", "also", "then", "there",
                   "here", "where", "while", "after", "before", "until", "once", "both", "every", "first", "second",
                   "never", "only", "not", "cannot", "hidden", "hide", "without", "unless", "should", "shouldn"]
COVER_DEFAULT = (r"full-height|full-screen|full screen|whole screen|over the whole|covers? (?:the|most of the)|"
                 r"\boverlay\b|\bsheet\b")
TIMED_DEFAULT = (r"\btoasts?\b|\bfor \d+(?:\.\d+)? ?(?:s|sec|seconds)\b|\bseconds\b|\btimer\b|\bflash(?:es)?\b|"
                 r"\bpop-?ups?\b|\b\w+_seconds\b")
ANSWERED_DEFAULT = (r"\b(?:waits?|queued?|draws? (?:above|over|on top))\b[^.]*\b(?:close|closes|closed|sheet|overlay|"
                    r"panel)")
GROWS = re.compile(r"\b(?:widens?|widened|grows?|grew|shrinks?|narrows?|faster|slower|wider|narrower|larger|smaller|bigger|"
                   r"longer|shorter|louder|quieter)\b", re.I)
QUANTITY = re.compile(r"`[^`]+`|\d")


def settings():
    """The configured word lists, compiled."""
    return {"views": dict(project.get("spec_lint.views", {})),
            "generic": set(GENERIC_DEFAULT) | set(project.get("spec_lint.generic", [])),
            "cover": re.compile(project.get("spec_lint.cover") or COVER_DEFAULT, re.I),   # null = the default
            "timed": re.compile(project.get("spec_lint.timed") or TIMED_DEFAULT, re.I),
            "answered": re.compile(project.get("spec_lint.answered") or ANSWERED_DEFAULT, re.I)}


# ---------------------------------------------------------------------------------------------- spec parsing
def words(text):
    """Distinct content words, crudely stemmed (frames -> frame), for keyword matching."""
    out = set()
    for w in re.findall(r"[a-z]{3,}", text.lower()):
        if w in STOP:
            continue
        out.add(w[:-1] if w.endswith("s") and not w.endswith("ss") and len(w) > 4 else w)
    return out


def backticked(text):
    return re.findall(r"`([^`]+)`", text)


def is_ident(tok):
    """A name a spec quotes in backticks: CamelCase or snake_case."""
    return re.fullmatch(r"[A-Z][a-z0-9]+(?:[A-Z][A-Za-z0-9]*)+|[a-z][a-z0-9]*(?:_[a-z0-9]+)+", tok) is not None


def item_numbers(text):
    """Item numbers named in a line: "Item 2", "items 1 and 3", "Items 3-5", "Item 3: ... Item 4: ..."."""
    nums = []
    for m in re.finditer(r"\bitems?\s+(\d+(?:\s*(?:,|and|&|–|-|to)\s*\d+)*)", text, re.I):
        nums += [int(n) for n in re.findall(r"\d+", m.group(1))]
        for a, b in re.findall(r"(\d+)\s*(?:–|-|to)\s*(\d+)", m.group(1)):   # a range: "Items 3-5"
            nums += list(range(int(a), int(b) + 1))
    return sorted(set(nums))


def section(text, title):
    m = re.search(rf"^## {re.escape(title)}\b.*?$(.*?)(?=^## |\Z)", text, re.M | re.S)
    return m.group(1) if m else ""


def parse_changes(body):
    """[(number, title, text)] of the numbered Changes."""
    changes, cur = [], None
    for line in body.splitlines():
        m = re.match(r"^(\d+)\.\s+\*\*(.+?)\*\*(.*)$", line)
        if m:
            cur = [int(m.group(1)), m.group(2).strip(), line]
            changes.append(cur)
        elif re.match(r"^\S", line):
            cur = None
        elif cur is not None and line.strip():
            cur[2] += "\n" + line
    return [tuple(c) for c in changes]


def parse_contract(body):
    """{owner: [(kind, line)]}: kind "head" for the owner's header text and plain lines, "line" for its bullets."""
    owners = project.get("spec.owners", [])
    blocks, owner = {}, None
    for line in body.splitlines():
        m = re.match(r"^- \*\*(\w+)\b", line)
        if m:
            owner = m.group(1) if (not owners or m.group(1) in owners) else None
            if owner:
                blocks.setdefault(owner, [])
                head = re.sub(r"^- \*\*\w+[^*]*\*\*:?,?\s*", "", line).strip()
                blocks[owner].append(("head", head))   # an empty head still resets the item context
            continue
        if owner is None or not line.strip():
            continue
        s = line.strip()
        blocks[owner].append(("line", s[2:]) if s.startswith("- ") else ("head", s))
    return blocks


def match_items(text, changes):
    """Items a line belongs to: named ones, else the change(s) sharing the most content words (all on 0 or a tie)."""
    numbers = [n for n, _, _ in changes]
    named = [n for n in item_numbers(text) if n in numbers]
    if named:
        return named
    w = words(text)
    scores = {n: len(w & words(t)) for n, _, t in changes}
    best = max(scores.values(), default=0)
    top = [n for n, s in scores.items() if s == best]
    return top if best else numbers


def read(spec_path):
    text = Path(spec_path).read_text(encoding="utf-8")
    return parse_changes(section(text, "Changes")), parse_contract(section(text, "Contract"))


# ---------------------------------------------------------------------------------------------- checks
def stem(w):
    for suf in ("ing", "ed", "es", "s"):
        if w.endswith(suf) and len(w) - len(suf) >= 4:
            return w[: -len(suf)]
    return w


def subjects(text, st=None):
    """Stemmed content words and quoted identifiers, minus the view phrases and generic words."""
    st = st or settings()
    t = text
    for pat in st["views"].values():
        t = re.sub(pat, " ", t, flags=re.I)
    out = {stem(w) for w in words(t) if w not in st["generic"] and len(w) >= 4}
    return out | {n.lower() for n in backticked(text) if is_ident(n)}


def views(text, st=None):
    return {v for v, pat in (st or settings())["views"].items() if re.search(pat, text, re.I)}


def sentences(text):
    text = re.sub(r"\s+", " ", text)
    return [s.strip() for s in re.split(r"(?<=[.;:])\s+(?=[A-Z`(])", text) if s.strip()]


def item_sentences(spec_path):
    """[(item, where, sentence)] from the Changes and every contract line."""
    changes, contract = read(spec_path)
    out = [(n, "Changes", s) for n, _, body in changes for s in sentences(body)]
    numbers = {n for n, _, _ in changes}
    for owner, lines in contract.items():
        context = None
        for kind, line in lines:
            named = [n for n in item_numbers(line) if n in numbers]
            if kind == "head":
                context = named or None
            for n in (named or context or []):
                out += [(n, f"Contract/{owner}", s) for s in sentences(line)]
    return out


def clauses(sentence):
    return [c.strip() for c in re.split(r"[,;:()]|\s-\s|\.\s|\*\*", sentence) if c.strip()]


def review(spec_path, only=None):
    """Pairs (restricting, asserting, view, shared words) across different items, one per item pair and view.
    The restriction is tight: its word, the view and the subject sit in one clause. The assertion is the whole
    sentence: it names that view and that subject, with no restricting word."""
    st = settings()
    if not st["views"]:
        return []
    sents = item_sentences(spec_path)
    rules = [(s, c) for s in sents for c in clauses(s[2]) if RESTRICT.search(c) and views(c, st) and subjects(c, st)]
    pairs, seen = [], set()
    for a, clause in rules:
        for b in sents:
            if a[0] == b[0] or RESTRICT.search(b[2]):
                continue
            if only is not None and only not in (a[0], b[0]):
                continue
            common_views = views(clause, st) & views(b[2], st)
            shared = subjects(clause, st) & subjects(b[2], st)
            key = (a[0], b[0], tuple(sorted(common_views)))
            if common_views and shared and key not in seen:
                seen.add(key)
                pairs.append(((a[0], a[1], clause), b, sorted(common_views), sorted(shared)))
    return pairs


def cover_pairs(spec_path, only=None):
    """[(cover item, cover sentence, timed item, timed sentence)]: one per item pair, from the Changes only."""
    st = settings()
    changes, _ = read(spec_path)
    sents = [(n, s) for n, _, body in changes for s in sentences(body)]
    answered = {n for n, _, body in changes if st["answered"].search(body)}   # the timed item already says what it does
    covers = [(n, s) for n, s in sents if st["cover"].search(s)]
    timed = [(n, s) for n, s in sents if st["timed"].search(s) and n not in answered]
    pairs, seen = [], set()
    for cn, cs in covers:
        for tn, ts in timed:
            if cn == tn or (cn, tn) in seen or (only is not None and only not in (cn, tn)):
                continue
            seen.add((cn, tn))
            pairs.append((cn, cs, tn, ts))
    return pairs


def check_lines(spec_path):
    """(fails, warns) on the test owner's contract lines."""
    changes, contract = read(spec_path)
    numbers = {n for n, _, _ in changes}
    owner = project.get("spec.test_owner", "Tests")
    fails, warns, context = [], [], None
    for kind, line in contract.get(owner, []):
        named = [n for n in item_numbers(line) if n in numbers]
        if kind == "head":
            context = named or None
            continue
        if re.search(r"\bmutations?\b", line, re.I):
            continue
        label = f"`{line[:30]}`"
        if len(named) > 1:
            fails.append(f"{label} names items {', '.join(map(str, named))}: keep one item per line: {line[:90]}")
        elif not named and not context:
            tied = match_items(line, changes)
            if len(tied) > 1:
                warns.append(f"{label} ties on keywords between items {tied}: name its item: {line[:90]}")
    return fails, warns


def vague_changes(spec_path, only=None):
    """Changes sentences that say a size, speed or area changes but name no quantity (a `key`, a node or a number)."""
    changes, _ = read(spec_path)
    # the item's own "N. **Title**" lead is not a quantity: without this strip the "1." of every first line counted as a number
    return [f"item {n} says something changes size or speed but names no quantity (a `key`, node or number) for its test: {s[:110]}"
            for n, _, body in changes if only is None or n == only
            for s in sentences(re.sub(r"^\d+\.\s+\*\*.+?\*\*\s*", "", body)) if GROWS.search(s) and not QUANTITY.search(s)]


def lint(spec_path, only=None, out=print):
    """Print the findings; return the number of FAILs."""
    fails, warns = check_lines(spec_path)
    warns = warns + vague_changes(spec_path, only)
    name = Path(spec_path).name
    for f in fails:
        out(f"FAIL   {name}: {f}")
    for w in warns:
        out(f"WARN   {name}: {w}")
    pairs = review(spec_path, only)
    for a, b, vs, shared in pairs:
        out(f"REVIEW {name}: item {a[0]} restricts, item {b[0]} asserts, on {', '.join(vs)} ({', '.join(shared)})")
        out(f"         {a[0]} [{a[1]}] {a[2][:160]}")
        out(f"         {b[0]} [{b[1]}] {b[2][:160]}")
    covers = cover_pairs(spec_path, only)
    for cn, cs, tn, ts in covers:
        out(f"REVIEW {name}: item {cn} covers the screen, item {tn} shows something timed: is it still seen while the cover is up?")
        out(f"         {cn} {cs[:160]}")
        out(f"         {tn} {ts[:160]}")
    if not (fails or warns):
        out(f"spec_lint {name}: no FAIL or WARN" + ("" if not (pairs or covers) else "; read the REVIEW pairs"))
    return len(fails)


def staged():
    glob = f"{project.get('spec.dir', 'specs')}/*.md"
    res = subprocess.run(["git", "diff", "--cached", "--name-only", "--diff-filter=AM", "--", glob],
                         capture_output=True, text=True, cwd=project.ROOT)
    skip = project.get("spec_lint.exclude", "handoff")
    return [project.ROOT / p for p in res.stdout.split() if p.endswith(".md") and skip not in p]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("spec", nargs="?")
    ap.add_argument("--item", type=int, help="only REVIEW pairs touching this item")
    ap.add_argument("--staged", action="store_true", help="lint the specs staged for commit; REVIEW pairs not shown")
    a = ap.parse_args(argv)
    if a.staged:
        quiet = lambda line: None if line.startswith(("REVIEW", "  ", "spec_lint")) else print(line)
        return 1 if sum(lint(p, out=quiet) for p in staged()) else 0
    if not a.spec:
        ap.error("give a spec path, or --staged")
    return 1 if lint(a.spec, a.item) else 0


if __name__ == "__main__":
    sys.exit(main())
