"""Report what a new upgrade must join (plan-workflow-fixes criterion 4).

Prints (a) every test file and line holding a literal list or dict with 3 or more
ids from Economy.UPGRADE_IDS, (b) rows per Shop tab from shop_ui.gd TAB_OF against
the 5-row budget, (c) the longest EN and FR quick_note_* text that passes today.
Read-only; standard library only. Run: python -I _tools/upgrade_tables.py
"""
import csv
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ROW_BUDGET = 5   # shop_ui.gd:13 ROW_PAD_V comment: the Hive tab's five rows fit 720 x 1280


def _block(text: str, name: str) -> str:
    m = re.search(r"\b" + name + r"\b[^=\n]*=\s*([\[{])", text)
    if not m:
        return ""
    close = "]" if m.group(1) == "[" else "}"
    start, depth, i = m.end() - 1, 0, m.end() - 1
    while i < len(text):
        c = text[i]
        if c == m.group(1):
            depth += 1
        elif c == close:
            depth -= 1
            if depth == 0:
                return text[start:i + 1]
        i += 1
    return text[start:]


def upgrade_ids(root: Path) -> list[str]:
    text = (root / "game" / "scripts" / "economy.gd").read_text(encoding="utf-8")
    m = re.search(r"const UPGRADE_IDS[^=\n]*=\s*\[(.*?)\]", text)
    return re.findall(r'"([^"]+)"', m.group(1)) if m else []


def _code(line: str) -> str:
    """The line with its # comment tail removed (a # inside a string is kept)."""
    out, q = [], False
    for ch in line:
        if ch == '"':
            q = not q
        if ch == "#" and not q:
            break
        out.append(ch)
    return "".join(out)


def id_tables(root: Path, ids: list[str]) -> list[tuple[str, int, int]]:
    """(file, first line, id count) for each literal list or dict holding 3+ ids."""
    idset, hits = set(ids), []
    for path in sorted((root / "game" / "tests").glob("*.gd")):
        lines = path.read_text(encoding="utf-8").splitlines()
        i = 0
        while i < len(lines):
            code = _code(lines[i])
            depth = code.count("[") + code.count("{") - code.count("]") - code.count("}")
            first, chunk, j = i, code, i
            while depth > 0 and j + 1 < len(lines):
                j += 1
                more = _code(lines[j])
                chunk += "\n" + more
                depth += more.count("[") + more.count("{") - more.count("]") - more.count("}")
            if "[" in code or "{" in code:
                found = {s for s in re.findall(r'"([^"]+)"', chunk) if s in idset}
                if len(found) >= 3:
                    hits.append((path.name, first + 1, len(found)))
                    i = j   # one report per literal
            i += 1
    return hits


def tab_rows(root: Path) -> dict[str, int]:
    text = (root / "game" / "scripts" / "shop_ui.gd").read_text(encoding="utf-8")
    tabs = re.findall(r'"([^"]+)"', _block(text, "TAB_IDS"))
    rows = {t: 0 for t in tabs}
    for tab in re.findall(r'"[^"]+"\s*:\s*"([^"]+)"', _block(text, "TAB_OF")):
        rows[tab] = rows.get(tab, 0) + 1
    return rows


def longest_notes(root: Path) -> dict[str, tuple[int, str]]:
    path = root / "game" / "translations" / "journal.csv"
    best = {"en": (0, ""), "fr": (0, "")}
    with path.open(encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            if not (row.get("keys") or "").startswith("quick_note_"):
                continue
            for lang in best:
                n = len(row.get(lang) or "")
                if n > best[lang][0]:
                    best[lang] = (n, row["keys"])
    return best


def report(root: Path) -> list[str]:
    ids = upgrade_ids(root)
    out = [f"Tables a new upgrade must join ({len(ids)} upgrade ids in Economy.UPGRADE_IDS)", "",
           "(a) test literals holding 3+ upgrade ids (add the new id to each):"]
    hits = id_tables(root, ids)
    out += [f"  game/tests/{f}:{ln}  ({n} ids)" for f, ln, n in hits] or ["  none"]
    out += ["", f"(b) Shop rows per tab (budget {ROW_BUDGET}):"]
    for tab, n in tab_rows(root).items():
        out.append(f"  {tab}: {n}/{ROW_BUDGET}" + ("  FULL" if n >= ROW_BUDGET else ""))
    out += ["", "(c) longest quick_note_* text that passes today (note budget, characters):"]
    for lang, (n, key) in longest_notes(root).items():
        out.append(f"  {lang.upper()}: {n}  ({key or 'no quick_note rows'})")
    return out


def main(argv: list[str]) -> int:
    root = Path(argv[1]).resolve() if len(argv) > 1 else ROOT
    try:
        print("\n".join(report(root)))
    except (OSError, KeyError) as e:
        print(f"upgrade_tables: cannot read the tree: {e}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
