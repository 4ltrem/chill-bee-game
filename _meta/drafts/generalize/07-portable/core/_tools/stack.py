#!/usr/bin/env python3
"""The stack adapter of the goal loop: everything `goal_agent.py` needs to know about the project's language,
test runner and file layout, behind a few documented functions.

The default implementation below is driven by `_tools/project.json` (keys `stack.*`, `tests.*`, `goal.checks`,
`goal.locked_values`). A project whose stack the defaults cannot describe replaces a function here and keeps its
signature; `goal_agent.py` calls only these names:

    scan()                         -> evidence dict: keys, names, ignore, groups, results, extra, manual, results_source
    marks()                        -> [(path, line, version or None, goal id, test name)] from `<comment> goal <ID>` lines
    extra_names(text)              -> {kind: [names]}: extra evidence a spec sentence asks for (e.g. debug-panel buttons)
    test_impact(tokens, phrases)   -> [(file, function, suite, [names])]: existing tests that read what a change touches
    change_impact(changes)         -> {"tests", "suites", "uncovered", "widened", "written"} for the files a step changed
    run_tests(names, suites)       -> (code, output); code is None when `tests.run` is not configured
    run_full()                     -> (code, output); code is None when `tests.run_all` is not configured
    fresh_full_green(build_paths)  -> a label when the last full run is green and newer than every build file, else None
    failing_tests(output)          -> (failing test names, whether they can be rerun by name)
    timed_out(output)              -> True when a run hit its timeout and no test failed
    checks(kind, owners, ctx)      -> [(label, cmd, env, owner, gate)] extra check commands from `goal.checks`
    mutate_cmd(names, since, tests)-> the mutation command, or None when `tests.mutate` is not configured
    locked_lines()                 -> {path: [lines]} setting a locked value (`goal.locked_values.regex`)
    locked_changes(before, after, spec_text) -> ["`path`: old -> new"] for locked values a round changed
    code_map(names)                -> text for a brief (output of `stack.code_map_cmd`), or ""
    summary_of(output, n)          -> the lines of a check's output worth showing on the board

`NOT_CONFIGURED` is the explicit result word for an unset command: the loop writes it on the board and never counts
it as a pass. Commands run through `run`, which `goal_agent.py` points at its own `run_cmd` (the tests' seam).
Standard library only.
"""
import datetime
import fnmatch
import json
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402

NOT_CONFIGURED = "not configured"
RESULT_RE = r"^\s*(PASS|FAIL|ERROR|TIMEOUT)\s+(\S+)"
FAIL_RE = r"^\s*(?:FAIL|FAILED)\s+(\S+)"
FUNC_RE = r"^\s*(?:async\s+)?(?:def|func|function|fn|static\s+func)\s+(test_\w+|t_\w+)"
DEF_RE = r"^\s*(?:async\s+)?(?:static\s+)?(?:def|func|function|fn)\s+(\w+)"
MARK_RE = r"^\s*(?:#+|//+|--|;+)\s*goal\s+(?:(\d+(?:\.\d+)*[a-z]?)\s+)?(\S+)"
COMMENT_RE = r"^\s*(?:#|//|--|;|@)"
COMMON = {"self", "this", "true", "false", "none", "null", "return", "import", "from", "class", "def", "func",
          "function", "const", "var", "let", "else", "elif", "while", "with", "pass", "assert"}


def run(cmd, env=None, timeout=3600):
    """(exit code, output) of one command from the repo root. goal_agent.py replaces this with its run_cmd."""
    try:
        p = subprocess.run(cmd, cwd=project.root(), capture_output=True, text=True, encoding="utf-8",
                           errors="replace", env=env, timeout=timeout)
        return p.returncode, p.stdout + p.stderr
    except subprocess.TimeoutExpired:
        return 124, f"timed out after {timeout} s"
    except OSError as e:
        return 127, f"could not run {cmd[0]}: {e}"


def cfg(key, default=None):
    return project.get(key, default)


def root():
    return project.root()


def files(globs):
    """Repo files matching any of the globs (relative to the root), sorted, without duplicates."""
    out, base = [], root()
    for pat in globs or []:
        for p in sorted(base.glob(pat)):
            if p.is_file() and p not in out:
                out.append(p)
    return out


def read(p):
    try:
        return p.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def rel(p):
    try:
        return p.relative_to(root()).as_posix()
    except ValueError:
        return p.as_posix()


# ---------------------------------------------------------------------------------------------- evidence
def results_path():
    return root() / (cfg("tests.results_store") or f"{cfg('goal.reports_dir') or 'reports/goal'}/test-results.json")


def load_results():
    try:
        return json.loads(results_path().read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {"results": {}, "full": None}


def save_results(output, full=False, code=None):
    """Lay this run's PASS/FAIL lines over the stored results (each test's newest result wins)."""
    data = load_results()
    rx = re.compile(cfg("tests.result_regex", RESULT_RE), re.M)
    for status, name in rx.findall(output or ""):
        if name.startswith(tuple(cfg("tests.suite_names", []) or ["\0"])):
            continue
        data.setdefault("results", {})[name] = "PASS" if status == "PASS" else "FAIL"
    if full:
        data["full"] = {"at": datetime.datetime.now().timestamp(), "green": code == 0}
    try:
        results_path().parent.mkdir(parents=True, exist_ok=True)
        results_path().write_text(json.dumps(data, indent=1), encoding="utf-8")
    except OSError:
        pass
    return data


def scan():
    """What the project holds that a spec can name: config keys, names (identifiers in `stack.name_files`), names to
    ignore (`stack.ignore_names` and the classes `stack.class_regex` finds), registered test groups, test results,
    extra evidence (`stack.extra`), tests the owner runs by hand (`tests.manual`)."""
    keys = set()
    key_rx = cfg("stack.config_key_regex")
    if key_rx:
        for f in files(cfg("stack.config_files", [])):
            keys |= set(re.findall(key_rx, read(f), re.M))
    names = set()
    name_rx = cfg("stack.name_regex", r"\b([A-Z][a-z0-9]+(?:[A-Z][A-Za-z0-9]*)+)\b")
    for f in files(cfg("stack.name_files", [])):
        names |= set(re.findall(name_rx, read(f), re.M))
    ignore = set(cfg("stack.ignore_names", []) or [])
    class_rx = cfg("stack.class_regex", r"^\s*(?:class|class_name)\s+(\w+)")
    for f in files(cfg("stack.name_files", [])):
        ignore |= set(re.findall(class_rx, read(f), re.M))   # a class the spec names is not a name to find
    extra = {}
    for kind, spec in (cfg("stack.extra", {}) or {}).items():
        extra[kind] = set()
        for f in files(spec.get("files", [])):
            extra[kind] |= set(re.findall(spec.get("regex", r'"([^"\n]+)"'), read(f)))
    groups = []
    group_rx = cfg("tests.group_regex")   # a comment above a block of registered tests, e.g. "# 1.2 item 3"
    if group_rx:
        test_rx = re.compile(cfg("tests.func_regex", FUNC_RE))
        for f in files(cfg("tests.registry", [])):
            for line in read(f).splitlines():
                m = re.match(group_rx, line)
                if m:
                    groups.append((m.group(1).strip(), []))
                elif groups:
                    groups[-1][1].extend(re.findall(r"\b(?:test_|t_)\w+", line) if not test_rx.match(line) else [])
    data = load_results()
    ext = cfg("tests.results_file")   # a runner that writes its own {test: PASS|FAIL} JSON
    results = dict(data.get("results", {}))
    if ext and (root() / ext).is_file():
        try:
            results.update(json.loads((root() / ext).read_text(encoding="utf-8")))
        except ValueError:
            pass
    return {"keys": keys, "names": names, "ignore": ignore, "groups": groups, "results": results, "extra": extra,
            "manual": set(cfg("tests.manual", []) or []),
            "results_source": rel(results_path()) if results_path().is_file() else None}


def marks():
    """Every `<comment> goal [<version>] <ID>` line followed (after comment or decorator lines) by a test function."""
    mark, func, comment = re.compile(cfg("tests.mark_regex", MARK_RE)), re.compile(cfg("tests.func_regex", FUNC_RE)), \
        re.compile(COMMENT_RE)
    out = []
    for f in files(cfg("tests.files", ["tests/**/*"])):
        pending = None
        for i, line in enumerate(read(f).splitlines(), 1):
            m = mark.match(line)
            if m:
                pending = (i, m.group(1), m.group(2))
                continue
            if pending is None:
                continue
            t = func.match(line)
            if t:
                out.append((rel(f), pending[0], pending[1], pending[2], t.group(1)))
                pending = None
            elif line.strip() and not comment.match(line):
                pending = None
    return out


def extra_names(text):
    """{kind: [names]}: for each `stack.extra` kind, the quoted names (at most 5 words) in sentences matching its
    `sentence` regex. Example kind: debug-panel buttons a spec asks for, found as string literals in the panel's file
    (a goal that names a button nobody built must not read as done)."""
    out = {}
    for kind, spec in (cfg("stack.extra", {}) or {}).items():
        rx = spec.get("sentence")
        if not rx:
            continue
        found = []
        for s in re.split(r"(?<=[.;])\s+(?=[A-Z\"`(*])", re.sub(r"\s+", " ", text)):
            if re.search(rx, s):
                for name in re.findall(r'"([^"]{2,60})"', s):
                    if len(name.split()) <= 5 and name not in found:
                        found.append(name)
        if found:
            out[kind] = found
    return out


# ---------------------------------------------------------------------------------------------- test impact
def suite_of(path):
    for pat, suite in (cfg("tests.suite_files", {}) or {}).items():
        if fnmatch.fnmatch(Path(path).name, pat):
            return suite
    return "unit"


def functions(text):
    """[(function name, [lines])] of a source file, split at each definition line (`tests.def_regex`)."""
    rx, out, cur = re.compile(cfg("tests.def_regex", DEF_RE)), [], None
    for line in text.splitlines():
        m = rx.match(line)
        if m:
            cur = (m.group(1), [])
            out.append(cur)
        if cur is not None and not re.match(COMMENT_RE, line):
            cur[1].append(line)
    return out


def test_impact(tokens, phrases):
    """Each existing test function (or helper) that reads one of `tokens` (whole identifiers) or a two-word phrase as
    part of a snake_case or CamelCase name, so the test owner updates the stale ones beside the build (04-learnings
    §A, L39)."""
    alts = [r"(?<!\w)" + re.escape(t) + r"(?!\w)" for t in sorted(tokens, key=len, reverse=True)]
    camel = {p.replace("_", " ").title().replace(" ", ""): p for p in phrases}
    alts += [r"(?<![A-Za-z0-9])" + re.escape(p) + r"(?![a-z0-9])" for p in phrases]
    alts += [re.escape(c) + r"(?![a-z0-9])" for c in camel]
    if not alts:
        return []
    pat = re.compile("(" + "|".join(alts) + ")")
    out = []
    for f in files(cfg("tests.files", ["tests/**/*"])):
        for fn, lines in functions(read(f)):
            hits = {camel.get(t, t) for line in lines for t in pat.findall(line)}
            if hits:
                out.append((rel(f), fn, suite_of(f), sorted(hits)))
    return out


def test_index():
    """{test name: body text} of every test function in `tests.files`."""
    rx = re.compile(cfg("tests.func_regex", FUNC_RE))
    out = {}
    for f in files(cfg("tests.files", ["tests/**/*"])):
        for fn, lines in functions(read(f)):
            if rx.match(lines[0] if lines else ""):
                out[fn] = "\n".join(lines)
    return out


def change_impact(changes):
    """What a round runs for the files a step changed. `changes`: {path: {"untracked": bool, "lines": [changed line
    texts] or None for a new file}}. A changed test file runs its changed tests (all of them when new); another file
    maps to the tests whose body reads its stem or an identifier on its changed lines; a file no test reads is
    `uncovered` (the end-of-run full suite covers it). Conservative by design (04-learnings §C, L42)."""
    out = {"tests": {}, "suites": {}, "uncovered": [], "widened": [], "written": set()}
    if not changes:
        return out
    index = test_index()
    test_files = {rel(f) for f in files(cfg("tests.files", ["tests/**/*"]))}
    for path in sorted(changes):
        info = changes[path] or {}
        text = read(root() / path)
        lines = info.get("lines")
        if path in test_files:
            if suite_of(path) != "unit":
                out["suites"][suite_of(path)] = f"changed `{path}`"
                continue
            changed = {fn for fn, body in functions(text) if fn in index
                       and (lines is None or any(l.strip() and l.strip() in "\n".join(body) for l in lines))}
            out["written"] |= changed
            for t in changed:
                out["tests"].setdefault(t, []).append(f"changed in `{path}`")
            if not changed:
                out["uncovered"].append(path)
            continue
        toks = {Path(path).stem}
        for l in (lines if lines is not None else text.splitlines()):
            toks |= {w for w in re.findall(r"[A-Za-z_]\w{3,}", l) if w.lower() not in COMMON}
        rxs = [re.compile(r"(?<!\w)" + re.escape(t) + r"(?!\w)") for t in sorted(toks)]
        hit = sorted(t for t, body in index.items() if any(r.search(body) for r in rxs))
        for t in hit:
            out["tests"].setdefault(t, []).append(f"impacted by `{path}`")
        if not hit:
            out["uncovered"].append(path)
    return out


# ---------------------------------------------------------------------------------------------- running tests
def fill(cmd, **values):
    """A command template with {placeholders}; a token that is exactly `{names}` expands to a comma list."""
    out = []
    for c in cmd:
        try:
            out.append(str(c).format(**values))
        except (KeyError, IndexError):
            out.append(str(c))
    return out


def test_cmd(tmpl, only="", suite=None):
    """The shared test command template (`tests.run`, also mutate.py's): {root} {suite} {only}; `python` = this
    interpreter."""
    cmd = fill(tmpl, root=str(root()), suite=suite or cfg("tests.default_suite", "unit"), only=only)
    return [sys.executable if c == "python" else c for c in cmd]


def run_tests(names=None, suites=()):
    """(code, output) of `tests.run` on the given test names (`{only}`, comma-joined), then once per extra suite;
    without names, the full run. (None, NOT_CONFIGURED) when `tests.run` is unset. Results are stored for scan()."""
    if not names and not suites:
        return run_full()
    tmpl = cfg("tests.run")
    if not tmpl:
        return None, NOT_CONFIGURED
    code, outs = 0, []
    if names:
        code, out = run(test_cmd(tmpl, ",".join(names)), timeout=int(cfg("tests.timeout_s", 3600)))
        outs.append(out)
    for suite in suites or ():
        c, out = run(test_cmd(tmpl, "", suite), timeout=int(cfg("tests.timeout_s", 3600)))
        code, outs = code or c, outs + [out]
    out = "\n".join(outs)
    save_results(out)
    return code, out


def run_full():
    """(code, output) of every suite once, at the run's end: `tests.run_all` (no placeholders needed), else
    `tests.run` with an empty {only}. (None, NOT_CONFIGURED) when neither is set."""
    tmpl = cfg("tests.run_all") or cfg("tests.run")
    if not tmpl:
        return None, NOT_CONFIGURED
    code, out = run(test_cmd(tmpl, ""), timeout=int(cfg("tests.timeout_s", 3600)))
    save_results(out, full=True, code=code)
    return code, out


def fresh_full_green(build_paths):
    """A label when the stored last full run was green and began after the last change to any build file, so the
    run's end reuses it instead of running every suite again (04-learnings §C, L42); else None."""
    full = load_results().get("full") or {}
    if not full.get("green"):
        return None
    began = full.get("at", 0)
    for relp in build_paths:
        p = root() / relp
        for f in ([p] if p.is_file() else p.rglob("*") if p.is_dir() else []):
            if f.is_file() and f.stat().st_mtime > began:
                return None
    return f"full run of {datetime.datetime.fromtimestamp(began).isoformat(timespec='seconds')}"


def failing_tests(output):
    """([failing test names in the output], whether they can be rerun by name): not when the runner cut its FAIL list
    (`tests.truncated_regex`)."""
    names = []
    suites = set(cfg("tests.suite_names", []) or [])
    found = [n for s, n in re.findall(cfg("tests.result_regex", RESULT_RE), output or "", re.M) if s in ("FAIL", "ERROR")]
    found += re.findall(cfg("tests.fail_line_regex", FAIL_RE), output or "", re.M)   # shared with mutate.py
    for name in found:
        if name not in names and name not in suites:
            names.append(name)
    cut = cfg("tests.truncated_regex", r"more FAIL lines")
    whole = not (cut and re.search(cut, output or ""))
    return names, whole and bool(names)


def timed_out(output):
    """A run hit its timeout and no test failed: the suite outgrew the limit, not a code bug (04-learnings §A, L41)."""
    cut = re.search(cfg("tests.timeout_regex", r"^\s*TIMEOUT\b"), output or "", re.M) or \
        (output or "").startswith("timed out after")
    return bool(cut) and not failing_tests(output)[0]


# ---------------------------------------------------------------------------------------------- other checks
def checks(kind, owners, ctx):
    """[(label, cmd, env, owner, gate)] from `goal.checks`: each {label, cmd, when, owner, gate, env}. `when`: always
    (default), change, test, or `owner:<label>` (a change that owner works on). `owner`: a check whose failures only that
    owner fixes (a look or layout check). `gate`: runs before the tests and ends the round on failure (a contract or
    lint check). Placeholders: {version} {goal} {base} {slug}."""
    out = []
    for c in cfg("goal.checks", []) or []:
        when = c.get("when", "always")
        if when == "change" and kind != "change" or when == "test" and kind != "test":
            continue
        if when.startswith("owner:") and (kind != "change" or when[6:] not in owners):
            continue
        out.append((c["label"], fill(c["cmd"], **ctx), c.get("env"), c.get("owner"), bool(c.get("gate"))))
    return out


def mutate_cmd(names=None, since=None, tests=None):
    """The mutation command (`tests.mutate`: {cmd, since_args, tests_args, budget_args, budget_s}), names appended
    after the base command; None when unset. Output format: `CAUGHT|MISSED|BROKEN <name>` and `SKIPPED (budget) <name>`."""
    m = cfg("tests.mutate")
    if not m or not m.get("cmd") or not cfg("tests.run"):   # mutate.py needs the shared test command
        return None
    cmd = [sys.executable if c == "python" else c for c in fill(m["cmd"])] + list(names or [])
    if since and not names:
        cmd += fill(m.get("since_args", ["--since", "{since}"]), since=since)
    cmd += fill(m.get("budget_args", ["--budget", "{budget}"]), budget=m.get("budget_s", 300))
    if tests:
        cmd += fill(m.get("tests_args", ["--tests", "{tests}"]), tests=",".join(tests))
    return cmd


def mutations_file():
    """`tests.mutations_file` (shared with mutate.py)."""
    f = cfg("tests.mutations_file")
    return root() / f if f else None


def locked_lines():
    """{path: [lines]} of the lines setting a locked value (`goal.locked_values.regex`) in `goal.locked_values.paths`.
    Locked values (sizes, offsets, fonts...) are the owner's decision, never a fix round's (04-learnings §D)."""
    lv = cfg("goal.locked_values", {}) or {}
    if not lv.get("regex"):
        return {}
    rx, out = re.compile(lv["regex"], re.I), {}
    for f in files(lv.get("paths", [])):
        rows = [l.strip() for l in read(f).splitlines() if rx.search(l) and not re.match(COMMENT_RE, l)]
        if rows:
            out[rel(f)] = rows
    return out


def locked_changes(before, after, spec_text=""):
    """["`path`: `old` -> `new`"] for each file whose locked values changed, unless every new number is one the spec
    text names (the spec asked for it) or one of `goal.locked_values.minimums` (an approved minimum, not a vote)."""
    values = lambda text: {float(x) for x in re.findall(r"(?<![\w.])\d+(?:\.\d+)?", text)}
    allowed = values(spec_text) | {float(x) for x in (cfg("goal.locked_values.minimums", []) or [])}
    rows = []
    for path in sorted(set(before) | set(after)):
        old, new = before.get(path, []), after.get(path, [])
        gone, came = [l for l in old if l not in new], [l for l in new if l not in old]
        if not (gone or came):
            continue
        nums = values(" ".join(came)) - values(" ".join(gone))
        if came and nums and nums <= allowed:
            continue
        rows.append(f"`{path}`: " + "; ".join(f"`{l}`" for l in gone or ["(none)"]) + " -> "
                    + "; ".join(f"`{l}`" for l in came or ["(removed)"]))
    return rows


def code_map(names):
    """A map of what the code offers for these names, for a brief (`stack.code_map_cmd`, `{names}` comma-joined), so
    an agent reads one slice instead of grepping every file (04-learnings §C, L53); "" when unset or failing."""
    tmpl = cfg("stack.code_map_cmd")
    if not tmpl or not names:
        return ""
    code, out = run(fill(tmpl, names=",".join(names)), timeout=120)
    return out if code == 0 else ""


def summary_of(output, n=12):
    keep = [l for l in (output or "").splitlines()
            if re.match(cfg("tests.summary_regex") or r"^(FAIL|ERROR|RESULT|----|MISSED|BROKEN|NOT CAUGHT|TIMEOUT|"
                                                      r"\S+:\d+)", l.strip())]
    return "\n".join((keep or (output or "").splitlines())[-n:])
