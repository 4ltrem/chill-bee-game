#!/usr/bin/env python3
"""Check a folder against the project's rules and have a refiner fix it until it passes (the refine loop).

    python -I _tools/refine_loop.py SLUG [--request "TEXT"] [--max-rounds 3] [--max-tokens N]
    python -I _tools/refine_loop.py SLUG --resume [--note "the owner's decision"] [--max-rounds 3]

Generator -> Evaluator -> Refiner, built like generate.py. Each round:
  1. (from round 2) the `maker` refiner(s) get only the open FAIL rows not held for the owner and edit the target
     (the diff goes on the blackboard);
  2. `refine.render_cmd`, if set, renders what the critic looks at (shots, a build, a report) into the round folder;
  3. `refine.check_cmd` (default: domain_check.py) measures the rules a script can settle; its table goes on the board;
  4. the `critic` judges the render, the files and the table and replies with a verdict block.
The round passes only when the critic says PASS and the measured check has no blocking row: the loop cannot pass by
persuasion (04-learnings §A).

Sandbox, guard and gate: by default the loop works on a copy of the target under the throwaway folder, never on the
target itself, and ends by writing REPORTS/SLUG/run-N/sandbox.patch for the owner to review and `git apply` (--live
edits the target). After each refiner turn, the guard puts back every change a lock in `refine.locks` forbids (a
refiner once changed motion, resized picked items and moved UI to please the critic: 04-learnings §B), and every file
outside the refiner's `files`; then `refine.gate_cmd` runs on the copy (the test gate, --no-gate skips it) and a turn
that makes a test fail that passed in the baseline is undone (the gate compares with a baseline run before any edit,
since tests already red must not undo good turns).

The loop's own choices: a row whose Fix ends "(owner)" and lists an option A (by convention the option that fits
the current rules) goes to the refiner as option A without stopping; each choice is listed under `### Loop's
choices` on the board and the critic is told next round, so the owner can reverse it later. Owner stops: a
"(owner)" row with no option A (only a new rule or token would fix it) is never sent to a refiner; the refiners
fix the other rows, the rows are listed under the board's Waiting section, and the run stops with
`result: waiting-owner`. `--resume SLUG` continues from the next round. A run also stops at PASS, at --max-rounds
(counted over the whole run) or past --max-tokens (checked after each FAIL; unknown usage counts as 0).

Each call without --resume starts the next run-N/ inside REPORTS/SLUG/; --resume continues the newest. The blackboard
is REPORTS/SLUG/run-N/blackboard.md (generate.py's board format); no agent reads it. Roles: `maker` refines (or the
`refine.refiners` list), `critic` judges (`refine.critic_role`). Tests: python -I _tools/test_goal_loops.py.
Standard library only.
"""
import argparse
import datetime
import difflib
import fnmatch
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402
import generate as g  # noqa: E402

ROOT = project.root()
LOG_TABLE = "Refine loop"
ROW = re.compile(r"^\|\s*\d+\s*\|")
OPTION_A = re.compile(r"\bA:\s*(.+?)\s*(?:[;.,]?\s*\bB:|\(owner\)|$)")
RESULT_RE = r"^\s*(PASS|FAIL|ERROR|TIMEOUT)\s+(\S+)"
DEFAULT_CHECK = ["python", "-I", "_tools/domain_check.py", "--root", "{target}", "--json", "{json}"]


class LoopError(Exception):
    pass


def R(key, default=None):
    return project.get(f"refine.{key}", default)


def refiners():
    """[{label, role, files, rules}]: who fixes which rows. Default: one `maker` for every file and rule."""
    return R("refiners") or [{"label": "Maker", "role": "maker", "files": ["**/*"], "rules": []}]


def critic_role():
    return R("critic_role", "critic")


def label_of(role):
    return next((r["label"] for r in refiners() if r["role"] == role), role)


def num(v):
    try:
        return int(v or 0)
    except (TypeError, ValueError):
        return 0


def rel(p):
    try:
        return Path(p).relative_to(ROOT).as_posix()
    except ValueError:
        return Path(p).as_posix()


def matches(name, globs):
    """A relative path matches a glob list (`**/` also matches no folder: `src/**/*.css` matches `src/a.css`)."""
    return any(gl in ("**/*", "*", "**") or fnmatch.fnmatch(name, gl) or fnmatch.fnmatch(name, gl.replace("**/", ""))
               for gl in globs or [])


def run(cmd, timeout=1800):
    """(exit code, output) of one command from the repo root. Replaced by a fake in the tests."""
    try:
        p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
                           timeout=timeout)
        return p.returncode, p.stdout + p.stderr
    except subprocess.TimeoutExpired:
        return 124, f"timed out after {timeout} s"
    except OSError as e:
        return 127, f"could not run {cmd[0]}: {e}"


def fill(cmd, **values):
    out = []
    for c in cmd:
        try:
            out.append(str(c).format(**values))
        except (KeyError, IndexError):
            out.append(str(c))
    return out


def render(target, out):
    """Render what the critic looks at into `out` (`refine.render_cmd`, {target} {out}). Replaced in the tests.
    Unset: nothing to render, the critic reads the files."""
    tmpl = R("render_cmd")
    if not tmpl:
        return False
    out.mkdir(parents=True, exist_ok=True)
    code, text = run(fill(tmpl, target=str(target), out=str(out)), timeout=int(R("render_timeout_s", 300)))
    if code:
        tail = "\n".join(text.splitlines()[-8:])
        raise LoopError(f"the render did not complete (exit {code}):\n{tail}")
    return True


def measure(target, shots):
    """The measured rows ([{rule, where, finding, fix, minor, owner}]) of `refine.check_cmd` (default
    domain_check.py) on the target, read from its JSON output. Replaced in the tests."""
    tmpl = R("check_cmd", DEFAULT_CHECK)
    if not tmpl:
        return []
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "rows.json"
        code, text = run(fill(tmpl, target=str(target), json=str(out), shots=str(shots or "")))
        try:
            return json.loads(out.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            if code:
                raise LoopError(f"the measured check failed (exit {code}) without rows:\n"
                                + "\n".join(text.splitlines()[-8:]))
            return []


def table(rows):
    lines = ["| # | Rule | Where | Finding | Fix |", "|---|---|---|---|---|"]
    for i, r in enumerate(rows, 1):
        lines.append(f"| {i} | {r['rule']} | `{r['where']}` | {r['finding']} | {r['fix']}"
                     f"{' (minor)' if r.get('minor') else ''} |")
    return "\n".join(lines)


def snapshot(target):
    """{relative path: text} of the files any refiner may edit (`refine.watch`, default every text file)."""
    files = {}
    globs = R("watch", ["**/*"])
    for p in sorted(Path(target).rglob("*")):
        if not p.is_file():
            continue
        name = p.relative_to(target).as_posix()
        if name.split("/")[0] in set(R("copy_ignore", ["reports", ".git"]) or []) or not matches(name, globs):
            continue
        try:
            files[name] = p.read_text(encoding="utf-8")
        except (UnicodeDecodeError, OSError):
            continue
    return files


def sections_of(lines):
    """The section header each line sits under (`refine.section_regex`, e.g. `^\\[` for INI-like files); None when
    the project has no sections."""
    rx = R("section_regex")
    cur, out = None, []
    for x in lines:
        if rx and re.match(rx, x):
            cur = x.strip()
        out.append(cur)
    return out


def locked(name, line, header, who):
    """Why the loop puts this line back, or None if this refiner may change it. A lock: {files: [globs], line: regex,
    section: regex (optional), reason, refiners: [labels the lock applies to] (optional, default all)}."""
    for lock in R("locks", []) or []:
        if lock.get("refiners") and who not in lock["refiners"]:
            continue
        if not matches(name, lock.get("files", ["**/*"])):
            continue
        if lock.get("section") and not (header and re.search(lock["section"], header)):
            continue
        if lock.get("line") and re.search(lock["line"], line):
            return lock.get("reason", "locked")
    return None


def shape_locked(name, who):
    """True when a section added to this file is put back whole (lock with `new_sections: true`)."""
    return any(lock.get("new_sections") and matches(name, lock.get("files", [])) and
               (not lock.get("refiners") or who in lock["refiners"]) for lock in R("locks", []) or [])


def owns(who, name):
    r = next((x for x in refiners() if x["label"] == who), None)
    return r is None or matches(name, r.get("files", ["**/*"]))


def guard(before, target, who):
    """Put back each line of a refiner's edits that `locked` forbids for them, keeping their other edits in the same
    hunk; a whole file that is not theirs goes back whole, and a file they added there is removed. Returns what was
    put back."""
    put_back = []
    for name in set(snapshot(target)) - set(before):
        if not owns(who, name):
            (Path(target) / name).unlink()
            put_back.append(f"{name}: new file removed (not {who}'s)")
    for name, old in before.items():
        path = Path(target) / name
        new = path.read_text(encoding="utf-8") if path.is_file() else ""
        if new == old:
            continue
        if not owns(who, name):
            path.write_text(old, encoding="utf-8", newline="")
            put_back.append(f"{name}: whole file (not {who}'s)")
            continue
        a, b = old.splitlines(keepends=True), new.splitlines(keepends=True)
        na, nb = sections_of(a), sections_of(b)
        added = set(nb) - set(na) - {None} if shape_locked(name, who) else set()

        def why_b(j):
            return locked(name, b[j], nb[j], who) or ("new part of a locked item" if nb[j] in added else None)
        out, changed = [], False
        for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
            if op != "equal" and (any(locked(name, a[i], na[i], who) for i in range(i1, i2))
                                  or any(why_b(j) for j in range(j1, j2))):
                # line by line: the other edits in the hunk stay; each locked line goes back to what it was
                old_locked = {(na[i], a[i].split("=")[0].strip()): a[i] for i in range(i1, i2)
                              if locked(name, a[i], na[i], who)}
                for j in range(j1, j2):
                    x, why = b[j], why_b(j)
                    if not why:
                        out.append(x)
                    elif (k := (nb[j], x.split("=")[0].strip())) in old_locked:
                        out.append(old_locked.pop(k))
                    if why and x not in a[i1:i2]:
                        put_back.append(f"{name}: {x.strip()} ({why})")
                out += old_locked.values()   # a locked line the refiner deleted comes back
                changed = True
            else:
                out += b[j1:j2]
        if changed:
            path.write_text("".join(out), encoding="utf-8", newline="")
    return put_back


def guard_note(board, put_back, who):
    if put_back:
        g.append(board, f"\n### Guard ({who})\n\n{who} changed something that is not theirs to change (a locked line, "
                        f"or another owner's file); the loop put these back:\n\n"
                        + "\n".join(f"- `{x}`" for x in put_back) + "\n")


def diff(before, after, prefix="", context=1):
    out = []
    for name in sorted(set(before) | set(after)):
        a, b = before.get(name, ""), after.get(name, "")
        if a != b:
            out += difflib.unified_diff(a.splitlines(), b.splitlines(), f"a/{prefix}{name}", f"b/{prefix}{name}",
                                        n=context, lineterm="")
    return "\n".join(out)


def make_sandbox(live, where):
    """A copy of the target under `where` (kept across --resume); returns the copy. Checks that read outside the
    target need its siblings (`refine.copy_siblings`) and docs (`refine.copy_docs`) beside the copy."""
    copy = where / Path(live).name
    if not copy.is_dir():
        shutil.copytree(live, copy, ignore=shutil.ignore_patterns(*(R("copy_ignore", ["reports", ".git"]) or [])))
        for sibling in R("copy_siblings", []) or []:
            if (ROOT / sibling).is_dir():
                shutil.copytree(ROOT / sibling, where / sibling, ignore=shutil.ignore_patterns("__pycache__"))
        for doc in R("copy_docs", []) or []:
            if (ROOT / doc).is_file():
                shutil.copy(ROOT / doc, where / Path(doc).name)
    return copy


def gate(target):
    """Run `refine.gate_cmd` ({target}) on a folder: (passed, one-line summary, failing test names); None when unset."""
    tmpl = R("gate_cmd")
    if not tmpl:
        return None
    code, out = run(fill(tmpl, target=str(target)), timeout=int(R("gate_timeout_s", 1800)))
    rx = project.get("tests.result_regex", RESULT_RE)
    failing = {n for s, n in re.findall(rx, out, re.M) if s != "PASS"}
    if code and not failing:
        failing = {f"(gate exit {code})"}
    passed = sum(1 for s, _ in re.findall(rx, out, re.M) if s == "PASS")
    return code == 0, f"exit {code}, {passed} passed, {len(failing)} failing", failing


def restore(target, before):
    """Put the watched files back to a snapshot (a gate failure undoes the refiner's whole turn)."""
    now = snapshot(target)
    for name in set(now) - set(before):
        (Path(target) / name).unlink()
    for name, text in before.items():
        if now.get(name) != text:
            (Path(target) / name).write_text(text, encoding="utf-8", newline="")


def split_rows(rows):
    """{refiner label: [rows]}: a row goes to the refiner its Fix names as `(<label>)`, else the first whose `rules`
    holds its rule, else the first whose `files` match its file, else the first refiner."""
    out = {r["label"]: [] for r in refiners()}
    for row in rows:
        cells = [c.strip() for c in row.strip().strip("|").split("|")]
        rule, where = (cells[1], cells[2].strip("`").split(":")[0]) if len(cells) > 2 else ("", "")
        who = next((r["label"] for r in refiners() if f"({r['label']})" in row), None) \
            or next((r["label"] for r in refiners() if rule in (r.get("rules") or [])), None) \
            or next((r["label"] for r in refiners() if where and r.get("files") and matches(where, r["files"])
                     and r["files"] != ["**/*"]), None) or refiners()[0]["label"]
        out[who].append(row)
    return out


def refine_prompt(n, rows, who, target):
    """What a refiner sees: its open rows only, the folder it may edit, what the loop puts back."""
    r = next((x for x in refiners() if x["label"] == who), {})
    files = ", ".join(f"`{f}`" for f in r.get("files", ["**/*"]))
    locks = "; ".join(lock.get("reason", "locked") for lock in R("locks", []) or []
                      if not lock.get("refiners") or who in lock["refiners"])
    return (f"Refine loop, round {n}. Fix every FAIL row below by editing this run's copy at `{rel(target)}/` only "
            f"(files {files}), with Edit on the lines concerned (no rewrites). " + (R("refiner_rules", "") or "")
            + (f"Never change what is locked ({locks}): the loop puts such edits back. " if locks else "")
            + "Do not run tests (the loop runs them, and a turn that breaks one is undone). If a row can only be fixed "
              "that way, skip it and say so. Reply in at most 80 words: the files and lines you changed.\n\n"
              "| # | Rule | Where | Finding | Fix |\n|---|---|---|---|---|\n" + "\n".join(rows))


def keep(u, run_folder, name):
    fn = getattr(g, "keep_transcript", None)
    if fn:
        try:
            fn(u, run_folder, name)
        except Exception:
            pass


def refine(board, target, n, rows, who, usage, run_folder, test_gate, label):
    """One refiner's turn on its rows: the agent edits the copy, the guard puts back what is not theirs, then the test
    gate (a new failure undoes the whole turn). test_gate: the baseline's failing tests, or None for no gate.
    Returns the diff of what survived."""
    before = snapshot(target)
    role = next((r["role"] for r in refiners() if r["label"] == who), "maker")
    print(f"round {n}: {who} fixing {len(rows)} row(s)...", flush=True)
    _, u = g.run_agent(role, refine_prompt(n, rows, who, target))
    u = dict(u or {})
    keep(u, run_folder, f"{who.lower()}-{label}")
    usage.append((who, n, u))
    guard_note(board, guard(before, target, who), who)
    if test_gate is not None and snapshot(target) != before:
        print(f"round {n}: test gate on {who}'s edits...", flush=True)
        _, summary, failing = gate(target)
        new = sorted(failing - test_gate)   # test_gate: what already failed before the run (the baseline)
        if new:
            restore(target, before)
        g.append(board, f"\n### Test gate ({who}), round {n}\n\n"
                        + (f"FAIL: {who}'s edits this round were undone, they broke {', '.join(new)}"
                           if new else "PASS: no test fails that passed before the run") + f". ({summary})\n")
    return diff(before, snapshot(target))


def refine_all(board, target, n, rows, usage, run_folder, test_gate, heading, label):
    """Each refiner takes its rows in order; each diff goes on the board. Returns the combined diff."""
    parts = []
    for who, mine in split_rows(rows).items():
        if mine:
            d = refine(board, target, n, mine, who, usage, run_folder, test_gate, label)
            g.append(board, f"\n{heading.format(who=who)}\n\n~~~~diff\n{d or '(no changes)'}\n~~~~\n")
            parts.append(d)
    return "\n".join(p for p in parts if p)


def critic_prompt(n, target, shots, table_text, previous=None, changes=None, note=None, choices=None):
    """What the critic sees in round n (a critic calibration script builds round-1 prompts with this too)."""
    later = (f"\n\nYour round {n - 1} verdict:\n\n{previous}\n\nThe refiners' changes since then:\n\n~~~~diff\n"
             f"{changes or '(no changes)'}\n~~~~") if previous else ""
    if choices:   # the loop's own picks on (owner) rows: judge the result, don't ask the choice again
        later += (f"\n\nThe loop chose these options on last round's (owner) rows and the refiners applied them:\n\n"
                  f"{choices}\n\nJudge the result. Do not ask the same choice again as a (owner) row; if the chosen "
                  f"option still fails its rule, write a plain blocking row with a fix within it.")
    if note:   # the owner's answer to a stop: a deferred row is not repeated as blocking
        later += (f"\n\nThe owner's decision since your last verdict: {note}\nA row the owner has deferred goes in "
                  f"your table as (minor), not as a blocking or (owner) row.")
    who = ", ".join(f"`({r['label']})`" for r in refiners())
    locks = "; ".join(lock.get("reason", "locked") for lock in R("locks", []) or [])
    later += (f"\n\nWho fixes your rows: start a row's Fix with one of {who} to send it to that refiner (default: the "
              f"first)." + (f" The loop puts back any edit to what is locked ({locks}); where a Fix has a choice, prefer "
                            f"one the refiners can make, and if only a locked change would fix a row, still report it "
                            f"and say so in the Fix." if locks else ""))
    guide = R("guide") or project.get("project.source_of_truth", "SPEC.md")
    look = f"Render folder: `{shots}` (read what is there).\n\n" if shots else ""
    return (f"Refine loop, round {n}. Judge `{rel(target)}/` against the critic rules of `{guide}`.\n\n{look}"
            f"The measured check's table for this round (script rules, already measured; blocking unless marked "
            f"(minor)):\n\n{table_text or '(no rows: the script rules all pass)'}{later}\n\n"
            f"Reply with only your `### Critic, round {n}` block: a `VERDICT: PASS` or `VERDICT: FAIL` line, then a "
            f"`| # | Rule | Where | Finding | Fix |` table.")


def open_rows(script_rows, block):
    """(for the refiners, for the owner): open blocking rows as table lines, script rows first."""
    lines = [f"| {i} | {r['rule']} | `{r['where']}` | {r['finding']} | {r['fix']} |"
             for i, r in enumerate((r for r in script_rows if not r.get("minor")), 1)]
    lines += [r for r in g.fail_rows(block or "")]
    held = [r for r in lines if "(owner)" in r]
    return [r for r in lines if r not in held], held


def choose(held):
    """Split held rows into the loop's choices and true owner stops. A row whose Fix lists an option A goes to the
    refiner with option A as its Fix. Returns (choices, stops); a choice is (original row, row for the refiner, what
    was chosen)."""
    choices, stops = [], []
    for r in held:
        cells = [c.strip() for c in r.strip().strip("|").split("|")]
        m = OPTION_A.search(cells[-1])
        if m:
            fix = f"{m.group(1).rstrip('.;, ')} (the loop's choice A)"
            choices.append((r, "| " + " | ".join(cells[:-1] + [fix]) + " |", f"A: {m.group(1).rstrip('.;, ')}"))
        else:
            stops.append(r)
    return choices, stops


def round_dirs(base):
    return sorted(int(p.name.split("-")[1]) for p in base.glob("round-*") if p.name.split("-")[1].isdigit())


def finish(board, slug, usage, result, summary, run_folder):
    total = g.finish_board(board, [(f"{a}, round {n}", u) for a, n, u in usage], result, summary, run_folder)
    log = getattr(g, "log_runs", None)
    if log:
        try:
            log(f"refine {slug}", usage, table=LOG_TABLE)
        except Exception:   # the run log is a record, never a reason to fail a run
            pass
    return total


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("slug", help="<version>-<scope> in kebab-case; each call is a new run-N/ inside it")
    ap.add_argument("--request", default="Check the target against the project's rules and fix what fails.")
    ap.add_argument("--resume", action="store_true", help="continue a run stopped for the owner")
    ap.add_argument("--note", help="with --resume: the owner's decision on the waiting rows, passed to the critic")
    ap.add_argument("--target", default=None, help="the folder to refine (default refine.target)")
    ap.add_argument("--max-rounds", type=int, default=int(R("max_rounds", 3)))
    ap.add_argument("--max-tokens", type=int, default=int(R("max_tokens", 600_000)))
    ap.add_argument("--live", action="store_true", help="let the refiners edit the target itself, not a sandbox copy")
    ap.add_argument("--no-gate", action="store_true", help="skip the test gate after each refiner turn")
    a = ap.parse_args(argv)
    if not re.fullmatch(r"[a-z0-9]+([.-][a-z0-9]+)*", a.slug):
        sys.exit("slug must be kebab-case, e.g. 1.2-home")
    target = (ROOT / (a.target or R("target", "src"))).resolve()
    if not target.is_dir():
        sys.exit(f"refine_loop: no target folder {rel(target)} (set refine.target)")
    runs = ROOT / R("reports_dir", "reports/refine") / a.slug
    base = (g.run_dir(runs, newest=True) or runs / "run-1") if a.resume else g.run_dir(runs)
    board = base / "blackboard.md"
    if a.resume:
        if not board.is_file() or g.get_front(board, "result") != "waiting-owner":
            sys.exit(f"--resume needs {rel(board)} with result: waiting-owner")
        start = (round_dirs(base) or [0])[-1] + 1
        text = board.read_text(encoding="utf-8")   # the critic's last verdict and the meanwhile diffs carry over
        blocks = re.findall(r"^### Critic, round \d+\b.*?(?=^#{2,3} |\Z)", text, re.M | re.S)
        resumed_block = blocks[-1].strip() if blocks else None
        diffs = re.findall(r"^### Changes \([^)]*, meanwhile[^\n]*\n\n~~~~diff\n(.*?)\n~~~~", text, re.M | re.S)
        resumed_changes = "\n".join(diffs[-len(refiners()):]) if diffs else None
        if start > a.max_rounds:
            sys.exit(f"round {start} would pass --max-rounds {a.max_rounds}; raise it to resume")
        g.resumed(board, f"The owner has answered the rows waiting above; the loop goes on from round {start}.\n"
                         + (f"\nOwner's decision: {a.note}\n" if a.note else ""))
    else:
        g.board_start(board, {"slug": a.slug, "type": "refine", "started": datetime.date.today(),
                              "max_rounds": a.max_rounds, "max_tokens": a.max_tokens}, f"Refine blackboard: {a.slug}",
                      a.request)
        start, resumed_block, resumed_changes = 1, None, None
    throwaway = ROOT / (getattr(g, "RUNS", None) or project.get("paths.throwaway", "_runs"))
    run_folder = throwaway / f"{datetime.date.today()}-refine-{a.slug}-{base.name}"
    live = target
    if not a.live:
        target = make_sandbox(live, throwaway / f"refine-{a.slug}-{base.name}-sandbox")
        if start == 1:
            g.append(board, f"\nSandbox: the refiners edit `{rel(target)}/`, a copy; the target itself does not "
                            f"change. The run ends with `sandbox.patch` beside this board for the owner.\n")
    baseline = None   # the tests failing before any refiner edit: the gate undoes a turn only for a new failure
    if not a.no_gate:
        res = gate(target)
        if res is None:
            g.append(board, "\nTest gate: NOT CONFIGURED (set `refine.gate_cmd`); refiner turns are not tested.\n")
        else:
            _, summary, baseline = res
            g.append(board, f"\nTest gate baseline (before any edit): {summary}\n")
    usage, n, block, fix_rows, result, rows = [], start - 1, None, [], "needs-review", []
    previous_block, changes, choices = resumed_block, resumed_changes, None
    critic = critic_role()
    try:
        for n in range(start, a.max_rounds + 1):
            g.append(board, f"\n## Round {n}\n")
            if fix_rows:
                changes = refine_all(board, target, n, fix_rows, usage, run_folder, baseline,
                                     "### Changes ({who}), round " + str(n), f"round-{n}")
            shots = base / f"round-{n}"
            shots.mkdir(parents=True, exist_ok=True)   # --resume counts rounds by these folders
            try:
                rendered = render(target, shots)
            except LoopError as e:   # one retry: a flaky render should not end a whole run
                g.append(board, f"\nRender retried once after: `{str(e).splitlines()[-1]}`\n")
                rendered = render(target, shots)
            rows = measure(target, shots if rendered else None)
            tbl = table(rows) if rows else ""
            blocking = [r for r in rows if not r.get("minor")]
            g.append(board, f"\n### Measured check, round {n}\n\n" + (f"Render: `{rel(shots)}/`\n\n" if rendered else "")
                     + f"{tbl or 'No rows: every measured rule passes.'}\n")
            prompt = critic_prompt(n, target, rel(shots) if rendered else None, tbl, previous_block, changes,
                                   a.note if a.resume and n == start else None, choices)
            choices = None
            reply, u = g.run_agent(critic, prompt)
            u = dict(u or {})
            keep(u, run_folder, f"critic-round-{n}")
            block = g.critic_block(reply, n)
            if block is None:
                reply, u2 = g.run_agent(critic, prompt + " Your last reply had no such block with a VERDICT line.")
                keep(dict(u2 or {}), run_folder, f"critic-round-{n}-retry")
                u2 = u2 or {}
                u = {**u, **{k: None if u.get(k) is None and u2.get(k) is None else num(u.get(k)) + num(u2.get(k))
                             for k in ("tokens", "turns", "seconds")}}
                block = g.critic_block(reply, n)
            usage.append((critic, n, u))
            if block is None:
                raise g.AgentError(f"the critic returned no verdict for round {n}")
            g.append(board, f"\n{block}\n")
            v = "PASS" if g.verdict_of(block) == "PASS" and not blocking else "FAIL"
            print(f"round {n}: {v}", flush=True)
            if v == "PASS":
                result = "pass"
                break
            fix_rows, held = open_rows(rows, block)
            picked, held = choose(held)
            if picked:
                fix_rows += [b for _, b, _ in picked if b]
                choices = "\n".join(f"- {o.strip()} → chose {c}" for o, _, c in picked)
                g.append(board, f"\n### Loop's choices, round {n}\n\nThese rows had more than one acceptable answer. "
                                f"The loop took option A (it fits the current rules) without stopping; the owner can "
                                f"reverse each one later.\n\n{choices}\n")
            previous_block = block
            if held and n < a.max_rounds:   # in the last round, held rows are listed with the others instead
                g.waiting(board, "These rows need a decision only the owner can make (a new rule or token), so no "
                                 "refiner gets them. Ask each with the structured question tool if there is one, else "
                                 f"as numbered options. Resume with `refine_loop.py {a.slug} --resume --note \"...\"` "
                                 "once the owner has decided.\n\n| # | Rule | Where | Finding | Fix |\n|---|---|---|---|---|\n"
                                 + "\n".join(re.sub(r"^\|\s*\d+\s*\|", f"| {i} |", r) for i, r in enumerate(held, 1)))
                if fix_rows:
                    refine_all(board, target, n, fix_rows, usage, run_folder, baseline,
                               "### Changes ({who}, meanwhile), after round " + str(n), f"round-{n}-meanwhile")
                result = "waiting-owner"
                break
            spent = sum(num(x.get("tokens")) for *_, x in usage)
            if n < a.max_rounds and spent >= a.max_tokens:
                print(f"token cap reached ({spent:,} >= {a.max_tokens:,}); stopping", flush=True)
                break
    except (g.AgentError, LoopError, KeyboardInterrupt) as e:
        reason = str(e) or "interrupted"
        finish(board, a.slug, usage, "failed", f"Failed in round {n}: {reason}.", run_folder)
        sys.exit(f"run failed: {reason}. Blackboard: {rel(board)}")
    summary = {"pass": f"PASS in round {n}.",
               "waiting-owner": f"Stopped after round {n} for the owner: see the Waiting section above.",
               }.get(result, f"Still FAIL after round {n} (max rounds {a.max_rounds} or the token cap). Open rows:\n\n"
                             "| # | Rule | Where | Finding | Fix |\n|---|---|---|---|---|\n"
                             + "\n".join(sum(open_rows(rows, block), [])))
    if target != live:   # the sandbox's changes, as a patch the owner reviews and applies (or not)
        patch = diff(snapshot(live), snapshot(target), prefix=f"{rel(live)}/", context=3)
        (base / "sandbox.patch").write_text(patch + "\n" if patch else "", encoding="utf-8", newline="\n")
        lines = sum(1 for x in patch.splitlines() if x[:1] in "+-" and x[:3] not in ("+++", "---"))
        summary += (f"\n\nThe target was not changed. The refiners' surviving edits are in `{rel(base)}/sandbox.patch` "
                    f"({lines} changed lines); review, then `git apply` it to keep them." if patch else
                    "\n\nThe target was not changed, and the sandbox has no changes to propose.")
    total = finish(board, a.slug, usage, result, summary, run_folder)
    print(f"{rel(board)}: {result} after round {n}, {total:,} tokens")
    return 0 if result == "pass" else 1


if __name__ == "__main__":
    sys.exit(main())
