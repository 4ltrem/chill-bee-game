"""Label gate (plan-workflow-fixes T1, criterion 1): exit 1 and name the key when
(a) game/translations/journal.csv differs from what journal_csv.py generates, or
(b) a literal tr("key") / TranslationServer.translate("key") in game/scripts/*.gd, a string value of a
    *_KEYS Dictionary const, or a scene Label `text` that is a snake_case key, has no row in the CSV.
Dynamic keys (tr(KEYS[id]), "shop_desc_" + id, "%s" formats) are skipped. Run: python -I _tools/label_check.py
Standard library only. Nothing is written: the expected CSV is built in memory from journal_csv.
"""
import csv
import io
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))

TR_RE = re.compile(r'(?:\btr|TranslationServer\.translate)\(\s*"([^"\\]*)"\s*[,)]')
KEYS_DICT_RE = re.compile(r'^\s*(?:static\s+)?(?:const|var)\s+(?!OFFSET_)\w*KEYS\w*\s*(?::\s*Dictionary)?\s*=\s*\{', re.M)


def keys_dict_bodies(code: str) -> list[str]:
    """Text between the braces of each `*_KEYS` Dictionary literal (balanced, strings respected)."""
    bodies = []
    for m in KEYS_DICT_RE.finditer(code):
        depth, in_str, i = 1, False, m.end()
        while i < len(code) and depth:
            ch = code[i]
            if in_str:
                if ch == "\\":
                    i += 1
                elif ch == '"':
                    in_str = False
            elif ch == '"':
                in_str = True
            elif ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
            i += 1
        bodies.append(code[m.end():i])
    return bodies
DICT_VALUE_RE = re.compile(r':\s*"([^"\\]*)"')
KEY_SHAPE = re.compile(r'^[a-z][a-z0-9]*(_[a-z0-9]+)+$')
SCENE_TEXT_RE = re.compile(r'^text = "([^"\\]*)"\s*$', re.M)


def expected_csv_text() -> str:
    """What `journal_csv.main()` would write, built in memory with its own functions.
    (Deferred: a `build_csv() -> str` in journal_csv.py would replace this copy of main().)"""
    import journal_csv as jc
    lines = jc.SOURCE.read_text(encoding="utf-8").splitlines()
    buf = io.StringIO()
    w = csv.writer(buf, lineterminator="\n")
    w.writerow(["keys", "en", "fr"])
    for eid, (en_p, fr_p) in jc.ENTRIES.items():
        en_t, en_b = jc.entry(lines, en_p)
        fr_t, fr_b = jc.entry(lines, fr_p)
        w.writerow([f"JOURNAL_{eid}_TITLE", en_t, fr_t])
        w.writerow([f"JOURNAL_{eid}_BODY", en_b, fr_b])
    for row in jc.ui_rows():
        w.writerow(row)
    return buf.getvalue()


def strip_comment(line: str) -> str:
    """Drop a `#` tail that is outside a string."""
    in_str = False
    esc = False
    for i, ch in enumerate(line):
        if esc:
            esc = False
        elif ch == "\\":
            esc = in_str
        elif ch == '"':
            in_str = not in_str
        elif ch == "#" and not in_str:
            return line[:i]
    return line


def csv_keys(text: str) -> list[str]:
    return [r[0] for r in csv.reader(io.StringIO(text)) if r][1:]


def script_keys(path: Path) -> list[str]:
    code = "\n".join(strip_comment(ln) for ln in path.read_text(encoding="utf-8").splitlines())
    keys = [k for k in TR_RE.findall(code) if k and "%" not in k]
    for block in keys_dict_bodies(code):
        keys += [v for v in DICT_VALUE_RE.findall(block) if v and "%" not in v]
    return keys


def scene_keys(path: Path) -> list[str]:
    return [t for t in SCENE_TEXT_RE.findall(path.read_text(encoding="utf-8")) if KEY_SHAPE.match(t)]


def check(csv_path: Path, expected: str, scripts_dir: Path, scenes_dir: Path) -> list[str]:
    problems: list[str] = []
    actual = csv_path.read_text(encoding="utf-8") if csv_path.exists() else ""
    if actual != expected:
        exp, act = csv_keys(expected), csv_keys(actual)
        diff = sorted(set(exp) ^ set(act)) or ["(same keys, different text)"]
        problems.append(f"csv-differs: {csv_path.name} does not match journal_csv.py output; keys: {', '.join(diff)}; "
                        "add the row to content/ui-labels.md (EN table, FR table, CSV block), run `python -I _tools/journal_csv.py`, never edit journal.csv")
    have = set(csv_keys(expected))
    seen: set[tuple[str, str]] = set()
    for p in sorted(scripts_dir.glob("*.gd")):
        for k in script_keys(p):
            if k not in have and (p.name, k) not in seen:
                seen.add((p.name, k))
                problems.append(f"missing-key: {k} (used in {p.name}) has no row in the generated CSV")
    for p in sorted(scenes_dir.rglob("*.tscn")):
        for k in scene_keys(p):
            if k not in have and (p.name, k) not in seen:
                seen.add((p.name, k))
                problems.append(f"missing-key: {k} (scene {p.name}) has no row in the generated CSV")
    return problems


def main() -> int:
    problems = check(ROOT / "game" / "translations" / "journal.csv", expected_csv_text(),
                     ROOT / "game" / "scripts", ROOT / "game" / "scenes")
    for p in problems:
        print("FAIL", p)
    if not problems:
        print("label_check: OK")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
