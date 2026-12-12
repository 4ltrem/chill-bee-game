"""GDScript lint for the Godot 4.2.1 crash patterns (learnings L71, L73).
Godot 4.2.1: recheck these rules after the 4.7.2 upgrade.

FAIL on, per line (comments and string contents ignored):
  (a) a func signature with a Dictionary default argument  (`func f(d: Dictionary = {})`)
  (b) `.merged(`
  (c) `as Array[` applied to a Dictionary index  (`d["k"] as Array[int]`)
  (d) `[] as Array[` inside a Dictionary literal  (`{"k": [] as Array[int]}`)
Variable and const Dictionary literals, and `[..] as Array[Rect2]` on a plain array, are legal.
Run: python -I _tools/gd_lint.py [files]   (no files: game/scripts/*.gd). Exit 1 on any finding.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

FUNC_DICT_DEFAULT = re.compile(r'^\s*(static\s+)?func\b.*\(.*:\s*Dictionary\s*=\s*\{')
MERGED = re.compile(r'\.merged\(')
INDEX_AS_ARRAY = re.compile(r'\w+\["[^"]+"\]\s*as\s+Array\[')
EMPTY_AS_ARRAY_IN_DICT = re.compile(r'\[\]\s*as\s+Array\[')


def clean(line: str) -> str:
    """Blank string contents (keeping the quotes) and drop a `#` tail outside strings."""
    out = []
    in_str = False
    esc = False
    for ch in line:
        if in_str:
            if esc:
                esc = False
                out.append(" ")
            elif ch == "\\":
                esc = True
                out.append(" ")
            elif ch == '"':
                in_str = False
                out.append(ch)
            else:
                out.append(" ")
        elif ch == '"':
            in_str = True
            out.append(ch)
        elif ch == "#":
            break
        else:
            out.append(ch)
    return "".join(out)


def _index_as_array(raw: str) -> bool:
    # strings are blanked in clean(); match the index key on the raw line instead, after dropping comments
    return bool(INDEX_AS_ARRAY.search(raw))


def lint_text(text: str) -> list[tuple[int, str]]:
    findings: list[tuple[int, str]] = []
    depth = 0   # open `{` count, to know when `[] as Array[` sits in a Dictionary literal
    for n, raw in enumerate(text.splitlines(), 1):
        line = clean(raw)
        code_raw = _strip_tail(raw)
        if FUNC_DICT_DEFAULT.search(line):
            findings.append((n, "a: Dictionary default argument in a func signature (L71)"))
        if MERGED.search(line):
            findings.append((n, "b: .merged( crashes Godot 4.2.1 (L71)"))
        if _index_as_array(code_raw):
            findings.append((n, 'c: `d["k"] as Array[...]` on a Dictionary index (L73)'))
        if EMPTY_AS_ARRAY_IN_DICT.search(line) and (depth > 0 or line.count("{") > line.count("}")
                                                    or re.search(r'\{[^}]*\[\]\s*as\s+Array\[', line)):
            findings.append((n, "d: `[] as Array[...]` inside a Dictionary literal (L73)"))
        depth = max(0, depth + line.count("{") - line.count("}"))
    return findings


def _strip_tail(raw: str) -> str:
    """Raw line without a `#` tail outside strings (strings kept)."""
    in_str = False
    esc = False
    for i, ch in enumerate(raw):
        if esc:
            esc = False
        elif ch == "\\":
            esc = in_str
        elif ch == '"':
            in_str = not in_str
        elif ch == "#" and not in_str:
            return raw[:i]
    return raw


def main(argv: list[str]) -> int:
    files = [Path(a) for a in argv] or sorted((ROOT / "game" / "scripts").glob("*.gd"))
    bad = 0
    for p in files:
        if not p.is_file():
            print(f"FAIL {p}: not a file")
            bad += 1
            continue
        for n, msg in lint_text(p.read_text(encoding="utf-8")):
            print(f"FAIL {p}:{n}: {msg}")
            bad += 1
    if not bad:
        print(f"gd_lint: OK ({len(files)} files)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
