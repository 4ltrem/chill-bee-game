#!/usr/bin/env python3
"""Prove the tests catch real breakage: apply named code mutations to a copy of the project and run the tests.

    python -I _tools/mutate.py [NAME ...] [--since GIT_REF] [--file tests/mutations.json] [--suite NAME] [--root DIR]
                               [--tests a,b] [--budget SECONDS] [--timeout SECONDS]

A test that never fails proves nothing (04-learnings A: tests that lie). Instead of hand-made "broken copies", the
mutations live in one file, the test author's (`tests.mutations_file`, default tests/mutations.json):

    [{"name": "pop starts at 1.0", "file": "src/widget.py",
      "find": "scale = 1.3", "replace": "scale = 1.0",
      "expect": ["test_pop_scale"], "suite": "unit"}]

`find` must occur exactly once in `file` (relative to the copied root). The root (`tests.copy_root`, default ".") is
copied once to a temp folder (minus `tests.copy_ignore`); each mutation is applied, the test command is run there and
the file is restored. A mutation is CAUGHT when every test in `expect` fails (or, with `expect` empty, when anything
fails). With `expect` and a configured `tests.only_env` (or an `{only}` placeholder in the command) only those tests
run, alone: minutes saved per mutation. Each run logs to its own file. Exit 0 only when every mutation that ran was
caught. A baseline run first finds expected tests that already fail unmutated: catching a mutation with one of those,
or by a crash instead of an assertion, proves nothing (BROKEN).

The test runner is configuration, not code (`tests.run`, a command list with placeholders {root} {suite} {only}); a
failing test is a line matching `tests.fail_line_regex` (default `^\\s*(?:FAIL|FAILED)\\s+(\\S+)`, group 1 = the test
name) in the command's output. `tests.crash_marker` (default "script error") in a failing test's line marks a crash.
Other settings: tests.timeout_s (900), tests.default_suite ("unit"), tests.only_env (null), tests.copy_siblings ([]).

--since REF runs only the mutations that are new or changed since that commit (a checkpoint proves its new tests, not
all of them again). --tests a,b keeps only the entries whose `expect` names one of those tests (an entry with no
`expect` runs its whole suite, so --tests drops it). --budget SECONDS (counted from after the copy and the baseline)
is checked before each mutation; the first mutation of a call always starts, so every retry makes progress; the ones
not started print `SKIPPED (budget)`. SKIPPED is neither CAUGHT nor MISSED: it alone never makes the exit code
non-zero, and the summary line counts it apart: `mutate: C of R caught, S SKIPPED (budget)` (R = mutations run).
Temp copies left by killed runs (older than 6 h) are removed at the start. Standard library only.
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)  # -I leaves the script's folder off sys.path
import agent_runner  # noqa: E402  (expand: the placeholder filler)
import project  # noqa: E402

try:  # the optional live feed
    import live  # noqa: E402
except Exception:
    live = None

PREFIX = "mutate-"
IGNORE_DEFAULT = [".git", "node_modules", "__pycache__", "_runs", "reports", "builds", "build", "dist", ".venv"]
FAIL_LINE_DEFAULT = r"^\s*(?:FAIL|FAILED)\s+(\S+)"


def repo():
    return str(project.ROOT)


def failed_tests(result):
    """The names of the tests a suite result says failed (group 1 of `tests.fail_line_regex` on each fail line)."""
    rx = re.compile(project.get("tests.fail_line_regex", FAIL_LINE_DEFAULT))
    names = set()
    for line in result["fails"]:
        m = rx.search(line)
        if m:
            names.add(m.group(1))
    return names


def verdict(mutation, result, red_before=frozenset()):
    """Pure: CAUGHT / MISSED / BROKEN for one mutation's suite result.
    red_before: tests already failing on the unmutated copy; a catch by one of them, or by a crash, proves nothing."""
    if result["status"] == "TIMEOUT":
        return "BROKEN", "suite timed out"
    rx = re.compile(project.get("tests.fail_line_regex", FAIL_LINE_DEFAULT))
    marker = project.get("tests.crash_marker", "script error")
    failed = failed_tests(result)
    expect = mutation.get("expect") or []
    stale = [t for t in expect if t in red_before]
    if stale:
        return "BROKEN", f"already failing without the mutation: {', '.join(stale)}"

    def crashed(t):
        lines = [l for l in result["fails"] if (m := rx.search(l)) and m.group(1) == t]
        return bool(lines) and all(marker in l for l in lines)
    broke = [t for t in expect if t in failed and crashed(t)]
    if broke:
        return "BROKEN", f"stopped by a crash, not an assertion: {', '.join(broke)}; make the mutation a valid change"
    if expect:
        missing = [t for t in expect if t not in failed]
        return ("CAUGHT", f"failed: {', '.join(expect)}") if not missing else ("MISSED", f"still passing: {', '.join(missing)}")
    return ("CAUGHT", f"{len(failed)} tests failed") if result["status"] == "FAIL" else ("MISSED", "every test passed")


def only_names(mutation, suite):
    """Pure: the test names a mutation's run is narrowed to ([] = the whole suite)."""
    expect = mutation.get("expect") or []
    return expect if expect and suite == project.get("tests.default_suite", "unit") else []


def mutation_env(mutation, suite):
    """Pure: extra env for the suite run, or None. With `tests.only_env` set, a default-suite mutation with `expect`
    runs only those tests."""
    var, only = project.get("tests.only_env"), only_names(mutation, suite)
    return {var: ",".join(only)} if var and only else None


def changed_since(mutations, old):
    """Pure: the mutations that are new, or whose entry differs, compared with the list `old`."""
    before = {m.get("name"): m for m in old}
    return [m for m in mutations if before.get(m.get("name")) != m]


def filter_tests(mutations, tests):
    """Pure: the mutations whose `expect` names one of the comma-separated `tests`; no `expect` = dropped."""
    names = {t.strip() for t in tests.split(",") if t.strip()}
    return [m for m in mutations if names & set(m.get("expect") or [])]


def old_mutations(ref, path):
    """The mutations file as it was at git commit `ref` ([] when the file did not exist there)."""
    rel = os.path.relpath(os.path.abspath(path), repo()).replace(os.sep, "/")
    out = subprocess.run(["git", "-C", repo(), "show", f"{ref}:{rel}"], capture_output=True, text=True, encoding="utf-8")
    return json.loads(out.stdout) if out.returncode == 0 else []


def sweep_stale(hours=6):
    """Remove mutate-* temp copies left by killed runs (older than `hours`)."""
    base = tempfile.gettempdir()
    for name in os.listdir(base):
        p = os.path.join(base, name)
        if name.startswith(PREFIX) and os.path.isdir(p) and time.time() - os.path.getmtime(p) > hours * 3600:
            shutil.rmtree(p, ignore_errors=True)


def run_suite(suite, copy, logdir, timeout, env=None, log_name="", only=()):
    """Run the configured test command in the copy: {status: PASS|FAIL|TIMEOUT, fails: [fail lines], log: path}.
    The command (`tests.run`) holds {root} {suite} {only}; `only` is the comma-joined test names ('' = all)."""
    template = project.get("tests.run")
    if not template:
        raise SystemExit("mutate: no test command; set `tests.run` in _tools/project.json "
                         "(a list, e.g. [\"python\", \"-m\", \"pytest\", \"-q\"])")
    argv = agent_runner.expand(list(template), {"root": copy, "suite": suite, "only": ",".join(only)})
    argv = [sys.executable if a == "python" else a for a in argv]
    log = os.path.join(logdir, (log_name or suite) + ".log")
    try:
        # no bytecode cache: a mutation that keeps the file's size and lands in the same second as the baseline run
        # would otherwise be served the baseline's stale .pyc and "pass" (found while testing this script)
        res = subprocess.run(argv, cwd=copy, env={**os.environ, "PYTHONDONTWRITEBYTECODE": "1", **(env or {})},
                             capture_output=True, text=True,
                             encoding="utf-8", errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired:
        return {"status": "TIMEOUT", "fails": [], "log": log}
    except OSError as e:
        raise SystemExit(f"mutate: could not run the test command: {e}")
    text = (res.stdout or "") + (res.stderr or "")
    with open(log, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)
    rx = re.compile(project.get("tests.fail_line_regex", FAIL_LINE_DEFAULT))
    fails = [l.strip() for l in text.splitlines() if rx.search(l)]
    return {"status": "FAIL" if fails or res.returncode else "PASS", "fails": fails, "log": log}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("names", nargs="*", help="run only these mutations (default: all)")
    ap.add_argument("--since", help="run only mutations new or changed since this git commit")
    ap.add_argument("--file", default=os.path.join(repo(), project.get("tests.mutations_file", "tests/mutations.json")))
    ap.add_argument("--suite", default=None, help="override every mutation's suite")
    ap.add_argument("--root", default=os.path.join(repo(), project.get("tests.copy_root", ".")))
    ap.add_argument("--timeout", type=int, default=int(project.get("tests.timeout_s", 900)))
    ap.add_argument("--tests", help="comma-separated test names: keep only mutations whose `expect` names one")
    ap.add_argument("--budget", type=float, help="seconds, counted from after the copy and baseline; mutations not started by "
                    "then are SKIPPED (budget); the first mutation always starts")
    args = ap.parse_args(argv)
    with open(args.file, encoding="utf-8") as fh:
        mutations = json.load(fh)
    if args.names:
        mutations = [m for m in mutations if m["name"] in args.names]
    if args.since:
        mutations = changed_since(mutations, old_mutations(args.since, args.file))
    if args.tests is not None:
        mutations = filter_tests(mutations, args.tests)
    sweep_stale()
    if not mutations:
        print("mutate: no mutations to run")
        return 1
    default_suite = project.get("tests.default_suite", "unit")
    tmp = tempfile.mkdtemp(prefix=PREFIX)
    root = os.path.abspath(args.root)
    copy = os.path.join(tmp, os.path.basename(root) or "root")
    ignore = shutil.ignore_patterns(*project.get("tests.copy_ignore", IGNORE_DEFAULT))
    shutil.copytree(root, copy, ignore=ignore)
    for sibling in project.get("tests.copy_siblings", []):   # tests that reach outside the copied folder need these beside it
        src = os.path.join(os.path.dirname(root), sibling)
        if os.path.isdir(src):
            shutil.copytree(src, os.path.join(tmp, sibling), ignore=shutil.ignore_patterns("__pycache__"))
    logdir = os.path.join(tmp, "_logs")
    os.makedirs(logdir, exist_ok=True)
    rows, all_caught = [], True
    try:
        expected = sorted({t for m in mutations if (args.suite or m.get("suite", default_suite)) == default_suite
                           for t in m.get("expect") or []})
        red_before = set()
        if expected:   # the baseline: an expected test that fails unmutated catches every mutation for free
            base = run_suite(default_suite, copy, logdir, args.timeout, env=mutation_env({"expect": expected}, default_suite),
                             log_name=f"{default_suite}-0-baseline", only=expected)
            red_before = failed_tests(base) if base["status"] != "TIMEOUT" else set(expected)
            print(f"mutate baseline: {len(expected)} expected tests, {len(red_before)} already failing",
                  file=sys.stderr, flush=True)
        run_start, ran = time.time(), 0   # the budget counts from here: after the copy and the baseline
        for i, m in enumerate(mutations, 1):
            if args.budget is not None and ran and time.time() - run_start >= args.budget:
                rows.append((m["name"], "SKIPPED", "budget"))
                continue
            path = os.path.join(copy, m["file"])
            with open(path, encoding="utf-8", newline="") as fh:
                original = fh.read()
            count = original.count(m["find"])
            if count != 1:
                rows.append((m["name"], "BROKEN", f"`find` occurs {count} times in {m['file']}"))
                all_caught = False
                continue
            with open(path, "w", encoding="utf-8", newline="") as fh:
                fh.write(original.replace(m["find"], m["replace"]))
            suite = args.suite or m.get("suite", default_suite)
            slug = re.sub(r"[^a-z0-9]+", "-", m["name"].lower()).strip("-")[:40]
            started, ran = time.time(), ran + 1   # the first started mutation always runs, whatever the budget
            try:
                result = run_suite(suite, copy, logdir, args.timeout, env=mutation_env(m, suite),
                                   log_name=f"{suite}-{i}-{slug}", only=only_names(m, suite))
            finally:
                with open(path, "w", encoding="utf-8", newline="") as fh:
                    fh.write(original)
            v, why = verdict(m, result, red_before if suite == default_suite else frozenset())
            if live is not None:
                try:
                    live.event("note", "mutate", f"{i}/{len(mutations)} {m['name']}: {v}")
                except Exception:
                    pass
            print(f"mutate {i}/{len(mutations)}: {m['name']} ... {v} in {int(time.time() - started)}s", file=sys.stderr, flush=True)
            all_caught = all_caught and v == "CAUGHT"
            rows.append((m["name"], v, why))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    for name, v, why in rows:
        print(f"SKIPPED (budget) {name}" if v == "SKIPPED" else f"{v:7} {name}: {why}")
    skipped = sum(1 for r in rows if r[1] == "SKIPPED")
    print(f"mutate: {sum(1 for r in rows if r[1] == 'CAUGHT')} of {len(rows) - skipped} caught, "
          f"{skipped} SKIPPED (budget)")
    return 0 if all_caught else 1


if __name__ == "__main__":
    sys.exit(main())
