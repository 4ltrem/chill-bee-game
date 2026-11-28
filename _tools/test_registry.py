#!/usr/bin/env python3
"""Registration check (L59): every test function is in run_tests.gd's list, and every listed name has a function.

    python -I _tools/test_registry.py

Follows run_tests.gd's `extends` chain (line 4 onward) to collect its test files, then compares every
`func t_` in them (matched at line start only) with the quoted names in the `tests` array of `_run()`
(not X1_TESTS or FIXED_FPS_TESTS; fixed_fps_tests() reads the latter). `t_probe_` functions are run only by name with CB_ONLY, so they are never reported.
Files under game/tests/retired/ and files with no `t_` function are skipped. Exit 1 when a name is
unlisted or missing. S1 imports registered_tests() and defined_tests(). Standard library only.
"""
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
GAME = REPO / "game"
RUNNER = GAME / "tests" / "run_tests.gd"

EXTENDS = re.compile(r'^extends\s+"res://([^"]+)"', re.M)
FUNC = re.compile(r"^func\s+(t_\w+)\s*\(", re.M)
LIST_START = re.compile(r"^\s*var\s+tests\s*:\s*Array\[String\]\s*=\s*\[", re.M)
QUOTED = re.compile(r'"([^"\\]*)"')
PROBE = "t_probe_"


def _read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def chain_files(runner: Path = RUNNER, game: Path = GAME) -> list[Path]:
    """The files run_tests.gd extends, nearest first (run_tests.gd itself included), following res:// paths."""
    files, seen, path = [], set(), runner
    while path is not None and path.exists() and path.resolve() not in seen:
        seen.add(path.resolve())
        files.append(path)
        m = EXTENDS.search(_read(path))
        path = game / m.group(1) if m else None
    return files


def _counted(path: Path, game: Path) -> bool:
    rel = path.resolve().relative_to(game.resolve()).as_posix() if path.resolve().is_relative_to(game.resolve()) else ""
    return not rel.startswith("tests/retired/")


def defined_tests(runner: Path = RUNNER, game: Path = GAME) -> dict[str, Path]:
    """Every `func t_` (line start) in the chained files, except t_probe_ names: {name: file}."""
    found: dict[str, Path] = {}
    for path in chain_files(runner, game):
        if not _counted(path, game):
            continue
        for name in FUNC.findall(_read(path)):
            if not name.startswith(PROBE):
                found.setdefault(name, path)
    return found


def registered_tests(runner: Path = RUNNER) -> list[str]:
    """The quoted names in run_tests.gd's `tests` array, in order (comments stripped; X1_TESTS not read)."""
    text = _read(runner)
    m = LIST_START.search(text)
    if not m:
        raise ValueError(f"{runner}: no `var tests: Array[String] = [` list")
    names: list[str] = []
    for line in text[m.end():].splitlines():
        code = line.split("#", 1)[0]
        end = code.find("]")
        names += [n for n in QUOTED.findall(code if end < 0 else code[:end]) if n]
        if end >= 0:
            break
    else:
        raise ValueError(f"{runner}: the tests list never closes")
    return names


def const_names(text: str, const: str) -> list[str]:
    """Pure: the quoted names in a `const <const> ... = [ ... ]` list, one line or several (comments stripped); [] if absent."""
    m = re.search(r"^const\s+" + re.escape(const) + r"\b[^=\n]*=\s*\[", text, re.M)
    names: list[str] = []
    for line in (text[m.end():].splitlines() if m else []):
        code = line.split("#", 1)[0]
        end = code.find("]")
        names += [n for n in QUOTED.findall(code if end < 0 else code[:end]) if n]
        if end >= 0:
            break
    return names


def fixed_fps_tests(runner: Path = RUNNER) -> list[str]:
    """The names in run_tests.gd's FIXED_FPS_TESTS (per-frame samplers; G3 runs them under --fixed-fps 60); [] if absent."""
    return const_names(_read(runner), "FIXED_FPS_TESTS") if runner.exists() else []


def check(runner: Path = RUNNER, game: Path = GAME) -> tuple[list[str], list[str]]:
    """(unlisted, missing): functions not in the list, and listed names with no function."""
    defined = defined_tests(runner, game)
    listed = registered_tests(runner)
    listed_set = set(listed)
    unlisted = sorted(n for n in defined if n not in listed_set)
    missing = [n for n in dict.fromkeys(listed) if n not in defined and not n.startswith(PROBE)]
    return unlisted, missing


def main(argv: list[str]) -> int:
    unlisted, missing = check()
    defined = defined_tests()
    for name in unlisted:
        print(f"UNREGISTERED {name}  ({defined[name].relative_to(REPO).as_posix()}): add it to run_tests.gd's tests list")
    for name in missing:
        print(f"MISSING {name}: listed in run_tests.gd but no `func {name}` in the extends chain")
    if unlisted or missing:
        print(f"test_registry: {len(unlisted)} unregistered, {len(missing)} missing (L59)", file=sys.stderr)
        return 1
    print(f"test_registry: OK, {len(registered_tests())} registered tests match {len(defined)} functions")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
