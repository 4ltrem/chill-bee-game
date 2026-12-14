#!/usr/bin/env python3
"""The goal loop: find what a spec asks for that the project lacks, order it, build it with fresh agents.

    python -I _tools/goal_agent.py SPEC --plan                 # scan, gaps, scores: no agents, no project changes
    python -I _tools/goal_agent.py SPEC --dry-run              # the plan, then the next step's briefs and commands
    python -I _tools/goal_agent.py SPEC [--max-goals N] [--goal ID[,ID...]] [--run NAME]   # the loop

SPEC is a file in `goal.specs_dir` (project.json). Everything about the project's language, test runner and layout
is in `stack.py` (documented functions, a default driven by project.json); this file is the engine.

The reasoning layer is plain code, tested in _tools/test_goal_loops.py, and spends no tokens:
  - parse_spec(): each numbered Change becomes a goal (C1, C2, ...), each line of the test owner's contract a test
    goal (T1.1 = item 1's first line), and a code owner's "... first, as a handoff" line a handoff goal (H).
  - scan() + gaps(): the evidence for each goal (stack.scan()): config keys and names the spec backticks (or their
    absence, when the spec removes one), extra evidence (stack.extra_names()), tests tied to the goal (registered
    groups naming the spec, `<comment> goal <ID>` marks above test functions) and their newest PASS/FAIL, the handoff
    file, and the goal ledger (REPORTS/ledger.json: goals this loop built to green). Each goal is done, partial or
    missing, with that evidence.
  - priority_score(): a weighted sum (`goal.weights`) of unblocks, value and cost, times ready.
The loop (only the code-writing step calls agents): until gaps() has nothing left to build, re-scan, score, take the
top goal and build it: the handoff, the code owners in parallel for a Change, the test owner for test goals (ready
test goals of the same item in one call, at most `goal.qa_batch_max`). Each agent is a fresh headless call
(generate.run_agent -> agent_runner) given only its spec slice. A Change also briefs the test owner when existing
tests read the names it touches (stack.test_impact()): stale tests are updated beside the build (04-learnings §A,
L39). Then the checks: `goal.checks` gates, the tests (`--only`-style: the goal's own, the tests the step's changes
impact, last round's failures; no full run per step, 04-learnings §C, L42), the other `goal.checks`, and the
mutation check after new tests. A failing test that is not the goal's own is rerun alone once: passing, it is
logged flaky and gets no fix round. Failures go to the folder's owners (one code owner per round; to the test owner
alone when the failing test is one the step wrote, or a code owner's reply puts the fault in the tests), at most
`goal.max_fix_rounds` rounds, then the run stops for the owner. A fix round that changes a locked value
(`goal.locked_values`) the spec does not name, or replies with a `(owner)` row naming one, stops for a vote; any
other `(owner)` row stops as a plain question. An agent call that fails on a network or API error is retried
once, then the run pauses (resumable). A green step gets a ledger line and a checkpoint commit on the current
branch (never a push, never a detached HEAD); a step green only because no file changed is held instead, like an
open question, until its spec text changes or --accept. When nothing is left it runs every suite once
(stack.run_full()), or reuses a green one newer than every build change: red gets one test-owner round, then waits.
It stops when nothing is left, when the budget guard denies an agent (the run pauses: run it again to resume), when
a goal is ambiguous, or after the fix rounds.

A build run starts only once the spec's sentences about today's project are fact-checked (spec_factcheck.gate,
04-learnings §A, L52); `goal.factcheck: false` turns the gate off. While a build run is live the run lock
(`guard.run_lock.path`) exists; check.py rule 6 reads it.

The blackboard is REPORTS/RUN/blackboard.md (RUN defaults to the spec's version), in the shared board format of
generate.py: front matter with `result:`, the Request, each pass (in full the first time, then only the rows that
changed), each step with its briefs linked from briefs/, Waiting / Resumed, and one Result rewritten in place. Only
build runs and --accept write it; --plan and --dry-run print to the console (--plan still writes gaps.json). No
agent reads it. Agent usage values may be unknown (None) for tools that do not report them. Standard library only.
"""
import argparse
import concurrent.futures
import datetime
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402
import generate as g  # noqa: E402
import stack  # noqa: E402

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

ROOT = project.root()
LOG_TABLE = "Goal loop"
DEFAULT_OWNERS = {"Maker": {"role": "maker", "folders": ["src/"], "kind": "code"},
                  "Verifier": {"role": "qa-verifier", "folders": ["tests/"], "kind": "test"}}
DEFAULT_TOOLS = {"build": "Bash,Read,Grep,Glob,Write,Edit", "read": "Read,Grep,Glob"}

# priority_score(): every weight in one place (overridden by `goal.weights`). score = ready * sum(weight * factor).
WEIGHTS = {
    "unblocks": 3.0,   # per not-done goal that waits on this one (handoff and config before code, code before tests)
    "value": 2.0,      # 3 = a play-test fix, 2 = an owner feature, 1 = housekeeping or a handoff
    "cost": -1.0,      # the owners' average usage per run in the run log, in units of COST_UNIT
}
VALUE = {"playtest": 3, "feature": 2, "housekeeping": 1}
COST_UNIT = 10.0
MAX_FIX_ROUNDS = 2
FIX_MAX_TURNS = 15     # a fix call with no cap ran 36 turns (04-learnings §C)
BUILD_MAX_TURNS = 30   # a build call with no cap ran 47 turns (04-learnings §C)
QA_BATCH_MAX = 3       # at most 3 test lines per test-owner call; the rest wait for a later step
# a test line saying its test is "shown failing on the current build" reports a bug the owner saw: its tests must
# fail before any fix counts, and only a code change can fix it (04-learnings §A: a test passed on the bug)
FAIL_FIRST = re.compile(r"shown failing", re.I)
QA_CHECKLIST = (
    " Interaction checklist: for a line about something the user starts that keeps running or holds state (a long "
    "action, an open panel, a hold, a background job), write one sequence test through the real entry point, each "
    "assert naming its step: (1) start it from every place the spec allows, and not from places it rules out; (2) "
    "leave mid-way by every exit (back, cancel, another screen, the app pausing): the user's input no longer counts "
    "and nothing the user was driving keeps going, progress kept or reset as the spec says, but anything that runs on "
    "its own keeps running and finishes as the spec says, so wait for it and assert it finished, never that it "
    "stopped; (3) come back the way the spec names: it resumes or restarts as the spec says, nothing runs twice; (4) "
    "do it start to finish twice: the second run matches the first. A one-step action gets only (4). Add two "
    "mutations per sequence test: one breaking (2), one breaking (4). Where the spec does not say what leaving or "
    "coming back does, do not guess: write no test for it and list it under open questions (\"Item N: what happens "
    "to <x> on <exit> mid-way?\")."
    # 04-learnings §A, L52: a toast test passed `visible == true` while it played under a full-height panel
    " Seen, not just present: a test that something shows proves the user can see it: not covered by something "
    "drawn above it, and still shown for its full stated time. Where the spec doesn't say what happens while an "
    "overlay is up, list it under open questions.")
TEST_RULES = (
    " Test rules (04-learnings §A, L39): a flow step that several tests take goes through one shared helper; reuse "
    "it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. "
    "No literal counts or sizes: read them from the config or the project.")
REMOVED = re.compile(r"\b(removed?|retired?|goes away|deleted?)\b", re.I)   # a name in such a sentence must be absent
REPLACES = re.compile(r"\b(replaces?|supersedes?)\b", re.I)   # a name after it is the old one, which must be absent
AMBIGUOUS = re.compile(r"\bTBD\b|\bto be decided\b|\bopen question", re.I)
TRANSIENT = (r"ENOTFOUND|ECONNRESET|ECONNREFUSED|ETIMEDOUT|EAI_AGAIN|socket hang up|can't reach the API|"
             r"API Error: (?:5\d\d|Connection error|Request timed out)|overloaded|network error|rate.?limit")
LOCKED_RULE = ("Never change a locked value ({label}) to make a check pass: those are the owner's to decide. If only "
               "such a change would fix a row, change nothing for it and write one line ending `(owner)`: the "
               "question, with options A: and B:. ")
PLACEHOLDER_RULE = ("This spec's values are placeholders (front matter `visuals: placeholder`): you may set a locked "
                    "value when a failing row needs it. Change only the numbers the row needs, and list each as "
                    "`placeholder: <file>: <old> -> <new>`; the owner confirms them later. ")
QUESTION = re.compile(r"\?|\bA:")   # a `(owner)` row with no question and no options asks nothing
STALE_FIND = re.compile(r"^BROKEN\s.*`find` occurs 0 times", re.M)   # the code moved since the mutation was written
MUTATE_TRIES = 3   # budget-skipped mutations rerun in the same step while each try skips fewer, up to this many tries
# 04-learnings §B, L49: a tag quoted in backticks is a mention, not a row.
DESIGNER_ROW = re.compile(r"(?<!`)\(owner\)(?!`)")
# 04-learnings §A, L52: an agent's "I assumed X still holds" was wrong and no one was asked. A reply line stating an
# assumption is an owner stop once the step is green; a phrase in backticks or quotes is a mention.
ASSUMED = re.compile(r"\b(?:I assumed|I(?:'m| am) assuming|assuming|I guessed|presumably|I took it that)\b", re.I)
# a `(owner)` row is a vote only when it names a locked kind of value; any other is a plain question (04-learnings §D)
LOCKED_ROW = (r"\b(?:sizes?|scales?|offsets?|positions?|fonts?|margins?|colou?rs?|px|pixels?|width|height|"
              r"separation|spacing)\b")
IMPACT_MAX = 40   # test functions listed in a brief; the rest are counted
PHRASE_STOP = {"per", "max", "min", "level", "levels", "time", "rate", "base", "new", "model", "change", "growth"}
CODE_MAP_CAP = 14000   # chars of code map per brief; past it the brief points at the command instead (§C, L53)
FIRST_MIN_SAVED = 20   # split a round only when the widened list adds at least this many tests (§C, L53)
STOP = {"a", "an", "the", "and", "or", "of", "to", "in", "on", "at", "is", "it", "its", "as", "by", "be", "for", "with",
        "from", "that", "this", "each", "every", "any", "no", "not", "than", "are", "one", "two", "stay", "stays",
        "owner", "owner", "item", "items", "test", "tests", "when", "only", "same", "way", "view", "views", "spec"}


# ---------------------------------------------------------------------------------------------- settings
def S(key, default=None):
    """A `goal.*` setting from project.json."""
    return project.get(f"goal.{key}", default)


def owners():
    """{label: {role, folders, kind}} in contract order: `kind` code (default) or test (exactly one). Default: one
    `maker` on src/ and the test owner `spec.test_owner` (shared with spec_lint) as `qa-verifier` on tests/."""
    if S("owners"):
        return dict(S("owners"))
    return {"Maker": DEFAULT_OWNERS["Maker"], project.get("spec.test_owner", "Tests"): DEFAULT_OWNERS["Verifier"]}


def code_owners():
    return [l for l, o in owners().items() if o.get("kind", "code") != "test"]


def qa():
    """The test owner's label, or None."""
    return next((l for l, o in owners().items() if o.get("kind") == "test"), None)


def role_of(label):
    return owners().get(label, {}).get("role", label)


def folders(label):
    return [f.rstrip("/") + "/" for f in owners().get(label, {}).get("folders", [])]


def folder_text(label):
    return " and ".join(f"`{f}`" for f in folders(label)) or "(no folder set)"


def critic():
    return S("critic_role", "critic")


def specs_rel():
    """The specs folder: `goal.specs_dir`, else the shared `spec.dir` (spec_lint, spec_factcheck)."""
    return S("specs_dir") or project.get("spec.dir", "specs")


def specs_dir():
    return ROOT / specs_rel()


def reports_dir():
    return ROOT / S("reports_dir", "reports/goal")


def build_paths():
    paths = S("build_paths")
    if paths:
        return list(paths)
    out = [f.rstrip("/") for l in owners() for f in folders(l)]
    return out + [specs_rel()]


def code_paths():
    return [f.rstrip("/") for l in code_owners() for f in folders(l)]


def weights():
    return {**WEIGHTS, **(S("weights") or {})}


def values():
    return {**VALUE, **(S("value") or {})}


def max_fix_rounds():
    return int(S("max_fix_rounds", MAX_FIX_ROUNDS))


def fix_max_turns():
    return int(S("fix_max_turns", FIX_MAX_TURNS))


def build_max_turns():
    return int(S("build_max_turns", BUILD_MAX_TURNS))


def rel(p):
    try:
        return Path(p).relative_to(ROOT).as_posix()
    except ValueError:
        return Path(p).as_posix()


def tok_text(u):
    t = (u or {}).get("tokens")
    return f"{t:,} tokens" if isinstance(t, int) else "tokens unknown"


def say(board, text):
    """Append to the board; --plan and --dry-run never write it (board is None)."""
    if board is not None:
        g.append(board, text)


def live_tag(text):
    fn = getattr(g, "set_live_tag", None)
    if fn:
        try:
            fn(text)
        except Exception:
            pass


def mutated_tests():
    """Every test named in an `expect` list of the mutations file (04-learnings §A, L50)."""
    path = stack.mutations_file()
    try:
        return {t for m in json.loads(path.read_text(encoding="utf-8")) for t in m.get("expect", [])}
    except (OSError, ValueError, AttributeError):
        return set()


def assumption_rows(said):
    """[(name, line)] for each reply line that states an assumption, across a step's rounds; `said` = [(owner, reply)]."""
    rows = []
    for who, reply in said:
        for line in reply.splitlines():
            if ASSUMED.search(re.sub(r"`[^`]*`|\"[^\"]*\"|“[^”]*”", "", line)):
                row = (who, line.strip().lstrip("-* "))
                if row not in rows:
                    rows.append(row)
    return rows


def factcheck_gate(spec_path):
    """(ok, message): the spec's claims about today's project are fact-checked for this exact text (§A, L52).
    Replaced in the tests. Refuses when the gate is on and spec_factcheck.py is not installed."""
    if not S("factcheck", True):
        return True, "fact-check gate off (goal.factcheck)"
    try:
        import spec_factcheck
    except ImportError:
        return False, ("spec_factcheck.py is not installed, so the spec's claims about the project are unchecked; "
                       "install it or set goal.factcheck to false")
    return spec_factcheck.gate(spec_path, ROOT)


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


def is_key(tok):
    return re.fullmatch(r"[a-z][a-z0-9]*(?:_[a-z0-9]+)+", tok) is not None


def is_name(tok):
    return re.fullmatch(r"[A-Z][a-z0-9]+(?:[A-Z][A-Za-z0-9]*)+", tok) is not None


def item_numbers(text):
    """Item numbers named in a line: "Item 2", "items 1 and 3", "Items 3–5", "Item 3: ... Item 4: ..."."""
    nums = []
    for m in re.finditer(r"\bitems?\s+(\d+(?:\s*(?:,|and|&|–|-|to)\s*\d+)*)", text, re.I):
        nums += [int(n) for n in re.findall(r"\d+", m.group(1))]
        for a, b in re.findall(r"(\d+)\s*(?:–|-|to)\s*(\d+)", m.group(1)):   # a range: "Items 3–5" was read as 3 only
            nums += list(range(int(a), int(b) + 1))
    return sorted(set(nums))


def section(text, title):
    m = re.search(rf"^## {re.escape(title)}\b.*?$(.*?)(?=^## |\Z)", text, re.M | re.S)
    return m.group(1) if m else ""


def front(text):
    m = re.match(r"---\n(.*?)\n---", text, re.S)
    return dict(re.findall(r"^(\w+):\s*(.*)$", m.group(1), re.M)) if m else {}


def config_marker():
    return S("spec.config_marker", "Config")


def parse_changes(body):
    """[(number, title, text)] of the numbered Changes, and the text of a top-level config paragraph."""
    changes, config, cur = [], "", None
    marker = re.escape(config_marker())
    for line in body.splitlines():
        m = re.match(r"^(\d+)\.\s+\*\*(.+?)\*\*(.*)$", line)
        if m:
            cur = [int(m.group(1)), m.group(2).strip(), line]
            changes.append(cur)
        elif re.match(rf"^\*\*{marker}\b", line):
            config, cur = line, None
        elif re.match(r"^\S", line):
            cur = None
        elif cur is not None and line.strip():
            cur[2] += "\n" + line
    return [tuple(c) for c in changes], config


def parse_contract(body):
    """{owner label: [lines]} for the configured owners; the test owner's lines carry the "Item N" header above them.
    A sub-bullet (indented deeper than its owner's first bullet) under a code owner is ("sub", text): it inherits its
    parent's items."""
    blocks, owner, indent, tester = {}, None, None, qa()
    for line in body.splitlines():
        m = re.match(r"^- \*\*(\w+)\b", line)
        if m:
            owner = m.group(1) if m.group(1) in owners() else None
            indent = None
            if owner:
                blocks.setdefault(owner, [])
                head = re.sub(r"^- \*\*\w+ \(`[^`]*`\):?\*\*:?,?\s*", "", line).strip()
                if owner == tester:
                    blocks[owner].append(("head", head))
                elif head:
                    blocks[owner].append(("line", head))
            continue
        if owner is None or not line.strip():
            continue
        s = line.strip()
        if s.startswith("- "):
            depth = len(line) - len(line.lstrip())
            indent = depth if indent is None else indent
            sub = depth > indent and owner != tester   # sub-bullets under "Items 3–5" were dropped
            blocks[owner].append(("sub" if sub else "line", s[2:]))
        elif owner == tester:
            blocks[owner].append(("head", s))
    return blocks


def match_items(text, changes):
    """Items a line belongs to: named ones, else the change(s) sharing the most content words (all on 0, the tied ones
    on a tie). A line about mutations proves every new test, so it covers every change."""
    numbers = [n for n, _, _ in changes]
    named = [n for n in item_numbers(text) if n in numbers]   # "report open item 6" is not a change of a 2-change spec
    if named:
        return named
    if re.search(r"\bmutations?\b", text, re.I):
        return numbers
    w = words(text)
    scores = {n: len(w & words(t)) for n, _, t in changes}
    best = max(scores.values(), default=0)
    top = [n for n, s in scores.items() if s == best]
    return top if best else [n for n, _, _ in changes]


def value_of(title, text):
    pats = {"playtest": r"play-?test", "housekeeping": r"housekeeping", **(S("value_patterns") or {})}
    first = text.splitlines()[0] if text else ""
    if re.search(pats["housekeeping"], title, re.I):
        return values()["housekeeping"]
    if re.search(pats["playtest"], first + " " + text, re.I):
        return values()["playtest"]
    return values()["feature"]


def new_goal(gid, kind, items, title, text, owners_=None, keys=None, value=None):
    return {"id": gid, "kind": kind, "items": items, "title": title, "text": text, "owners": list(owners_ or []),
            "keys": list(keys or []), "names": [], "lines": {}, "value": value or values()["feature"], "depends": [],
            "extra": {}}


def parse_spec(path):
    """The spec's goals: {id: goal}. Goal fields: id, kind, items, title, text, owners, keys, names, removed, extra,
    lines, value, depends."""
    text = Path(path).read_text(encoding="utf-8")
    meta = front(text)
    m = re.match(r"[\d.]+[a-z]?", Path(path).stem)
    version = meta.get("version") or (m.group(0) if m else Path(path).stem)
    changes, config = parse_changes(section(text, S("spec.changes_heading", "Changes")))
    contract = parse_contract(section(text, S("spec.contract_heading", "Contract")))
    cos, tester = code_owners(), qa()
    first_code = cos[0] if cos else None
    steps = {}   # "1.2a speed row (item 1)" -> {"a": [1]}
    for m in re.finditer(rf"\*\*{re.escape(version)}([a-z])\*\*[^(]*\(([^)]*)\)", text):
        steps[m.group(1)] = item_numbers(m.group(2))
    goals = {}
    for n, title, body in changes:
        goals[f"C{n}"] = new_goal(f"C{n}", "change", [n], title, body, value=value_of(title, body))
    # config keys: those inside a change belong to it; a top-level config paragraph's go to the change they name best
    marker = config_marker()
    for n, _, body in changes:
        if marker in body:
            goals[f"C{n}"]["keys"] += [t for t in backticked(body.split(marker, 1)[1]) if is_key(t)]
    loose = []
    for key in [t for t in backticked(config) if is_key(t)]:
        kw = words(key.replace("_", " "))
        scores = {n: len(kw & words(body)) for n, _, body in changes}
        best = max(scores.values(), default=0)
        top = [n for n, s in scores.items() if s == best]
        if best and len(top) == 1:
            goals[f"C{top[0]}"]["keys"].append(key)
        else:
            loose.append(key)
    if loose:
        goals["CFG"] = new_goal("CFG", "change", [], marker, config, [first_code] if first_code else [], loose)
    # extra evidence (stack.extra_names): a change's own go to it; a top-level one to the change quoting it, else CFG
    for n, _, body in changes:
        goals[f"C{n}"]["extra"] = stack.extra_names(body)
    for kind, names in stack.extra_names(config).items():
        for name in names:
            owner = next((f"C{n}" for n, _, body in changes if f'"{name}"' in body), None)
            if owner is None:
                goals.setdefault("CFG", new_goal("CFG", "change", [], marker, config,
                                                 [first_code] if first_code else []))
                owner = "CFG"
            lst = goals[owner].setdefault("extra", {}).setdefault(kind, [])
            if name not in lst:
                lst.append(name)
    handoff = False
    for owner in cos:
        parent = []
        for kind, line in contract.get(owner, []):
            nums = item_numbers(line)
            if kind == "line":
                parent = nums
            elif not nums and parent:   # a sub-bullet: its parent's item, or the one of them it matches best
                nums = parent if len(parent) == 1 else match_items(line, [c for c in changes if c[0] in parent])
            if owner == first_code and re.search(r"\bhandoff\b", line, re.I):
                handoff = True
                continue
            if not nums and re.search(r"config keys", line, re.I):
                nums = [n for n, *_ in changes if goals[f"C{n}"]["keys"]]
                if "CFG" in goals:
                    goals["CFG"]["lines"].setdefault(owner, []).append(line)
            for n in nums:
                if f"C{n}" in goals:
                    goal = goals[f"C{n}"]
                    goal["lines"].setdefault(owner, []).append(line)
                    if owner not in goal["owners"]:
                        goal["owners"].append(owner)
    for goal in goals.values():
        if goal["keys"] and first_code and first_code not in goal["owners"]:
            goal["owners"].insert(0, first_code)
        own = goal["text"] + " " + " ".join(l for ls in goal["lines"].values() for l in ls)
        sentences = re.split(r"(?<=[.;])\s", own)
        gone = {t for s in sentences if REMOVED.search(s) for t in backticked(s) if is_name(t)}
        # "Replaces ... the hand fix (`OldScroll` one-row height)": a name after replaces/supersedes goes
        gone |= {t for s in sentences for m in [REPLACES.search(s)] if m for t in backticked(s[m.end():]) if is_name(t)}
        goal["names"] = sorted({t for t in backticked(own) if is_name(t)} - gone)
        goal["removed"] = sorted(gone)
    if handoff:
        goals = {"H": new_goal("H", "handoff", [], f"Handoff ({first_code} to the other owners)",
                               "Any name changes are written first, as a handoff.", [first_code],
                               value=values()["housekeeping"]), **goals}
        for goal in goals.values():
            if goal["kind"] == "change" and any(o != first_code for o in goal["owners"]):
                goal["depends"].append("H")
    # the test owner: each line a test goal, on the item(s) it names, its "Item N" header, or the best keyword match
    counts, context = {}, None
    for kind, line in contract.get(tester, []) if tester else []:
        if kind == "head":
            context = item_numbers(line) or None
            body = re.sub(r"^Items?\s+\d+[^:]*:\s*", "", line) if context else line
            if not body or re.match(r"^Items?\s+\d+[^:]*:?\s*$", line) or re.search(r"measured (on|at)", line) \
                    and len(line) < 120:
                continue
            line = body
        items = context if context and not item_numbers(line) else match_items(line, changes)
        first = items[0] if len(items) == 1 else 0
        counts[first] = counts.get(first, 0) + 1
        gid = f"T{first}.{counts[first]}" if first else f"T.{counts[first]}"
        deps = [f"C{n}" for n in items if f"C{n}" in goals]
        val = values()["housekeeping"] if re.search(r"\bmutations?\b", line, re.I) else \
            max((goals[d]["value"] for d in deps), default=values()["feature"])   # mutations verify; they come last
        goals[gid] = new_goal(gid, "test", items, line[:70], line, [tester], value=val)
        goals[gid]["lines"] = {tester: [line]}
        goals[gid]["depends"] = deps
    return {"file": Path(path).name, "version": version, "status": meta.get("status", ""), "steps": steps,
            "goals": goals, "placeholders": meta.get("visuals", "").strip().lower() == "placeholder"}


# ---------------------------------------------------------------------------------------------- the scan
def scan(ledger_path=None):
    """What exists: stack.scan()'s evidence, the test marks, the handoff files and the goal ledger."""
    found = stack.scan()
    for k, v in (("keys", set()), ("names", set()), ("ignore", set()), ("groups", []), ("results", {}),
                 ("extra", {}), ("manual", set()), ("results_source", None)):
        found.setdefault(k, v)
    marks, vmarks = {}, {}
    for _, _, version, gid, test in stack.marks():   # marks: bare `goal <ID>`; vmarks: `goal <version> <ID>`
        if version:
            vmarks.setdefault(f"{version} {gid}", []).append(test)
        else:
            marks.setdefault(gid, []).append(test)
    found["marks"], found["vmarks"] = marks, vmarks
    d = specs_dir()
    found["handoff_text"] = {p.name: p.read_text(encoding="utf-8") for p in sorted(d.glob("*handoff*.md"))} \
        if d.is_dir() else {}
    found["handoffs"] = sorted(found["handoff_text"])
    ledger_path = Path(ledger_path) if ledger_path else reports_dir() / "ledger.json"
    found["ledger"] = json.loads(ledger_path.read_text(encoding="utf-8")) if ledger_path.is_file() else {}
    return found


def tests_for(spec, found, items):
    """Tests registered under a group comment for this spec, restricted to the given items when the comment says."""
    v, out = re.escape(spec["version"]), []
    for comment, tests in found.get("groups", []):
        m = re.match(rf"^{v}(?:([a-z])\b|\s|$)", comment)
        if not (spec["file"] in comment or m):
            continue
        named = item_numbers(comment)
        if not named and m and m.group(1):
            named = spec["steps"].get(m.group(1), [])
        if not items or not named or set(named) & set(items):
            out += tests
    return out


def gaps(spec, found):
    """Each goal's status (done | partial | missing), its evidence, and whether it is built and waits on its tests."""
    report = {}
    ledger = found["ledger"].get(spec["file"], {})
    questions = open_questions(spec, found)
    changes = [x for x in spec["goals"].values() if x["kind"] == "change" and x["items"]]
    for gid, goal in spec["goals"].items():
        ev = []
        for k in goal["keys"]:
            ev.append({"kind": "config", "name": k, "ok": k in found["keys"]})
        for nm in goal["names"]:
            if nm in found.get("ignore", set()):
                continue
            ev.append({"kind": "name", "name": nm, "ok": nm in found["names"]})
        for nm in goal.get("removed", []):
            ev.append({"kind": "name removed", "name": nm, "ok": nm not in found["names"]})
        for kind, names in goal.get("extra", {}).items():
            for nm in names:
                ev.append({"kind": kind, "name": nm, "ok": nm in found.get("extra", {}).get(kind, set())})
        if goal["kind"] == "handoff":
            hand = [h for h in found["handoffs"] if h.startswith(spec["version"])]
            ev.append({"kind": "handoff", "name": hand[0] if hand else f"{specs_rel()}/{spec['version']}"
                       "-handoff.md", "ok": bool(hand)})
        tests = []
        if goal["kind"] != "handoff":
            tests = tests_for(spec, found, goal["items"])
            tests += [t for t in found.get("vmarks", {}).get(f"{spec['version']} {gid}", []) if t not in tests]
        entry = ledger.get(gid, {})
        built = gid in ledger and "held" not in entry
        by_marks = False
        if goal["kind"] == "test" and not re.search(r"\bmutations?\b", goal["text"], re.I):
            # once this spec's tests carry `goal <ID>` marks, a line's evidence is its own marked tests: a batched
            # line under a group comment naming every item read as done with the others (04-learnings §A, L51)
            # bare marks count when they are this spec's registered tests (or the project registers none); a mark
            # naming this spec's version wins over bare ones
            mine, registry = set(tests_for(spec, found, [])), bool(found.get("groups"))
            marked = {k: [t for t in v if t in mine or not registry] for k, v in found.get("marks", {}).items()}
            for k, v in found.get("vmarks", {}).items():
                ver, _, mid = k.partition(" ")
                if ver == spec["version"]:
                    marked[mid] = list(v)
            if any(marked.get(x) for x, y in spec["goals"].items() if y["kind"] == "test"):
                tests, by_marks = marked.get(gid, []), True
        elif goal["kind"] == "test" and not tests:
            # a mutations line proves every new test: with no registry its evidence is every test marked for this spec
            tests = sorted({t for k, v in found.get("vmarks", {}).items() if k.partition(" ")[0] == spec["version"]
                            and spec["goals"].get(k.partition(" ")[2], {}).get("kind") == "test" for t in v})
        for t in tests:
            r = found["results"].get(t)
            ok = r == "PASS" or (r is None and t in found["manual"] and (built or not by_marks))
            ev.append({"kind": "test", "name": t, "ok": ok, "result": r or ("manual, the owner runs it"
                                                                           if t in found["manual"] else "not run")})
        held = entry.get("held") if entry.get("text") == text_hash(goal) else None   # a spec edit lifts the hold
        if built:
            ev.append({"kind": "ledger", "name": ledger[gid].get("commit") or ledger[gid].get("run", ""), "ok": True})
        present = [e for e in ev if e["ok"] or (e["kind"] == "test")]
        code = [e for e in ev if e["kind"] not in ("test", "ledger", "tests")]
        if goal["kind"] == "handoff":
            status = "done" if built or all(e["ok"] for e in code) else "missing"
        elif tests and all(e["ok"] for e in ev):
            status = "done"
        elif present or (code and any(e["ok"] for e in code)):
            status = "partial"
        else:
            status = "missing"
        # a test line added after the spec's tests were built shares its item's green tests: once the ledger holds a
        # test goal of the same single item, this one is done only when it is in the ledger too
        siblings = [x for x in ledger if x != gid and spec["goals"].get(x, {}).get("kind") == "test"
                    and spec["goals"][x]["items"] == goal["items"]]
        if goal["kind"] == "test" and status == "done" and not built and len(goal["items"]) == 1 and siblings:
            status = "partial"
            ev.append({"kind": "ledger", "name": "not built: its item's tests predate this line", "ok": False})
        # only the ledger says a change was built: a name it uses may predate it. A built goal whose tests are red
        # waits too: rebuilding it would send the agents back over work already written
        waits = status == "partial" and goal["kind"] in ("change", "test") and built
        asks = [q for q in questions if goal["kind"] == "change" and set(q[0]) & set(goal["items"])
                and len(q[0]) < len(changes)]
        report[gid] = {"status": status, "evidence": ev, "built": built, "waits_on_tests": waits,
                       "questions": [q[1] for q in asks] + ([held] if held else []),
                       "ambiguous": (bool(AMBIGUOUS.search(goal["text"])) or bool(asks) or bool(held))
                                    and status != "done"}
    # 04-learnings §H, L63: a built change goal with no tests of its own and every other check green is proven by the
    # spec's test goals: done once all of them are done, so the run can close
    tests_done = [r["status"] == "done" for x, r in report.items() if spec["goals"][x]["kind"] == "test"]
    if tests_done and all(tests_done):
        for gid, r in report.items():
            if (spec["goals"][gid]["kind"] == "change" and r["built"] and r["status"] == "partial"
                    and not r["questions"] and all(e["ok"] for e in r["evidence"])
                    and not any(e["kind"] == "test" for e in r["evidence"])):
                r["evidence"].append({"kind": "tests", "name": "every test goal of the spec is done", "ok": True})
                r.update(status="done", waits_on_tests=False, ambiguous=False)
    return report


def open_questions(spec, found):
    """[(items, question)] from the open-questions section of this version's handoff (they stop a goal). The owner
    answers by editing the question out, or marking it "(answered"."""
    changes = [(x["items"][0], x["title"], x["text"]) for x in spec["goals"].values() if x["kind"] == "change"
               and x["items"]]
    out = []
    for name, text in found.get("handoff_text", {}).items():
        if not name.startswith(spec["version"]):
            continue
        for q in re.findall(r"^\d+\.\s+(.+)$", section(text, S("spec.questions_heading", "Open questions")), re.M):
            if "(answered" not in q.lower():
                out.append((match_items(q, changes), q.strip()))
    return out


# ---------------------------------------------------------------------------------------------- scoring
def owner_costs(rows):
    """Average usage per run for each owner, from the run log rows (`agent` = "Label (role)"); owners with no rows
    get `goal.owner_cost` (default 0)."""
    sums = {}
    for r in rows:
        name = (r.get("agent") or "").split(" (")[0]
        if name not in owners():
            continue
        try:
            d = float(r["five_hour_after"]) - float(r["five_hour_before"])
        except (KeyError, TypeError, ValueError):
            continue
        if d >= 0:
            sums.setdefault(name, []).append(d)
    out = {n: sum(v) / len(v) for n, v in sums.items()}
    for n in owners():
        out.setdefault(n, float(S("owner_cost", 0.0)))
    return out


def priority_score(goal, report, goals=None, costs=None):
    """(score, factors) for one goal. goals: all goals (for unblocks), report: gaps(), costs: owner_costs()."""
    goals, costs = goals or {}, costs or {}
    blocked = [d for d in goal["depends"] if report.get(d, {}).get("status") == "missing"]
    factors = {
        "unblocks": sum(1 for o in goals.values() if goal["id"] in o["depends"]
                        and report.get(o["id"], {}).get("status") != "done"),
        "value": goal["value"],
        "cost": round(sum(costs.get(o, 0) for o in goal["owners"]) / COST_UNIT, 2),
        "ready": 0 if blocked else 1,
    }
    w = weights()
    raw = sum(w[k] * factors[k] for k in w if k in factors)
    factors["blocked_by"] = blocked
    return round(factors["ready"] * raw, 2), factors


def order(spec, report, costs):
    """The buildable goals, best first, each with its score and factors; ambiguous goals are listed apart."""
    ranked, ambiguous = [], []
    for gid, goal in spec["goals"].items():
        r = report[gid]
        if r["status"] == "done" or r["waits_on_tests"]:
            continue
        if r["ambiguous"]:
            ambiguous.append(gid)
            continue
        score, f = priority_score(goal, report, spec["goals"], costs)
        ranked.append({"id": gid, "score": score, "factors": f})
    kind = {"handoff": 0, "change": 1, "test": 2}
    ranked.sort(key=lambda x: (-x["score"], kind[spec["goals"][x["id"]]["kind"]], x["id"]))
    return ranked, ambiguous


def why(spec, entry):
    f, goal = entry["factors"], spec["goals"][entry["id"]]
    if not f["ready"]:
        return "waits on " + ", ".join(f["blocked_by"])
    bits = []
    if f["unblocks"]:
        bits.append(f"{f['unblocks']} goal(s) wait on it")
    v = values()
    bits.append({v["playtest"]: "play-test fix", v["feature"]: "owner feature",
                 v["housekeeping"]: "housekeeping/handoff"}.get(goal["value"], f"value {goal['value']}"))
    bits.append(f"cost {f['cost']} ({', '.join(goal['owners'])})")
    return "; ".join(bits)


# ---------------------------------------------------------------------------------------------- the blackboard
def gaps_table(spec, report, only=None):
    rows = ["| Goal | Kind | Owners | Status | Evidence |", "|---|---|---|---|---|"]
    for gid, goal in spec["goals"].items():
        if only is not None and gid not in only:
            continue
        r = report[gid]
        ev = ", ".join(f"{'✓' if e['ok'] else '✗'} {e['kind']} {e['name']}" + (f" ({e['result']})" if e.get("result")
                       and e["result"] != "PASS" else "") for e in r["evidence"]) or "none found"
        if len(ev) > 300:
            ok = sum(e["ok"] for e in r["evidence"])
            ev = f"{ok}/{len(r['evidence'])} present: " + ev[:240] + " ..."
        status = r["status"] + (" (built, waits on its tests)" if r["waits_on_tests"] else "") + \
            (" AMBIGUOUS" if r["ambiguous"] else "")
        rows.append(f"| {gid} {goal['title'][:60]} | {goal['kind']} | {', '.join(goal['owners']) or '-'} | {status} | {ev} |")
    return "\n".join(rows)


def scores_table(spec, ranked, only=None):
    rows = ["| Rank | Goal | Score | unblocks | value | cost | ready | Why |", "|---|---|---|---|---|---|---|---|"]
    for i, e in enumerate(ranked, 1):
        if only is not None and e["id"] not in only:
            continue
        f = e["factors"]
        rows.append(f"| {i} | {e['id']} {spec['goals'][e['id']]['title'][:50]} | {e['score']} | {f['unblocks']} | "
                    f"{f['value']} | {f['cost']} | {f['ready']} | {why(spec, e)} |")
    w = ", ".join(f"{k} {v:+}" for k, v in weights().items())
    return "\n".join(rows) + f"\n\nWeights: {w}; score = ready × Σ weight × factor."


def now():
    return datetime.datetime.now().astimezone().isoformat(timespec="seconds")


def write_gaps(folder, spec, found, report, ranked, ambiguous):
    folder.mkdir(parents=True, exist_ok=True)
    data = {"spec": spec["file"], "version": spec["version"], "at": now(), "results": found.get("results_source"),
            "goals": {gid: {**{k: spec["goals"][gid][k] for k in ("kind", "title", "owners", "items", "depends")},
                            **report[gid]} for gid in spec["goals"]},
            "order": ranked, "ambiguous": ambiguous}
    (folder / "gaps.json").write_text(json.dumps(data, indent=1, ensure_ascii=False), encoding="utf-8")


def board_start(board, spec, run, command):
    """Open the run's board on its first build (or --accept) invocation; True if it already existed."""
    if board.is_file():
        return True
    g.board_start(board, {"spec": spec["file"], "version": spec["version"], "run": run,
                          "started": datetime.date.today()}, f"Goal loop: {spec['file']} (run {run})",
                  f"Build what `{specs_rel()}/{spec['file']}` (version {spec['version']}) asks for that the "
                  f"project lacks. Loop: `_tools/goal_agent.py`.\n\nCommand: `{command}`")
    return False


def pass_state(report, ranked):
    """What a pass row shows, per goal: the diff-only passes compare this with the last pass on the board."""
    rows = {gid: {"gap": [r["status"], r["waits_on_tests"], r["ambiguous"],
                          [[e["kind"], e["name"], e["ok"], e.get("result")] for e in r["evidence"]]]}
            for gid, r in report.items()}
    for e in ranked:
        rows[e["id"]]["score"] = [e["score"], e["factors"]]
    return rows


def plan_pass(spec, folder, board, costs, n):
    """One scan-gaps-score pass: returns (report, ranked, ambiguous) and writes gaps.json. On a build run it also
    writes the pass to the blackboard: in full the first time, then only the rows that changed since the last pass
    on the board (kept in blackboard.pass.json, since --plan rewrites gaps.json without touching the board)."""
    found = scan()
    report = gaps(spec, found)
    ranked, ambiguous = order(spec, report, costs)
    write_gaps(folder, spec, found, report, ranked, ambiguous)
    if board is None:
        return report, ranked, ambiguous
    state, side = pass_state(report, ranked), board.with_name(f"{board.stem}.pass.json")
    last = json.loads(side.read_text(encoding="utf-8")) if side.is_file() else None
    side.write_text(json.dumps(state, ensure_ascii=False), encoding="utf-8")
    done = sum(r["status"] == "done" for r in report.values())
    head = (f"\n## Pass {n}: scan ({now()})\n\nTest results from `{found.get('results_source') or 'nowhere yet'}`. "
            f"{done} of {len(report)} goals done.")
    if last is None:
        say(board, f"{head}\n\n### Gaps\n\n{gaps_table(spec, report)}\n\n"
                   f"### Order\n\n{scores_table(spec, ranked) if ranked else 'Nothing left to build.'}\n")
    else:
        gap = {gid for gid in state if state[gid]["gap"] != last.get(gid, {}).get("gap")}
        score = {gid for gid in state if state[gid].get("score") != last.get(gid, {}).get("score")}
        body = (f"\n\n### Gaps changed ({len(gap)} of {len(report)})\n\n{gaps_table(spec, report, gap)}" if gap
                else "\n\nNo gap changed.")
        body += (f"\n\n### Order: new or rescored ({len(score & {e['id'] for e in ranked})} of {len(ranked)})\n\n"
                 f"{scores_table(spec, ranked, score)}" if score & {e["id"] for e in ranked} else
                 "\n\nNo score changed." if ranked else "\n\nNothing left to build.")
        say(board, f"{head} Only what changed since the last pass is shown.{body}\n")
    if ambiguous:
        say(board, "\n### Ambiguous (not scored; built after the owner answers)\n\n" + "\n".join(
            f"- {a}: {spec['goals'][a]['title']}" + "".join(f"\n  - Question: {q}" for q in report[a]["questions"])
            for a in ambiguous) + "\n")
    return report, ranked, ambiguous


# ---------------------------------------------------------------------------------------------- briefs
def spec_slice(spec, goal):
    """The spec text an agent needs for one goal: the change(s) it touches."""
    parts = []
    for n in goal["items"]:
        c = spec["goals"].get(f"C{n}")
        if c:
            parts.append(c["text"])
    if goal["kind"] == "change" and goal["id"] == "CFG":
        parts.append(goal["text"])
    return "\n\n".join(parts)


def code_help(goal):
    """The code map sliced to the goal's names (stack.code_map), and the recipes pointer (`goal.recipes`), so an
    agent reads one slice instead of grepping every file for its API (04-learnings §C, L53)."""
    names = impact_tokens(goal)
    recipes = S("recipes")
    recipe = (f"\n\nRecipes: `{recipes}` says how to add what the project already has. Follow the one that fits "
              f"instead of working it out again." if recipes and (ROOT / recipes).is_file() else "")
    text = stack.code_map(names) if names else ""
    if not text:
        return recipe
    if len(text) > CODE_MAP_CAP:
        return f"{recipe}\n\nCode map: too long to inline; run the project's code map for {', '.join(names[:12])}."
    return f"{recipe}\n\nCode map of this goal's names. Read it first; open a file only for the lines you change.\n\n{text}"


def answers_rule():
    srcs = S("answer_sources") or []
    if not srcs:
        return ""
    return ("Before writing any `(owner)` row, look for the answer in " + ", ".join(f"`{s}`" for s in srcs)
            + ": if one answers it, apply that answer and cite the file. If the topic is already a listed open item, "
              "build the placeholder, name the item and go on; it is not a question. ")


def locked_rule(spec):
    """The locked-value paragraph of a code owner's brief: minimums, then placeholder or vote (empty when unset)."""
    lv = S("locked_values") or {}
    if not lv.get("regex"):
        return S("brief_rules.maker", "")
    mins = lv.get("minimums_rule", "")
    body = PLACEHOLDER_RULE if spec.get("placeholders") else LOCKED_RULE.format(label=lv.get("label", "locked values"))
    return S("brief_rules.maker", "") + mins + body


def briefs(spec, goal, batch, run, branch):
    """{owner label: prompt} for the step that builds goal (and, for tests, the batch of sibling test goals)."""
    process = S("process_doc", "AGENTS.md")
    head = (f"Goal loop run `{run}`, spec `{specs_rel()}/{spec['file']}`, goal "
            f"{', '.join(b['id'] for b in batch)}. Work in the main folder on branch `{branch}`; do not commit, switch "
            f"branch or edit outside your folder. Follow `{process}`. Read only the spec text below, not the whole "
            f"spec.\n\n")
    tail = "\n\nReply in at most 150 words: files changed, names used, open questions."
    handoff = [h for h in scan_handoffs() if h.startswith(spec["version"])]
    hand_ref = f"Handoff: `{specs_rel()}/{handoff[0]}` (read it first).\n" if handoff else ""
    tester, cos = qa(), code_owners()
    out = {}
    if goal["kind"] == "handoff":
        others = [x for x in spec["goals"].values() if x["kind"] == "change"
                  and any(o != goal["owners"][0] for o in x["owners"])]
        text = "\n\n".join(f"Change {c['items'][0]}: {c['text']}\nOther owners' lines: " + " / ".join(
            l for o, ls in c["lines"].items() if o != goal["owners"][0] for l in ls) for c in others)
        out[goal["owners"][0]] = head + (
            f"Write the handoff `{specs_rel()}/{spec['version']}-handoff.md`: every name the other owners "
            f"must add, rename, move or remove for the changes below, with exact names and where they live, and the "
            f"names your code will look up. List anything the spec leaves open under `## Open questions` as a "
            f"numbered list. Read the files you need; write no code yet.\n\n{text}") + tail
        return out
    if goal["kind"] == "test":
        if not tester:
            return out
        lines = "\n".join(f"- {b['id']}: {b['text']}" for b in batch)
        mark = S("mark_comment", "#")
        out[tester] = head + (
            f"Write the tests for these contract lines, from the spec, not the code: every expected number read from "
            f"the config. On the line just above each new test function, write `{mark} goal {spec['version']} <ID>` "
            f"with the contract line's ID below (the loop maps tests to lines by it). Add a mutation per new test to "
            f"the mutations file if the project has one. Do not run the tests, mutations or other scripts: the loop "
            f"runs every check right after you (scripts run on the script-runner role, not yours). A failing test is "
            f"a finding: report it, never bend the test to the code."
            + S("brief_rules.qa", QA_CHECKLIST) + S("brief_rules.tests", TEST_RULES)
            + (" A line saying \"shown failing on the current build\" is a bug the owner saw: its test must fail on "
               "this build, on the check that shows the bug (a crash or setup error does not count); if it passes, it "
               "does not reproduce the bug. Where the line or spec text says what stays (keep, only, not, as before), "
               "also write a keep test that pins each named thing at its current value, so a fix that moves it fails."
               if any(FAIL_FIRST.search(b["text"]) for b in batch) else "")
            + f"\n\nContract lines:\n{lines}\n\nSpec text:\n{spec_slice(spec, goal)}\n{hand_ref}") + tail
        return out
    for owner in goal["owners"]:
        if owner == tester or owner not in owners():
            continue
        lines = "\n".join(f"- {l}" for l in goal["lines"].get(owner, []))
        keys = (f"\nConfig keys of this goal (in the project's config, marked as placeholders): "
                f"{', '.join(goal['keys'])}." if goal["keys"] and owner == (cos[0] if cos else None) else "")
        par = [o for o in goal["owners"] if o != owner and o != tester]
        other = f"{', '.join(par)} work(s) on {', '.join(folder_text(o) for o in par)} in parallel; the handoff is " \
                f"your contract. " if par else ""
        out[owner] = head + (
            f"Build your part ({folder_text(owner)}) of this change. {other}{locked_rule(spec)}{answers_rule()}{keys}\n"
            f"{hand_ref}\nYour contract lines:\n{lines}\n\nSpec text:\n{spec_slice(spec, goal)}{code_help(goal)}") + tail
    rows = test_impact(goal)
    if rows and tester:   # stale tests are updated beside the build, from the spec, not found red in fix rounds (L39)
        out[tester] = head + (
            f"The code owners are building this change in parallel ({', '.join(goal['owners'])}). These existing "
            f"tests read names it touches:\n{impact_text(rows)}\n\nFor each, compare what it expects with the spec "
            f"text below. Update only a test whose expectation this change replaces (a flow step it now takes "
            f"differently, a name it renames or removes, a value it changes), and quote the spec line in a comment "
            f"beside it; most names on the list are only read, so leave those tests as they are. Change no "
            f"expectation the spec does not change, and write no new tests (the contract lines do that). Do not run "
            f"the tests: the loop runs them after the build."
            + S("brief_rules.tests", TEST_RULES) + f"\n\nSpec text:\n{spec_slice(spec, goal)}") + tail
    return out


def impact_tokens(goal):
    """The names a change touches that a test could read: its names (kept and removed), config keys, and the backticked
    code names in its text and contract lines (snake_case, UPPER_CASE, CamelCase)."""
    own = goal["text"] + " " + " ".join(l for ls in goal["lines"].values() for l in ls)
    toks = set(goal["names"]) | set(goal.get("removed", [])) | set(goal["keys"])
    for t in (w for span in backticked(own) for w in re.findall(r"[A-Za-z_]\w*", span)):   # a formula holds several
        if is_key(t.lstrip("_")) or is_name(t) or re.fullmatch(r"[A-Z][A-Z0-9_]{3,}", t):
            toks.add(t)
    return sorted(toks)


def impact_phrases(goal):
    """Two-word phrases of the change's title and text, as identifier parts: "the second stop" -> second_stop and
    SecondStop. Tests broke through names the spec wrote only in words (04-learnings §A, L39)."""
    out = set()
    prose = re.sub(r"`[^`]*`", ".", goal["title"] + ". " + goal["text"])   # code names are impact_tokens' job
    for part in re.split(r"[^\w\s']+|_", prose.lower()):
        ws = re.findall(r"[a-z']+", part)
        for a, b in zip(ws, ws[1:]):
            if min(len(a), len(b)) >= 3 and not {a, b} & (STOP | PHRASE_STOP) and "'" not in a + b:
                out.add(f"{a}_{b}")
    return sorted(out)


def test_impact(goal):
    """[(file, function, suite, [names])]: existing tests that read what the change touches (stack.test_impact)."""
    toks, phrases = impact_tokens(goal), impact_phrases(goal)
    if not (toks or phrases):
        return []
    return stack.test_impact(toks, phrases)


def impact_suites(rows):
    """The extra suites a change's impact list reaches: run with the tests in that step's check."""
    return sorted({s for _, _, s, _ in rows if s != "unit"})


def impact_text(rows):
    """The impact list for a brief: one line per file, its functions with the names each reads."""
    by_file = {}
    for f, fn, suite, ts in rows[:IMPACT_MAX]:
        by_file.setdefault((f, suite), []).append(f"`{fn}` ({', '.join(ts)})")
    more = f"\n- and {len(rows) - IMPACT_MAX} more functions" if len(rows) > IMPACT_MAX else ""
    return "\n".join(f"- `{f}` [{suite}]: " + ", ".join(fns) for (f, suite), fns in by_file.items()) + more


# ---------------------------------------------------------------------------------------------- change impact (L42)
def diff_lines(diff):
    """(new-side line numbers a `git diff -U0` touches, the texts of its added and removed lines); None: no hunk."""
    nums, texts, seen = set(), [], False
    for line in diff.splitlines():
        m = re.match(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@", line)
        if m:
            seen = True
            start, n = int(m.group(1)), int(m.group(2)) if m.group(2) is not None else 1
            nums.update(range(start, start + n) if n else {max(start, 1), start + 1})
        elif seen and line[:1] in "+-" and not line.startswith(("+++", "---")):
            texts.append(line[1:])
    return (nums, texts) if seen else None


def skip_path(path):
    reports = S("reports_dir", "reports/goal").split("/")[0] + "/"
    return path.startswith(reports) or path.endswith(tuple(S("ignore_suffixes", []) or ["\0"]))


def change_snapshot():
    """{path: [content hash, untracked]} of the uncommitted build files; a step's changes are the difference from its
    start (step_changes())."""
    out = {}
    for row in git("status", "--porcelain", "--untracked-files=all", "--", *build_paths())[1].splitlines():
        path = row[3:].strip().strip('"').split(" -> ")[-1]
        if not path or skip_path(path):
            continue
        f = ROOT / path
        out[path] = [hashlib.sha1(f.read_bytes()).hexdigest() if f.is_file() else "deleted", row.startswith("??")]
    return out


def step_changes(start):
    """{path: untracked} of each file whose state differs from the step's start snapshot (changed, new or reverted)."""
    now_ = change_snapshot()
    return {p: (now_.get(p) or [None, False])[1] for p in set(now_) | set(start) if now_.get(p) != start.get(p)}


def file_diff(path):
    """The file's `git diff -U0` against HEAD (replaced by a fake in the tests)."""
    return git("diff", "-U0", "HEAD", "--", path)[1]


def change_impact(changes):
    """What a round runs for the files the step changed ({path: untracked}): stack.change_impact with each tracked
    file's changed lines (git diff) or None for a new file."""
    detail = {}
    for path, untracked in (changes or {}).items():
        touched = None if untracked else diff_lines(file_diff(path))
        detail[path] = {"untracked": untracked, "lines": touched[1] if touched else None}
    return stack.change_impact(detail)


def tests_line(own, impact, last, focus):
    """The board's record of which tests a round runs and why, so a missed impact can be traced (§C, L42)."""
    names = lambda ts: ", ".join(f"`{t}`" for t in sorted(ts))
    parts = [f"own ({len(own)}): {names(own)}"] if own else []
    by_why = {}
    for t, whys in impact["tests"].items():
        for w in whys:
            by_why.setdefault(w, set()).add(t)
    parts += [f"{w} ({len(ts)}): {names(ts)}" for w, ts in sorted(by_why.items())]
    parts += [f"last failures ({len(last)}): {names(last)}"] if last else []
    text = (f"- Tests this round ({len(focus)}): " + "; ".join(parts) if focus else
            "- Tests this round: none (no test is the goal's own or reads what the step changed); the end-of-run full "
            "suite runs them")
    text += "".join(f"; suite `{s}` ({w})" for s, w in sorted(impact["suites"].items()))
    text += "".join(f"\n- Impact widened: no test reads the changed names of `{p}`; ran the tests reading any name "
                    f"it defines" for p in impact.get("widened", []))
    text += "".join(f"\n- No test reads `{p}`: covered only by the end-of-run full suite" for p in impact["uncovered"])
    return text + "\n"


def scan_handoffs():
    d = specs_dir()
    return sorted(p.name for p in d.glob("*handoff*.md")) if d.is_dir() else []


# ---------------------------------------------------------------------------------------------- agents and commands
def run_agent(agent, prompt, max_turns=None):
    """One fresh headless agent (generate.run_agent -> agent_runner); the critic reads only. Replaced in the tests."""
    tools = {**DEFAULT_TOOLS, **(S("agent_tools") or {})}
    return g.run_agent(agent, prompt, tools=tools["read"] if agent == critic() else tools["build"], max_turns=max_turns)


class Transient(Exception):
    """An agent call failed twice on a network or API error: the run pauses (resumable); it did not fail."""


def is_transient(e):
    for mod in (g, sys.modules.get("agent_runner")):
        cls = getattr(mod, "Transient", None) if mod else None
        if isinstance(cls, type) and isinstance(e, cls):
            return True
    return bool(re.search(project.get("agent_runner.transient_regex") or TRANSIENT, str(e), re.I))


def agent_once_more(owner, prompt, board, **kw):
    """run_agent for an owner label (or a role id), retried once on a transient API or network error; a second one
    raises Transient, which pauses the run (a run once ended `failed` on a DNS error)."""
    agent = role_of(owner)
    try:
        return run_agent(agent, prompt, **kw)
    except g.AgentError as e:
        if not is_transient(e):
            raise
        say(board, f"\n**{owner}:** transient error ({e}); retrying once\n")
    try:
        return run_agent(agent, prompt, **kw)
    except g.AgentError as e:
        if is_transient(e):
            raise Transient(f"{owner}: {e}") from e
        raise


def cmd_label(cmd):
    """The live view's name for a command ("run_tests unit", "git commit"), or "" for a quick git read."""
    if cmd and cmd[0] == "git":
        return f"git {cmd[1]}" if len(cmd) > 1 and cmd[1] in ("commit", "push", "merge") else ""
    for i, c in enumerate(cmd):
        if str(c).endswith(".py"):
            args = [a for a in cmd[i + 1:i + 4] if not str(a).startswith("-") and "=" not in str(a)]
            return " ".join([Path(c).stem, *map(str, args)])[:40]
    return Path(str(cmd[0])).stem if cmd else ""


def run_cmd(cmd, env=None, timeout=3600):
    """(exit code, output) of one check command, run from the repo root. Replaced by a fake in the tests. Each one but
    a quick git read shows in the live view while it runs, if generate.py has one (a silent run looked stalled)."""
    label, live = cmd_label(cmd), getattr(g, "live", None)
    key = None
    if label and live is not None:
        try:
            key = live.start(label)
        except Exception:
            key = None
    began, code = datetime.datetime.now(), 1
    try:
        p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
                           env={**os.environ, **(env or {})}, timeout=timeout)
        code = p.returncode
        return p.returncode, (p.stdout + p.stderr)
    except subprocess.TimeoutExpired:
        code = 124
        return 124, f"timed out after {timeout} s"
    except OSError as e:
        code = 127
        return 127, f"could not run {cmd[0]}: {e}"
    finally:
        if key:
            try:
                live.end(key, label, "PASS" if code == 0 else f"exit {code}", ok=code == 0,
                         seconds=int((datetime.datetime.now() - began).total_seconds()))
            except Exception:
                pass


stack.run = lambda cmd, env=None, timeout=3600: run_cmd(cmd, env=env, timeout=timeout)   # the tests' seam, late-bound


def budget_ok(agent):
    """The budget guard for a headless call, when one is installed (`budget_guard.py`, a tool adapter): (ok, message).
    Without one every call is allowed and the board says so. A guard that crashes allows the call (fail-open, so a
    broken reading never stops a run) and the board says why."""
    try:
        import budget_guard
    except ImportError:
        return True, "allow (no budget guard installed)"
    try:
        if budget_guard.overridden():
            return True, "override"
        reading = budget_guard.latest()
        verdict, msg = budget_guard.decide(reading, agent, slack=budget_guard.week_slack())
        return verdict != "deny", (msg or "allow")
    except Exception as e:   # fail-open: an unreadable usage reading is not a reason to stop building
        return True, f"allow (budget guard error: {type(e).__name__})"


def git(*args):
    return run_cmd(["git", *args])


def summary_of(output, n=12):
    return stack.summary_of(output, n)


# ---------------------------------------------------------------------------------------------- checks
def checks(spec, goal, base):
    """The check commands for a step, in order: [(label, cmd, env, owner, gate)]. `tests` (cmd None) is run through
    stack.run_tests; `mutations` follows new tests when the project has a mutation command."""
    ctx = {"version": spec["version"], "goal": goal["id"], "base": base,
           "slug": f"{spec['version']}-goal-{goal['id']}".lower()}
    extra = stack.checks(goal["kind"], goal["owners"], ctx)
    out = [c for c in extra if c[4]] + [("tests", None, None, None, True)] + [c for c in extra if not c[4]]
    if goal["kind"] == "test" and stack.mutate_cmd(since=base) is not None:
        out.append(("mutations", stack.mutate_cmd(since=base), None, None, False))
    return out


def mutate_skipped(out):
    """The mutations the mutation check did not start (`SKIPPED (budget) <name>` lines)."""
    return re.findall(r"^SKIPPED \(budget\) (.+?)\s*$", out, re.M)


def side_store(folder, name, goal_id, value=None, empty=None):
    path = folder / name
    data = json.loads(path.read_text(encoding="utf-8")) if path.is_file() else {}
    if value is None:
        return data.get(goal_id, empty)
    data[goal_id] = value
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps({k: v for k, v in data.items() if v}, indent=1), encoding="utf-8")
    return value


def skipped_store(folder, goal_id, names=None):
    """The goal's skipped mutation names in the run folder's mutations-skipped.json: read (names None) or write."""
    return side_store(folder, "mutations-skipped.json", goal_id, names, [])


def pending_store(folder, goal_id, states=None):
    """The build files a step changed so far, {path: sha1}, in the run folder's pending-work.json: read (states None,
    `{}` if none) or write (`{}` removes the goal). A rerun after a kill commits them if nothing moved since."""
    return side_store(folder, "pending-work.json", goal_id, states, {})


def tree_state(paths=None):
    """The build folders' uncommitted state; the same before and after a step means the agents changed nothing."""
    paths = paths or build_paths()
    return git("status", "--porcelain", "--", *paths)[1] + git("diff", "HEAD", "--", *paths)[1]


def marked_tests(goal_id, version=None):
    """Test functions marked `goal <id>` above them. Goal ids repeat across specs, so a `goal <version> <id>` mark for
    this spec's version wins over bare `goal <id>` marks (04-learnings §A, L51), and a bare mark counts only when written
    after this spec arrived (§A, L62)."""
    rows = stack.marks()
    if version:
        out = [t for _, _, v, gid, t in rows if v == version and gid == goal_id]
        if out:
            return out
    return [t for path, line, v, gid, t in rows if v is None and gid == goal_id
            and (not version or bare_mark_is_new(path, line, version))]


_SPEC_BASE = {}


def bare_mark_is_new(path, lineno, version):
    """True when line `lineno` of `path` is uncommitted or was committed after this version's spec file was first
    added (or after its run's first `<version> goal` commit); old specs reuse the same goal ids (T1.1, T7.1 ...), so
    their bare marks must not count (04-learnings §A, L62)."""
    if version not in _SPEC_BASE:
        specs = sorted(specs_dir().glob(f"{version}-*.md")) if specs_dir().is_dir() else []
        shas = lambda r: r[1].split() if r[0] == 0 else []   # no git history (or no repo): no base
        added = shas(git("log", "--diff-filter=A", "--format=%H", "--", rel(specs[0]))) if specs else []
        first_goal = shas(git("log", "--reverse", "--format=%H", "-E", f"--grep=^{re.escape(version)} goal "))
        _SPEC_BASE[version] = first_goal[0] if first_goal else (added[-1] if added else None)
    base = _SPEC_BASE[version]
    if base is None:   # no committed spec to compare with: keep the old behaviour
        return True
    sha = (git("blame", "--porcelain", "-L", f"{lineno},{lineno}", "--", path)[1].split() or ["0"])[0]
    if set(sha) <= {"0"}:   # not committed yet: written in this run
        return True
    if other_version(git("log", "-1", "--format=%s", sha)[1], version):
        return False
    return run_cmd(["git", "merge-base", "--is-ancestor", base, sha])[0] == 0


def other_version(subject, version):
    """Pure: True when a commit subject starts with another spec's version (`1.4 goal T3.1: ...` for 1.5). Specs can be
    written ahead, so an older spec's marks were committed after a newer spec arrived. A shorter parent version
    (`1 checkpoint`) is not another version."""
    m = re.match(r"\s*(\d+\.\d+(?:\.\d+)?)\s", subject or "")
    return bool(m) and m.group(1) != version and not version.startswith(m.group(1) + ".")


def run_tests_once_more(names, suites, board, label):
    """A test run, rerun once when it timed out with no failing test (§A, L41: two fix rounds lost to a timeout cap).
    Returns (code, output, paused): paused when the rerun timed out too; code None when tests are not configured."""
    code, out = stack.run_tests(names, suites)
    if code is None or not (code and stack.timed_out(out)):
        return code, out, False
    say(board, f"- Check `{label}`: TIMEOUT with no failing test; retrying once\n")
    code, out = stack.run_tests(names, suites)
    if not (code and stack.timed_out(out)):
        return code, out, False
    say(board, f"- Check `{label}`: TIMEOUT again\n\n```\n{summary_of(out)}\n```\n\n**Paused:** `{label}` timed out "
               f"twice with no failing test: the suite outgrew the runner's timeout (or a test hangs), which is not a "
               f"code bug, so no fix round was started. Raise `tests.timeout_s` if the suite only grew, then run the "
               f"same command again to resume.\n")
    return code, out, True


def own_first(own, prev_failed, wrote, focus):
    """The tests a round runs first, alone: the goal's own, last round's failures and the tests the step wrote. The
    rest of `focus` runs only once these pass. [] when splitting would save little (§C, L53)."""
    first = sorted((set(own) | set(prev_failed) | set(wrote)) & set(focus))
    return first if first and len(focus) - len(first) >= FIRST_MIN_SAVED else []


def run_tests_first_then_rest(focus, first, suites, board, label):
    """With `first`, run those tests alone, and the rest with the suites only when that passes; a red first part is the
    round's result, so a fix round starts sooner. Returns run_tests_once_more's (code, output, paused)."""
    if not first:
        return run_tests_once_more(focus, suites, board, label)
    say(board, f"- Tests first: the {len(first)} own, written or last-failed tests alone; the other "
               f"{len(focus) - len(first)} and the extra suites only if they pass\n")
    code, out, stuck = run_tests_once_more(first, (), board, label)
    if code or stuck:
        return code, out, stuck
    return run_tests_once_more([t for t in focus if t not in first], suites, board, label)


def qa_batch(spec, top, ready):
    """The goals one step builds: top, and for a test goal its item's other ready test goals in ready order, at most
    `goal.qa_batch_max` in all; the ones left out stay unbuilt for a later step."""
    batch = [top]
    if top["kind"] == "test":
        batch += [spec["goals"][e["id"]] for e in ready[1:] if spec["goals"][e["id"]]["kind"] == "test"
                  and set(spec["goals"][e["id"]]["items"]) & set(top["items"])]
    return batch[:int(S("qa_batch_max", QA_BATCH_MAX))]


def set_aside(name, text=""):
    """A test the owner set aside (prefix `tests.set_aside_prefix`, failing on purpose until its item is built) counts
    only for a goal whose text names it (04-learnings §B, L65)."""
    prefix = project.get("tests.set_aside_prefix", "")
    return bool(prefix) and name.startswith(prefix) and name[len(prefix):] not in text


def own_tests(spec, goal, batch):
    """The tests a round runs alone: a test goal's marked tests; a change's registered or marked item tests and the
    unit tests on its impact list (§C, L40). The round adds change_impact()'s tests and the last failures (L42)."""
    if goal["kind"] == "test":
        return sorted({t for b in batch for t in marked_tests(b["id"], spec["version"])})
    found = scan()
    own = set(tests_for(spec, found, goal["items"])) | set(found["vmarks"].get(f"{spec['version']} {goal['id']}", []))
    tests = set(stack.test_index())   # helpers on the impact list are not tests to run
    own |= {fn for _, fn, s, _ in test_impact(goal) if s == "unit" and fn in tests}
    return sorted(own)


def rerun_flaky(output, own, board):
    """The failing tests that are not the goal's own (or are listed in `tests.known_flaky`), rerun alone once. Those
    that pass are logged as flaky and get no fix round (two timing tests once cost 2 fix rounds). Returns the names."""
    names, whole = stack.failing_tests(output)
    known = set(project.get("tests.known_flaky", []) or [])
    others = [t for t in names if t not in own or t in known]
    if not whole or not others:
        return set()
    code, out = stack.run_tests(others, ())
    still = (set(stack.failing_tests(out)[0]) or set(others)) if code else set()
    flaky = {t for t in others if t not in still}
    if flaky:
        say(board, f"- Flaky: {', '.join(f'`{t}`' for t in sorted(flaky))} failed, then passed alone on one rerun; "
                   f"no fix round for them\n")
    return flaky


def keep_placeholders(folder, ids, votes):
    """Append a placeholder-mode step's locked-value rows to the run's placeholders.md, the owner's review list."""
    path = folder / "placeholders.md"
    if not path.is_file():
        path.write_text("# Placeholder values to confirm\n\nKept by `goal_agent.py` (spec front matter "
                        "`visuals: placeholder`). Each row is in the tree; change it if it looks wrong.\n",
                        encoding="utf-8")
    with path.open("a", encoding="utf-8") as f:
        f.write(f"\n## {ids} ({now()})\n\n" + "\n".join(f"- {who}: {row}" for who, row in votes) + "\n")


def text_hash(goal):
    return hashlib.sha1(goal["text"].encode("utf-8")).hexdigest()[:12]


def read_ledger(path):
    return json.loads(path.read_text(encoding="utf-8")) if path.is_file() else {}


def hold(spec, goal, run, ledger_path, question):
    """Record a goal the agents left unchanged as held, not built (a step was once committed green with no change).
    The hold lifts when the goal's spec text changes (the owner's answer) or with --accept."""
    ledger = read_ledger(ledger_path)
    ledger.setdefault(spec["file"], {})[goal["id"]] = {"run": run, "at": now(), "held": question,
                                                         "text": text_hash(goal)}
    ledger_path.parent.mkdir(parents=True, exist_ok=True)
    ledger_path.write_text(json.dumps(ledger, indent=1), encoding="utf-8")


def trailer():
    """The commit trailer from `commit.attribution` (empty: none)."""
    a = (project.get("commit.attribution", "") or "").strip()
    return f"\n\n{a}" if a else ""


def keep_hint(ids):
    return (f"The fix rounds' edits are not committed: keep them with a checkpoint commit "
            f"(`git commit -m \"{ids} fix-round edits\"`) or discard them.")


def checkpoint(spec, batch, run, folder, ledger_path):
    """Record the goals in the ledger and make a checkpoint commit of the build folders (never a push)."""
    code, branch = git("rev-parse", "--abbrev-ref", "HEAD")
    branch = branch.strip()
    if code or branch == "HEAD":   # detached: nowhere to commit
        return f"no commit: on `{branch}`"
    ledger = read_ledger(ledger_path)
    for b in batch:
        ledger.setdefault(spec["file"], {})[b["id"]] = {"run": run, "at": now()}
        pending_store(folder, b["id"], {})   # built or accepted, so no stopped run's work is left to resume
    ledger_path.parent.mkdir(parents=True, exist_ok=True)
    ledger_path.write_text(json.dumps(ledger, indent=1), encoding="utf-8")
    git("add", "--", *build_paths())   # the run's state (ledger, board, gaps) goes in one commit at the run's end
    ids = ", ".join(b["id"] for b in batch)
    msg = (f"{spec['version']} goal {ids}: {batch[0]['title'][:60]} (goal loop run {run})\n\n"
           f"Built by _tools/goal_agent.py; blackboard {rel(folder)}/blackboard.md" + trailer())
    code, out = git("commit", "-m", msg)
    if code:
        return "commit failed: " + summary_of(out, 6)
    _, sha = git("rev-parse", "--short", "HEAD")
    for b in batch:
        ledger[spec["file"]][b["id"]]["commit"] = sha.strip()
    ledger_path.write_text(json.dumps(ledger, indent=1), encoding="utf-8")
    return f"checkpoint `{sha.strip()}` on `{branch}`"


def commit_state(spec, run, folder, ledger_path, result):
    """One commit of the run's state (ledger.json and the run folder) when the run ends, instead of a copy in every
    goal checkpoint. Only those paths (`--only`), never on a detached HEAD."""
    code, branch = git("rev-parse", "--abbrev-ref", "HEAD")
    if code or branch.strip() == "HEAD":
        return "no state commit: on " + branch.strip()
    paths = [rel(p) for p in (ledger_path, folder) if p.exists()]
    if not paths:
        return "no state to commit"
    git("add", "--", *paths)
    code, out = git("diff", "--cached", "--quiet", "--", *paths)
    if code == 0:
        return "state unchanged"
    code, out = git("commit", "--only", "-m", f"{spec['version']} goal loop run {run} state: {result}" + trailer(),
                    "--", *paths)
    return "state committed" if code == 0 else "state commit failed: " + summary_of(out, 6)


def ensure_branch():
    """The run commits on the branch the folder is on; a detached HEAD stops it."""
    code, cur = git("rev-parse", "--abbrev-ref", "HEAD")
    if code or cur.strip() == "HEAD":
        raise SystemExit("goal_agent: not on a branch (detached HEAD); check out a branch first")
    main = project.get("project.main_branch", "main")
    return cur.strip(), "stays on it" + ("" if cur.strip() == main else f" (not {main}: merge it after the run)")


def touch_lock(lock):
    if lock and lock.is_file():
        try:
            os.utime(lock, None)   # check.py rule 6 treats an old lock as stale: a long run keeps it fresh
        except OSError:
            pass


def step(spec, goal, batch, run, folder, board, branch, usage, dry=False):
    """Build one goal (and its test batch) to green: agents, checks, fix rounds, checkpoint. Returns a result word."""
    ids = ", ".join(b["id"] for b in batch)
    plan = briefs(spec, goal, batch, run, branch)
    _, base = git("rev-parse", "--short", "HEAD")
    base = mutation_base(spec, folder.parent / "ledger.json", base.strip())
    suites = impact_suites(test_impact(goal)) if goal["kind"] == "change" else []
    cmds = checks(spec, goal, base) if goal["kind"] != "handoff" else []
    tester = qa()
    if dry:   # the console only: no brief files, no board
        print(f"\nStep {ids}: {len(plan)} agent(s) in parallel: {', '.join(plan)}")
        for owner, prompt in plan.items():
            print(f"\n----- brief for {owner} ({role_of(owner)}) -----\n{prompt}")
        print("\n----- checks -----\n" + "\n".join(
            (" ".join(c[1]) if c[1] else f"{c[0]}: stack.run_tests (own and impacted tests)")
            + (f"   env {c[2]}" if c[2] else "") for c in cmds))
        return "dry-run"
    say(board, f"\n### Step: {ids} ({now()})\n\n")
    if not plan:   # a change with no code owner and no impacted test: its work is its test lines (§I, L56)
        msg = checkpoint(spec, batch, run, folder, folder.parent / "ledger.json")
        say(board, f"- No agent to brief: {ids} has no code owner and no existing test to review; its test lines "
                   f"build it. Recorded as built: {msg}\n")
        return "green"
    keep_briefs(folder, board, plan, goal["id"])
    before, code_before = tree_state(), tree_state(code_paths())
    start_files = file_states()
    start_snap = change_snapshot()   # the tests a round runs follow what the step changed since here (§C, L42)
    needs_red = [b["id"] for b in batch if b["kind"] == "test" and FAIL_FIRST.search(b["text"])]
    resumed = skipped_store(folder, goal["id"])   # the last step left these mutations SKIPPED (budget)

    def keep_pending():   # after each agent call, the files this step changed so far, over a stopped run's
        moved = {p: h for p, h in file_states().items() if start_files.get(p) != h}
        pending_store(folder, goal["id"], {**pending_store(folder, goal["id"]), **moved})

    def stop(result):   # a stop or failure clears the entry, so a rerun never commits past the stop
        pending_store(folder, goal["id"], {})
        return result
    seen_red = set()
    lines = [b for b in batch if b["kind"] == "test" and not re.search(r"\bmutations?\b", b["text"], re.I)]
    written = goal["kind"] == "test" and lines and all(marked_tests(b["id"], spec["version"]) for b in lines)
    if written:   # the tests exist (marked): go straight to the checks; a red test goes to the code owners
        say(board, f"- {tester}'s step skipped: every line already has its marked test ("
                   + ", ".join(f"{b['id']}: {', '.join(marked_tests(b['id'], spec['version']))}" for b in lines) + ")\n")
    said = []   # every reply of the step, first round and fix rounds, for the assumption stop at green (§A, L52)
    first = {}
    if not written:
        ok = call_agents(plan, board, usage, run, ids, max_turns=build_max_turns(), replies=first)
        keep_pending()
        if not ok:
            return "paused"
    said += first.items()
    rounds = max_fix_rounds() + (1 if needs_red else 0)   # one round may go to the test owner alone, to show the bug
    scope_rows, prev_failed, replies, last_fix, extra = [], set(), {}, [], 0
    for rnd in range(rounds + 2):
        failed = [("scope", None, scope_rows.pop())] if scope_rows else []
        live_tag(f"goal {run} · {ids} checks" + (f" r{rnd}" if rnd else ""))
        touch_lock(ROOT / project.get("guard.run_lock.path", "_meta/usage/run.lock"))
        named = " ".join(b["text"] for b in batch) + " " + goal["text"]
        own = [t for t in (own_tests(spec, goal, batch) if cmds else []) if not set_aside(t, named)]
        impact = change_impact(step_changes(start_snap)) if cmds else stack.change_impact({})
        wrote = impact["written"]   # tests this step wrote or changed: a failure in one goes to the test owner first
        focus = sorted(t for t in set(own) | set(impact["tests"]) | prev_failed if not set_aside(t, named))
        if any(c[0] == "tests" for c in cmds):
            say(board, tests_line(own, impact, prev_failed, focus))
        red_now = set()
        for label, cmd, env, owner, gate in cmds:
            if label == "tests":
                ss = sorted(set(suites) | set(impact["suites"]))
                if not focus and not ss:
                    say(board, "- Check `tests`: SKIPPED (no test to run this round)\n")
                    continue
                code, out, stuck = run_tests_first_then_rest(focus, own_first(own, prev_failed, wrote, focus), ss,
                                                             board, label)
                if stuck:
                    return "paused"
                if code is None:
                    say(board, f"- Check `tests`: {stack.NOT_CONFIGURED.upper()} (set `tests.run` in project.json); "
                               f"not counted as a pass\n")
                    continue
            elif label == "mutations":   # only the own tests' mutations; a resumed step runs only the skipped
                left = skipped_store(folder, goal["id"])
                cmd = stack.mutate_cmd(names=left or None, since=base, tests=own or None)
                code, out = run_cmd(cmd, env=env)
                if code and "no mutations to run" in out:   # committed earlier, so --since finds none
                    names = item_mutations(spec, batch)
                    if names:
                        say(board, f"- Mutation check since {base} found none (committed earlier): running the "
                                   f"{len(names)} mutations of this goal's items\n")
                        code, out = run_cmd(stack.mutate_cmd(names=names, tests=own or None), env=env)
            else:
                code, out = run_cmd(cmd, env=env)
            if label == "mutations":   # SKIPPED is never a pass nor a miss: the goal stays pending
                left, tries = mutate_skipped(out), 1
                while left and not code and tries < MUTATE_TRIES:   # rerun only the skipped while each try skips fewer
                    say(board, f"- Check `mutations`: {len(left)} SKIPPED (budget); running only those again "
                               f"(try {tries + 1} of {MUTATE_TRIES})\n")
                    code2, out2 = run_cmd(stack.mutate_cmd(names=left, tests=own or None), env=env)
                    out, code, tries = out + "\n" + out2, code or code2, tries + 1
                    new = mutate_skipped(out2)
                    shrank = len(new) < len(left)
                    left = new
                    if code2 or not shrank:   # a MISSED/BROKEN row goes to the fix-round handling below
                        break
                left = skipped_store(folder, goal["id"], left)
                rows = re.findall(r"^(?:CAUGHT|MISSED|BROKEN)\s.*$", out, re.M)
                if left and all(r.startswith("CAUGHT") or STALE_FIND.search(r) for r in rows):
                    say(board, f"- Check `mutations`: PENDING ({len(left)} SKIPPED (budget) after {tries} "
                               f"{'try' if tries == 1 else 'tries'}; not accepted, no fix round). Rerun the same "
                               f"command: the next step runs only these:\n\n```\n" + "\n".join(left) + "\n```\n")
                    return "paused"
            if code and label == "mutations":   # only stale `find` strings left: warn, the code moved, not the tests
                rows = re.findall(r"^(?:CAUGHT|MISSED|BROKEN)\s.*$", out, re.M)
                stale = [r for r in rows if STALE_FIND.search(r)]
                if stale and all(r.startswith("CAUGHT") or r in stale for r in rows):
                    say(board, f"- Check `mutations`: PASS with a warning ({len(stale)} stale `find` strings; refresh "
                               f"them at the next test-owner step)\n\n```\n" + "\n".join(stale) + "\n```\n")
                    continue
                if "no mutations to run" in out and own and set(own) <= mutated_tests():
                    # §A, L50: a re-run step whose tests' mutations were committed earlier finds nothing new
                    say(board, "- Check `mutations`: PASS (no new mutations since the step's base; every own test is "
                               "already named by a mutation)\n")
                    continue
            if label == "tests":
                red_now = set(stack.failing_tests(out)[0]) if needs_red else set()   # before any rerun
                if code:
                    names = [t for t in stack.failing_tests(out)[0] if t not in rerun_flaky(out, set(own) | wrote, board)]
                    prev_failed = set(names)
                    if stack.failing_tests(out)[1] and not names:
                        code = 0   # every failure was flaky
            say(board, f"- Check `{label}`: {'PASS' if code == 0 else f'FAIL (exit {code})'}\n")
            if code:
                text = summary_of(out)
                failed.append((label, owner, text))
                say(board, "\n```\n" + text + "\n```\n")
                if gate:
                    break
        if needs_red and not any(f[0] not in ("tests", "scope") and gate_label(cmds, f[0]) for f in failed):
            seen_red |= {gid for gid in needs_red if set(marked_tests(gid, spec["version"])) & red_now}
            missing = [gid for gid in needs_red if gid not in seen_red]
            if missing:
                rows = []
                for gid in missing:
                    names = marked_tests(gid, spec["version"])
                    rows.append(f"- {gid}: " + (f"its tests ({', '.join(f'`{t}`' for t in names)}) did not fail on a "
                                                f"real check" if names else f"no test is marked `goal {gid}`")
                                + (" on the current build" if rnd == 0 else "") + ", but the owner sees this bug, so "
                                "the test does not reproduce it. Rewrite it to fail on the check that shows the bug; "
                                f"change no file outside {folder_text(tester)}.")
                failed.append(("fail-first", None, "\n".join(rows)))
                say(board, f"- Check `fail-first`: FAIL ({', '.join(missing)} not shown failing)\n")
            else:
                say(board, f"- Check `fail-first`: PASS ({', '.join(needs_red)} shown failing)\n")
        if not any(f[0] in ("tests", "fail-first") or gate_label(cmds, f[0]) for f in failed) and S("review"):
            rows = critic_review(spec, goal, rnd, board, usage, run, ids, start_files)
            if rows is None:
                return "paused"
            if rows:
                failed.append(("review", S("review_owner"), rows))
        if not failed:
            break
        if rnd == 0 and not written and tree_state() == before and all(f[0] == "tests" for f in failed):
            # §B, L65: the step built nothing, so these failures were there before it; a fix round would send the
            # agents after tests that are not this goal's
            g.waiting(board, f"{ids}: the agents changed no file, so the failing tests above were already failing "
                      "before this step and are not this goal's. No fix round. The owner decides: build the goal by "
                      f"hand and `--accept {goal['id']}`, or leave it out with `--goal` (the other goals in order).")
            return stop("waiting-owner")
        if rnd >= rounds + extra:
            g.waiting(board, f"{rounds} fix rounds failed on {ids}: " + ", ".join(f"`{f[0]}`" for f in failed)
                      + " still fail (output above). The owner decides: change the spec or the test, or fix it by hand "
                      f"and record it with `goal_agent.py {spec['file']} --accept {goal['id']} --note \"<the change>\"`."
                      f" Then rerun the same command to go on. " + keep_hint(ids))
            return stop("waiting-owner")
        qa_why = qa_round(goal, failed, prev_failed, wrote, replies, last_fix)
        fix = fix_briefs(spec, goal, batch, failed, run, branch, rnd + 1, qa_reason=qa_why, replies=replies,
                         answers=earlier_answers(board))
        say(board, f"\n#### Fix round {rnd + 1}: to {', '.join(fix)}" + (f" ({qa_why})" if qa_why else "") + "\n\n")
        keep_briefs(folder, board, fix, f"{goal['id']}-fix{rnd + 1}")
        states, locked_before, replies, last_fix = file_states(), stack.locked_lines(), {}, list(fix)
        ok = call_agents(fix, board, usage, run, f"{ids} fix {rnd + 1}", max_turns=fix_max_turns(), replies=replies)
        keep_pending()
        if not ok:
            return "paused"
        said += replies.items()
        if not extra and passed_on(fix, states, file_states(), replies):
            extra = 1
            say(board, f"- {', '.join(a for a in fix if a in code_owners())} changed nothing and named "
                       f"{named_owner(replies)}'s folder: one more fix round goes there (§B, L54)\n")
        stray = out_of_scope(states, file_states(), fix)
        say(board, "- Check `scope`: " + (f"FAIL ({', '.join(f'`{p}`' for p in stray)} changed outside "
                                          f"{', '.join(folder_text(a) for a in fix)})\n" if stray else "PASS\n"))
        rows = [(a, l.strip().lstrip("-* ")) for a, r in replies.items() if a != tester or qa_why
                for l in r.splitlines() if DESIGNER_ROW.search(l) and QUESTION.search(l)]
        row_rx = re.compile(S("locked_values.row_regex") or LOCKED_ROW, re.I)
        votes = [(who, row) for who, row in rows if row_rx.search(row)]   # §D: only a locked value is a vote
        asks = [(who, row) for who, row in rows if not row_rx.search(row)]
        votes += [("changed", row) for row in stack.locked_changes(locked_before, stack.locked_lines(),
                                                                    spec_slice(spec, goal))]
        table = lambda rs, col: (f"\n\n| # | Who | {col} |\n|---|---|---|\n" + "\n".join(
            f"| {i} | {who} | {row.replace('|', '/')} |" for i, (who, row) in enumerate(rs, 1)))
        if votes and spec.get("placeholders"):   # kept, listed for review; the next check decides the step
            keep_placeholders(folder, ids, votes)
            say(board, f"- Check `locked values`: PLACEHOLDER ({len(votes)} kept, listed in `placeholders.md`)"
                       + table(votes, "Row") + "\n")
            votes = []
        say(board, "- Check `locked values`: " + (f"STOP ({len(votes)} for the owner)\n" if votes else "PASS\n"))
        if asks:
            say(board, f"- Check `owner questions`: STOP ({len(asks)})\n")
        if votes:
            g.waiting(board, f"Fix round {rnd + 1} on {ids} needs a locked value the owner has not decided. Each row "
                      f"becomes a question with options on the project's decision page, if it has one; its link goes "
                      f"here. A `changed` row is already in the tree, uncommitted: undo it if the decision keeps the "
                      f"old value. Then rerun `goal_agent.py {spec['file']} --note \"<the pick>\"`." + table(votes, "Row")
                      + (f"\n\nAlso a question on behaviour (not a vote): answer it in the spec item."
                         + table(asks, "Question") if asks else ""))
            return stop("waiting-owner")
        if asks:   # a behaviour question is not a vote (§D)
            g.waiting(board, f"Fix round {rnd + 1} on {ids} raised a question the spec does not answer, about how the "
                      f"project behaves. Answer it in the spec item, then rerun `goal_agent.py {spec['file']} --note "
                      f"\"<the answer>\"`. " + keep_hint(ids) + table(asks, "Question"))
            return stop("waiting-owner")
        if stray:
            scope_rows.append(f"Fix round {rnd + 1} ({', '.join(fix)}) changed these files outside its folder: "
                              + ", ".join(f"`{p}`" for p in stray) + ". If one is in your folder, keep the change only "
                              "if the spec text asks for it, else undo it, and say which.")
    if goal["kind"] == "handoff" and not [h for h in scan_handoffs() if h.startswith(spec["version"])]:
        say(board, "\n**Stop:** the handoff owner's reply came back without the handoff file.\n")
        return stop("failed")
    unmoved = goal["kind"] != "handoff" and tree_state() == before and not resumed
    left_work = pending_store(folder, goal["id"]) if unmoved else {}
    why_held = ""
    if left_work:   # a killed run's work, unchanged since and alone in the tree, is committed
        now_files = file_states()
        moved = sorted(p for p, h in left_work.items() if now_files.get(p) != h)
        others = sorted(set(now_files) - set(left_work))
        why_held = (f"{', '.join(f'`{p}`' for p in moved)} changed since it stopped" if moved else
                    f"other build files are uncommitted too ({', '.join(f'`{p}`' for p in others)})" if others else "")
        if not why_held:
            say(board, f"- Resumed: work a stopped run left on disk: {', '.join(f'`{p}`' for p in sorted(left_work))}\n")
            unmoved = False
    if unmoved:
        question = (f"The agents changed no file for {ids} and the checks were already green, so it is not built. "
                    f"Their replies on the board (step {ids}, {now()}) say why; answer by editing the spec item.")
        if left_work:
            question += (f" A stopped run left work for {', '.join(f'`{p}`' for p in sorted(left_work))}, but "
                         f"{why_held}; check it, then `--accept {goal['id']}`.")
        pending_store(folder, goal["id"], {})
        hold(spec, goal, run, folder.parent / "ledger.json", question)
        say(board, f"- **Held:** no file changed in {', '.join(build_paths())}; not committed. {question}\n")
        return "held"
    if needs_red and tree_state(code_paths()) == code_before:   # a bug is fixed only by a code change
        question = (f"{', '.join(needs_red)} report a bug the owner saw, but only tests changed: no file in "
                    f"{', '.join(code_paths())} moved, so the bug is not fixed. Check the test against the project, "
                    f"then answer by editing the spec item, or `--accept` with a note if it really was fixed earlier.")
        pending_store(folder, goal["id"], {})
        for b in batch:
            hold(spec, b, run, folder.parent / "ledger.json", question)
        say(board, f"- **Held:** {question}\n")
        return "held"
    msg = checkpoint(spec, batch, run, folder, folder.parent / "ledger.json")
    say(board, f"- Green: {msg}\n")
    assumed = assumption_rows(said)
    if assumed:   # §A, L52: green and committed, but built on something no one confirmed
        say(board, f"- Check `assumptions`: STOP ({len(assumed)})\n")
        g.waiting(board, f"{ids} is green and committed, but an agent built it on an assumption the spec does not "
                  f"state. Confirm each one (rerun `goal_agent.py {spec['file']} --note \"confirmed\"`), or correct "
                  f"the spec: a wrong one becomes a new spec item, since this step is already built."
                  f"\n\n| # | Who | Assumed |\n|---|---|---|\n" + "\n".join(
                      f"| {i} | {who} | {row.replace('|', '/')} |" for i, (who, row) in enumerate(assumed, 1)))
        return "waiting-owner"
    return "green"


def gate_label(cmds, label):
    """True when the check with this label is a gate (it ends the round on failure)."""
    return any(c[0] == label and c[4] and c[0] != "tests" for c in cmds)


def final_suite(spec, run, folder, board, usage):
    """When a run has built every goal, run every suite once (stack.run_full), since a step runs only its own and
    impacted tests (§A, L39; §C, L42). Red: one round to the test owner for stale tests, then the check again; still
    red, the run waits for the owner. Returns done, paused or waiting-owner."""
    say(board, f"\n### Full suite ({now()})\n\n")
    reused = stack.fresh_full_green(build_paths())
    if reused:
        say(board, f"- Check `full suite`: PASS (reused the {reused}: green, and no build file changed since)\n")
        return "done"
    tester = qa()
    for rnd in range(2):
        live_tag(f"goal {run} · full suite" + (f" r{rnd}" if rnd else ""))
        code, out = stack.run_full()
        if code is None:
            say(board, f"- Check `full suite`: {stack.NOT_CONFIGURED.upper()} (set `tests.run_all` in project.json); "
                       f"the run is not verified end to end\n")
            return "done"
        if code and stack.timed_out(out):
            say(board, "- Check `full suite`: TIMEOUT with no failing test; retrying once\n")
            code, out = stack.run_full()
        say(board, f"- Check `full suite`: {'PASS' if code == 0 else f'FAIL (exit {code})'}\n")
        if code == 0:
            if rnd:   # the test owner's fixes made it green: keep them
                git("add", "--", *folders(tester))
                c, o = git("commit", "-m", f"{spec['version']} full suite: stale tests updated (goal loop run {run})"
                           + trailer())
                say(board, "- Green: " + ("tests committed" if c == 0 else "commit failed: " + summary_of(o, 6)) + "\n")
            return "done"
        text = summary_of(out, 20)
        say(board, "\n```\n" + text + "\n```\n")
        if rnd or not tester:
            g.waiting(board, f"Every goal of `{spec['file']}` is built, but the full suite is red"
                      + (" after the test owner's round" if rnd else "") + " (output above). The owner decides which "
                      "failures are bugs (they go to the code owners) and which tests are stale. " + keep_hint("full suite"))
            return "waiting-owner"
        plan = {tester: (
            f"Goal loop run `{run}` has built every goal of `{specs_rel()}/{spec['file']}`, but the full "
            f"suite is red. Your folder: {folder_text(tester)}. For each failing test, read the spec item it covers: if "
            f"its expectation is one the spec's changes replaced (a stale test), update it and quote the spec line in a "
            f"comment beside it; if the project breaks the spec, change nothing and list it as a finding (test, spec "
            f"line, likely file). Do not commit. Do not run the suites: the loop runs them after you. You have "
            f"{fix_max_turns()} turns.{S('brief_rules.tests', TEST_RULES)}\n\n{text}\n\nReply in at most 150 words.")}
        keep_briefs(folder, board, plan, "suite-fix1")
        if not call_agents(plan, board, usage, run, "full suite fix 1", max_turns=fix_max_turns()):
            return "paused"
    return "waiting-owner"


def critic_review(spec, goal, rnd, board, usage, run, ids, start_files):
    """Optional (`goal.review: true`): the critic reads the step's changed files against the spec slice and replies
    with a `### Critic, round N` block. "" on PASS, the blocking rows on FAIL, None when the run pauses. Look before
    done: a green suite is not proof the change matches what was asked (04-learnings §A)."""
    changed = sorted(p for p, h in file_states().items() if start_files.get(p) != h)
    ok, msg = budget_ok(critic())
    if not ok:
        say(board, f"\n**Paused:** {msg}\nRun the same command again to resume.\n")
        return None
    n = rnd + 1
    prompt = (f"Goal loop review of goal {ids} of `{specs_rel()}/{spec['file']}`. Read the changed files "
              f"({', '.join(f'`{p}`' for p in changed) or 'none'}) and judge only whether they do what the spec text "
              f"below asks. Reply with a `### Critic, round {n}` block: a `VERDICT: PASS` or `VERDICT: FAIL` line and a "
              f"table `| # | Rule | Where | Finding | Fix |` of blocking rows (mark a non-blocking row (minor)).\n\n"
              f"Spec text:\n{spec_slice(spec, goal)}")
    for attempt in range(2):
        try:
            reply, u = agent_once_more(critic(), prompt if not attempt else prompt + " Your last reply had no such "
                                       "block with a VERDICT line.", board)
        except Transient as e:
            say(board, f"\n**Paused:** {e} (a network or API error, twice). Run the same command again to resume.\n")
            return None
        usage.append((critic(), f"{ids} review", u))
        say(board, f"\n**{critic()}, review** ({tok_text(u)}):\n\n{reply.strip()}\n\n")
        m = re.search(r"VERDICT:\s*\**\s*(PASS|FAIL)", reply)
        if m:
            rows = [l for l in reply.splitlines() if re.match(r"\|\s*\d+\s*\|", l) and "(minor)" not in l]
            say(board, f"- Check `review`: {m.group(1)}\n")
            return "" if m.group(1) == "PASS" else "\n".join(rows) or "The critic failed the change without rows."
    raise g.AgentError("the critic returned no review verdict")


def keep_briefs(folder, board, plan, name):
    """Save each brief beside the board and link it (inputs go by reference)."""
    bdir = folder / "briefs"
    bdir.mkdir(parents=True, exist_ok=True)
    for owner, prompt in plan.items():
        f = bdir / f"{name}-{re.sub(r'[^a-z0-9]+', '-', owner.lower())}.md"
        f.write_text(prompt, encoding="utf-8")
        say(board, f"- Brief for {owner}: `{rel(f)}` ({len(prompt)} chars)\n")


def qa_fault():
    """A code owner's reply that puts the fault in the tests sends the next round to the test owner (§B, L54)."""
    tester = qa()
    qf = "|".join(re.escape(f) for f in folders(tester)) or "tests/"
    cf = "|".join(re.escape(f) for l in code_owners() for f in folders(l)) or "src/"
    return re.compile(rf"{re.escape(tester or 'test owner')}'s (?:folder|file|tests?)\b|\b(?:fault|failure|cause|bug|"
                      rf"problem)s? (?:is|are|lies|lie) in (?:the |a )?(?:tests?\b|`?(?:{qf}))|\bnot in `?(?:{cf})|"
                      r"\bdiag needed\b", re.I)


def qa_round(goal, failed, failing, wrote, replies, last_fix):
    """Why the next fix round goes to the test owner alone, or "". Only when every failing check is `tests`: a code
    owner's last reply puts the fault in the tests, or, on a test goal, every failing test is one this step wrote (not
    twice running: after the test owner's own round the code owners get the next)."""
    tester = qa()
    if not failed or not tester or {f[0] for f in failed} != {"tests"}:
        return ""
    blame = [a for a, r in replies.items() if a != tester and qa_fault().search(r)]
    if blame:
        return f"{' and '.join(blame)} put the fault in the tests"
    if goal["kind"] == "test" and failing and set(failing) <= set(wrote) and last_fix != [tester]:
        return "the failing tests are ones this step wrote"
    return ""


def earlier_answers(board, n=5):
    """The owner's last n answers on this run's board (a later step asked what an earlier one had just been told)."""
    path = Path(board) if board is not None else None
    found = re.findall(r"^Owner's answer: (.+)$", path.read_text(encoding="utf-8"), re.M) if path and path.is_file() else []
    return ("The owner's earlier answers in this run still hold; do not ask them again:\n"
            + "\n".join(f"- {a}" for a in found[-n:]) + "\n\n") if found else ""


def mutation_base(spec, ledger_path, head):
    """The newest goal checkpoint of this spec that HEAD contains, for the mutation check's `since`: a manual checkpoint
    commit mid-step must not hide the step's own mutations. HEAD when there is none."""
    entries = sorted(read_ledger(ledger_path).get(spec["file"], {}).values(), key=lambda e: e.get("at", ""), reverse=True)
    for sha in [e["commit"] for e in entries if e.get("commit")]:
        if git("merge-base", "--is-ancestor", sha, "HEAD")[0] == 0:
            return sha
    return head


def item_mutations(spec, batch, path=None):
    """The mutation names of the batch's items (`<version> item <n> ...` in the mutations file)."""
    path = path or stack.mutations_file()
    items = {n for b in batch for n in b["items"]}
    try:
        rows = json.loads(path.read_text(encoding="utf-8")) if path and path.is_file() else []
    except ValueError:
        rows = []
    return [m["name"] for m in rows if any(m["name"].startswith(f"{spec['version']} item {n} ") for n in items)]


DIAG_RULE = {   # §B, L47: two fix rounds said "I'm guessing" and missed; one printed value showed the cause
    "qa": ("If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's "
           "failure message with one `diag:` part printing the state that would explain it, change nothing else for "
           "it, and say so; the next check prints it. "),
    "code": ("If neither the failure message nor the code shows the cause, do not guess a fix: change nothing for it and "
             "write `diag needed` with the values that would show the cause; the next round asks the test owner to "
             "print them. "),
}


def fix_briefs(spec, goal, batch, failed, run, branch, rnd, qa_reason="", replies=None, answers=""):
    """Failures go to the owners of the folders involved: code owners for test failures (one per round); the test owner
    alone when qa_round() names a reason, with the code owners' replies that blamed the test. `failed`: [(label,
    owner or None, text)]."""
    tester, cos = qa(), code_owners()
    report = "\n\n".join(f"{label}:\n{text}" for label, _, text in failed)
    labels = [f[0] for f in failed]
    if goal["kind"] != "test":
        who = [o for o in goal["owners"] if o in cos]
    else:
        who = sorted({o for n in goal["items"] for o in spec["goals"].get(f"C{n}", {}).get("owners", [])} - {tester})
        who = [o for o in cos if o in who] or cos[:1]
    gates = [f[0] for f in failed if f[0] not in ("tests", "scope", "fail-first", "mutations", "review")]
    if gates and goal["kind"] == "change":   # a failed gate check (contract, lint) may be any code owner's
        who += [o for o in goal["owners"] if o in cos and o not in who]
    if labels == ["mutations"] and tester:   # a missed mutation means a test proves too little: the test folder
        who = [tester]
    if "fail-first" in labels and tester:   # nothing to fix until a test shows the bug: the test owner alone
        who = [tester]
    routed = {f[1] for f in failed if f[1]}
    if failed and all(f[1] for f in failed) and len(routed) == 1:   # a check only one owner fixes (a look, a layout)
        who = [routed.pop()]
    if len([o for o in who if o in cos]) > 1:   # one owner per round: two owners given the same report undid each other
        who = [one_owner(report, rnd, replies, [o for o in who if o in cos])]
    process = S("process_doc", "AGENTS.md")
    head = (f"Goal loop run `{run}`, fix round {rnd} for goal {', '.join(b['id'] for b in batch)} of "
            f"`{specs_rel()}/{spec['file']}`, branch `{branch}`. These checks failed after the last step. "
            f"Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do "
            f"not commit. Do not run the test suite, mutations or other scripts: the loop runs every check after you. "
            f"Follow `{process}`. You have {fix_max_turns()} turns.\n\n")
    first = ("A `fail-first` row: rewrite only that line's test, keep its `goal <ID>` mark, and change no code; any "
             "other failing test is a finding for the code owners in the next round, so leave it.\n\n"
             ) if "fail-first" in labels else ""
    alone = {a: (f"You alone work this round. If the cause is in another owner's folder "
                 f"({', '.join(folder_text(o) for o in cos if o != a)}), change nothing and say which file and line: "
                 f"the next round goes to them. ") if a in cos and len(cos) > 1 else "" for a in who}
    keep = ("Change only what a failing row names; every other value, pose and position stays as it is (a fix asked to "
            "change one end also moved the other). ")
    out = {a: head + f"Your folder: {folder_text(a)}\n\n{alone[a]}{keep}{DIAG_RULE['qa' if a == tester else 'code']}"
                     f"{locked_rule(spec) + answers_rule() if a != tester else ''}{S('brief_rules.fix', '')}"
                     f"{first if a == tester else ''}{answers}{report}\n\nSpec text:\n{spec_slice(spec, goal)}\n\n"
                     f"Reply in at most 150 words." for a in who}
    if goal["kind"] == "change" and "tests" in labels and tester:
        # an older test may pin what this change was asked to change: the test owner's folder
        out[tester] = head + (f"Your folder: {folder_text(tester)}. Update only a test whose expectation this change of "
                              f"the spec replaces, and quote the spec line in a comment beside it. Any other failure is "
                              f"a finding against the code: leave the test and say which. {DIAG_RULE['qa']}Do not run "
                              f"the tests: the loop runs them after you.{S('brief_rules.tests', TEST_RULES)}\n\n{report}"
                              f"\n\nSpec text:\n{spec_slice(spec, goal)}\n\nReply in at most 150 words.")
    if qa_reason and tester:   # the failing test was the test owner's new one, and a code owner said so
        said = "\n\n".join(f"{a} (last round):\n{r.strip()[:1500]}" for a, r in (replies or {}).items()
                           if a != tester and r.strip())
        out = {tester: head + (f"Your folder: {folder_text(tester)}. You alone work this round: {qa_reason}. Check "
                               f"each failing test against the spec text: if it expects what the spec does not say (a "
                               f"wrong expectation, or state left over from an earlier run), fix the test and quote the "
                               f"spec line beside it; if the project breaks the spec, change nothing and say which file "
                               f"and line: the next round goes to the code owners. Where the spec does not say what "
                               f"should happen, change nothing for it and write one line ending `(owner)`: the "
                               f"question, with options A: and B:. {DIAG_RULE['qa']}Do not run the tests: the loop runs "
                               f"them after you.{S('brief_rules.tests', TEST_RULES)}\n\n{report}"
                               + (f"\n\n{said}" if said else "") + f"\n\nSpec text:\n{spec_slice(spec, goal)}\n\n"
                               f"Reply in at most 150 words.")}
    return out


def owner_fault(label):
    """§B, L54: a reply that sends the fix to this code owner ("the cause is in <label>'s folder", "next round ... in
    `<folder>`")."""
    fs = "|".join(re.escape(f) for f in folders(label)) or re.escape(label)
    lb = re.escape(label)
    return re.compile(rf"{lb}'s (?:folder|file|code|script|scene)|\({lb}\b|\bnext round[^.\n]{{0,40}}(?:{lb}|{fs})|"
                      rf"\b(?:fix|change|cause) (?:belongs |is |goes |lies )?in `?(?:{fs})|\bneeds? a (?:file|change) "
                      rf"in `?(?:{fs})", re.I)


def named_owner(replies):
    """The code owner the last round's replies send the fix to, or None when they name none or several (§B, L54)."""
    said = "\n".join((replies or {}).values())
    hits = [a for a in code_owners() if owner_fault(a).search(said)]
    return hits[0] if len(hits) == 1 else None


def passed_on(fix, before, after, replies):
    """The round's code owner changed no file in their folder and the replies send the fix to another code owner."""
    coders = [a for a in fix if a in code_owners()]
    named = named_owner(replies)
    if not coders or not named or named in coders:
        return False
    changed = {p for p in set(before) | set(after) if before.get(p) != after.get(p)}
    return not any(p.startswith(tuple(folders(a))) for a in coders for p in changed)


def one_owner(report, rnd, replies=None, candidates=None):
    """One code owner for a fix round several could take: the owner the last round's replies name (§B, L54), else the
    one whose folders the failure names most, else by round in turn."""
    cands = candidates or code_owners()
    named = named_owner(replies)
    if named in cands:
        return named
    counts = {a: sum(report.count(f) for f in folders(a)) for a in cands}
    best = max(counts.values(), default=0)
    top = [a for a in cands if counts[a] == best]
    if best and len(top) == 1:
        return top[0]
    return cands[(rnd - 1) % len(cands)]


def file_states():
    """{path: content hash} of every uncommitted build file outside the reports folder (the loop writes those)."""
    out = {}
    for row in git("status", "--porcelain", "-uall", "--", *build_paths())[1].splitlines():
        path = row[3:].strip().strip('"').split(" -> ")[-1]
        if not path or skip_path(path):
            continue
        f = ROOT / path
        out[path] = hashlib.sha1(f.read_bytes()).hexdigest() if f.is_file() else "deleted"
    return out


def out_of_scope(before, after, who):
    """Files a fix round changed outside the folders of the owners it went to."""
    allowed = tuple(f for a in who for f in folders(a))
    changed = {p for p in set(before) | set(after) if before.get(p) != after.get(p)}
    return sorted(p for p in changed if not p.startswith(allowed))


def transcripts(run):
    """Where this run's agent transcripts are kept today (if the agent runner keeps any)."""
    runs = getattr(g, "RUNS", None) or project.get("paths.throwaway", "_runs")
    return ROOT / runs / f"{datetime.date.today().isoformat()}-goal-{run}"


def call_line(u, max_turns):
    """The board's record of one call: the exact command, the model calls counted in its transcript against the cap,
    and its end. Only a transcript count is checked against the cap (the CLI's own turn count is another unit)."""
    calls = u.get("calls")
    over = max_turns and calls is not None and calls > max_turns
    cap = f"cap {max_turns}" if max_turns else "no cap"
    turns = u.get("turns")
    return (f"- Call: `{u.get('cmd') or '?'}`; model calls {calls if calls is not None else '?'} ({cap}; CLI num_turns "
            f"{turns if turns is not None else '?'}); end `{u.get('subtype') or '?'}`"
            + (f"\n- **Over the turn cap:** {calls} model calls with a cap of {max_turns}; the cap did not apply. "
               f"Transcript: `{u.get('transcript', '?')}`.\n" if over else "\n"))


def call_agents(plan, board, usage, run, label, max_turns=None, replies=None):
    """Run the briefs in parallel after the budget check; False when the budget guard or a twice-failed network call
    (Transient) pauses the run. `replies`, if given, gets {owner: reply}."""
    for owner in plan:
        ok, msg = budget_ok(role_of(owner))
        if not ok:
            say(board, f"\n**Paused:** {msg}\nRun the same command again to resume.\n")
            return False
        say(board, f"- Budget guard for {owner}: {msg}\n")
    rundir = transcripts(run)
    live_tag(f"goal {run} · {label}")
    paused = False
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, len(plan))) as pool:
        cap = {"max_turns": max_turns} if max_turns else {}
        futures = {pool.submit(agent_once_more, a, p, board, **cap): a for a, p in plan.items()}
        for fut in concurrent.futures.as_completed(futures):
            owner = futures[fut]
            try:
                reply, u = fut.result()
            except Transient as e:   # the others still finish and are logged; the run pauses, resumable
                say(board, f"\n**Paused:** {e} (a network or API error, twice). Run the same command again to resume.\n")
                paused = True
                continue
            except g.AgentError as e:
                say(board, f"\n**{owner} failed:** {e}\n")
                raise
            u = dict(u or {})
            keep = getattr(g, "keep_transcript", None)
            if keep:
                try:
                    keep(u, rundir, f"{label.replace(' ', '-').replace(',', '')}-{owner.lower()}")
                except Exception:
                    pass
            usage.append((owner, label, u))
            if replies is not None:
                replies[owner] = reply or ""
            secs = u.get("seconds")
            say(board, f"\n**{owner}** ({tok_text(u)}, {u.get('turns') if u.get('turns') is not None else '?'} turns, "
                       f"{secs if secs is not None else '?'} s):\n\n{(reply or '').strip()}\n\n"
                       f"{call_line(u, max_turns)}\n")
    return not paused


def log_usage(usage, run):
    """One run-log row per agent call, when the run log (`runlog.py`) is installed; unknown values stay empty."""
    try:
        import runlog
    except ImportError:
        return
    for who, label, u in usage:
        try:
            start, end = runlog.parse_ts(u.get("start")), runlog.parse_ts(u.get("end"))
            f0, w0 = runlog.usage_at(start, ROOT)
            f1, w1 = runlog.usage_at(end, ROOT, after=True)
            runlog.upsert({"start": u.get("start"), "end": u.get("end"), "table": LOG_TABLE,
                           "run": f"goal {run}, {label}", "agent": f"{who} ({role_of(who)})",
                           "model": u.get("model") or "", "final_context": u.get("final"),
                           "total_processed": u.get("tokens"), "turns": u.get("turns"), "duration_s": u.get("seconds"),
                           "five_hour_before": f0, "five_hour_after": f1, "seven_day_before": w0,
                           "seven_day_after": w1}, ROOT)
        except Exception:   # the log is a record, never a reason to fail a run
            pass


def read_runlog():
    try:
        import runlog
        return runlog.read(ROOT)
    except Exception:
        return []


# ---------------------------------------------------------------------------------------------- the loop
def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("spec", help="a file in goal.specs_dir, e.g. 1.2-feature.md")
    ap.add_argument("--plan", action="store_true", help="scan, gaps and scores only")
    ap.add_argument("--dry-run", action="store_true", help="the plan, then the next step's briefs and commands")
    ap.add_argument("--max-goals", type=int, default=0, help="stop after this many green steps (0 = no limit)")
    ap.add_argument("--goal", help="build only these goals, in order (a comma list); one the scan counts done is "
                    "skipped with one line, one not ready stops the run")
    ap.add_argument("--run", help="run folder name under goal.reports_dir (default: the spec's version)")
    ap.add_argument("--accept", metavar="GOAL", help="after a stop: record GOAL as green with a manual fix, checkpoint "
                    "it, and exit; run the checks first")
    ap.add_argument("--note", default="", help="with --accept: the manual change; otherwise: the owner's answer the run "
                    "resumes on (written under Resumed)")
    ap.add_argument("--impact", metavar="GOAL", help="print the existing tests that read what GOAL touches, then exit")
    ap.add_argument("--changed", action="store_true", help="print the tests a round would run for every uncommitted "
                    "build file (against HEAD), then exit")
    a = ap.parse_args(argv)
    if a.changed:
        imp = change_impact(step_changes({}))
        print(tests_line([], imp, set(), sorted(imp["tests"])), end="")
        print(f"{len(imp['tests'])} tests; written: {', '.join(sorted(imp['written'])) or 'none'}")
        return 0
    path = Path(a.spec)
    if not path.is_file():
        path = specs_dir() / a.spec
    if not path.is_file():
        print(f"goal_agent: no spec {a.spec} (looked in {rel(specs_dir())}/)")
        return 2
    spec = parse_spec(path)
    if a.impact:
        if a.impact not in spec["goals"]:
            print(f"goal_agent: {a.impact} is not a goal of {spec['file']}")
            return 2
        rows = test_impact(spec["goals"][a.impact])
        print(impact_text(rows) or "no existing test reads what it touches")
        print(f"{len(rows)} functions; suites added to its step: {', '.join(impact_suites(rows)) or 'none'}")
        return 0
    if spec["status"] != S("approved_status", "approved"):
        print(f"goal_agent: {spec['file']} is `{spec['status'] or 'no status'}`, not "
              f"{S('approved_status', 'approved')}; nothing is built.")
        return 2
    try:
        import spec_lint   # the spec-consistency rule, when installed: a FAIL stops a build run
    except ImportError:
        spec_lint = None
    if spec_lint and hasattr(spec_lint, "lint") and \
            spec_lint.lint(path, out=lambda line: print("goal_agent: " + line)) and not (a.plan or a.dry_run):
        print("goal_agent: fix the FAIL lines in the spec first (python -I _tools/spec_lint.py SPEC)")
        return 2
    if not (a.plan or a.dry_run or a.accept):   # a build starts only from fact-checked claims (§A, L52)
        ok, msg = factcheck_gate(path)
        if not ok:
            print("goal_agent: " + msg)
            return 2
    run = a.run or spec["version"]
    folder = reports_dir() / run
    board = folder / "blackboard.md"
    costs = owner_costs(read_runlog())
    command = f"goal_agent.py {' '.join(argv if argv is not None else sys.argv[1:])}"
    if a.accept and (a.accept not in spec["goals"] or not a.note):
        print("goal_agent: --accept needs a goal of this spec and a --note naming the manual change")
        return 2
    if board.is_file() and not board.read_text(encoding="utf-8").startswith("---"):
        print(f"goal_agent: {rel(board)} has no front matter; pass a new --run")
        return 2
    shown = board
    if a.plan or a.dry_run:   # the console only: the board records what was built, not what was looked at
        board, n = None, 1
    else:
        if board_start(board, spec, run, command):
            before = g.get_front(board, "result") or "unknown"
            g.resumed(board, f"Command: `{command}` (the run had stopped: `{before}`)."
                      + (f"\n\nOwner's answer: {a.note}" if a.note and not a.accept else ""))
        n = len(re.findall(r"^## Pass \d+", board.read_text(encoding="utf-8"), re.M)) + 1
    if a.accept:
        goal = spec["goals"][a.accept]
        say(board, f"\n### Manual fix: {goal['id']} ({now()})\n\n- Change (by hand): {a.note}\n")
        msg = checkpoint(spec, [goal], run, folder, folder.parent / "ledger.json")
        say(board, f"- Accepted: {msg}\n")
        g.finish_board(board, [], "stopped", f"{goal['id']} accepted with a manual fix ({msg}). Rerun "
                       f"`goal_agent.py {spec['file']}` to build the rest.", transcripts(run))
        commit_state(spec, run, folder, folder.parent / "ledger.json", f"{goal['id']} accepted")
        print(f"goal_agent: {goal['id']} accepted: {msg}")
        return 0
    usage, built, result = [], 0, "done"
    wanted = [x.strip() for x in a.goal.split(",") if x.strip()] if a.goal else None
    if wanted and [x for x in wanted if x not in spec["goals"]]:
        print(f"goal_agent: not a goal of {spec['file']}: {', '.join(x for x in wanted if x not in spec['goals'])}")
        return 2
    branch = project.get("project.main_branch", "main")
    if not (a.plan or a.dry_run):
        branch, note = ensure_branch()
        say(board, f"Branch `{branch}`: {note}.\n")
    lock = ROOT / project.get("guard.run_lock.path", "_meta/usage/run.lock") if not (a.plan or a.dry_run) else None
    if lock:   # check.py rule 6 refuses other sessions' edits in the protected paths while this exists
        lock.parent.mkdir(parents=True, exist_ok=True)
        lock.write_text(json.dumps({"loop": "goal", "spec": spec["file"], "run": run, "pid": os.getpid(),
                                    "start": now()}), encoding="utf-8")
    try:
        while True:
            report, ranked, ambiguous = plan_pass(spec, folder, board, costs, n)
            n += 1
            print_plan(spec, report, ranked, ambiguous, folder)
            if a.plan:
                return 0
            ready = [e for e in ranked if e["factors"]["ready"]]
            if wanted is not None:   # only the listed goals, in order; a done one is a clean skip, not exit 1
                while wanted and report[wanted[0]]["status"] == "done":
                    print(f"goal_agent: {wanted[0]} is already done; skipped")
                    say(board, f"\n- `--goal`: {wanted[0]} is already done; skipped.\n")
                    wanted.pop(0)
                if not wanted:
                    result = f"stopped after {built} goal(s) (--goal list done)"
                    say(board, f"\n**Stop:** {result}.\n")
                    break
                ready = [e for e in ready if e["id"] == wanted[0]]
                if not ready:
                    print(f"goal_agent: {wanted[0]} is not a ready, unbuilt goal")
                    result = f"stopped ({wanted[0]} is not ready)"
                    return 2
            if ambiguous and not ready:   # the other goals were built first; now only the owner can unblock the rest
                result = "waiting-owner"
                if board is not None:
                    g.waiting(board, "Every goal left waits on an open question:\n\n" + "\n".join(
                        f"- {x}: {spec['goals'][x]['title']}" + "".join(f"\n  - {q}" for q in report[x]["questions"])
                        for x in ambiguous) + "\n\nAnswer each in the spec, or mark it \"(answered: ...)\" in the "
                        f"handoff, then rerun `goal_agent.py {spec['file']} --note \"<the answer>\"`.")
                break
            if not ready:
                left = [gid for gid, r in report.items() if r["status"] != "done"]
                result = "done" if not left else "waiting-tests" if all(report[x]["waits_on_tests"] for x in left) \
                    else "blocked"
                say(board, f"\n**Stop:** nothing ready to build ({result}); not done: {', '.join(left) or 'none'}.\n")
                break
            top = spec["goals"][ready[0]["id"]]
            batch = qa_batch(spec, top, ready)
            say(board, f"\nNext: **{top['id']}** (score {ready[0]['score']}: {why(spec, ready[0])})" +
                (f", with {', '.join(b['id'] for b in batch[1:])}" if batch[1:] else "") + ".\n")
            outcome = step(spec, top, batch, run, folder, board, branch, usage, dry=a.dry_run)
            if wanted and outcome in ("green", "held"):
                wanted = [x for x in wanted if x not in {b["id"] for b in batch}]
            if outcome == "held":   # like an open question: the rest is built, then the run waits on the owner
                continue
            if outcome != "green":
                result = outcome
                break
            built += 1
            if a.max_goals and built >= a.max_goals:
                result = f"stopped after {built} goal(s) (--max-goals)"
                say(board, f"\n**Stop:** {result}.\n")
                plan_pass(spec, folder, board, costs, n)   # the re-scan after the last write
                break
        # a step runs only its own and impacted tests; the run's end runs every suite once (§A, L39; §C, L42)
        if board is not None and (result == "done" or (built and result.startswith("stopped after"))):
            end = final_suite(spec, run, folder, board, usage)
            result = result if end == "done" else end
    except Exception as e:   # an agent or check crashed: never record it as done
        result = f"failed ({type(e).__name__}: {e})"
        say(board, f"\n**Stop:** the run crashed: {result}. A rerun re-scans and continues from the ledger.\n")
        raise
    finally:
        if lock:
            lock.unlink(missing_ok=True)
        if board is not None:   # one Result, rewritten in place, with every call of the run so far
            word = result.split(" ")[0] if not result.startswith("stopped after") else "stopped"
            g.finish_board(board, [(f"{who}, {label}", u) for who, label, u in usage], word,
                           f"Last invocation ({now()}): {result}.", transcripts(run))
        if usage:
            log_usage(usage, run)
        if board is not None:
            print("goal_agent: " + commit_state(spec, run, folder, folder.parent / "ledger.json", result))
    print(f"goal_agent: {result}. Blackboard: {rel(board or shown)}"
          + (" (not written: --plan/--dry-run)" if board is None else ""))
    return 0 if result in ("done", "dry-run") or result.startswith("stopped after") else 1


def print_plan(spec, report, ranked, ambiguous, folder):
    done = [gid for gid, r in report.items() if r["status"] == "done"]
    print(f"{spec['file']}: {len(done)}/{len(report)} goals done" + (f" ({', '.join(done)})" if done else ""))
    for gid, r in report.items():
        if r["status"] != "done":
            extra = " (built, waits on tests)" if r["waits_on_tests"] else ""
            print(f"  {gid:6} {r['status']:8}{extra} {spec['goals'][gid]['title'][:60]}")
    if ranked:
        print("Order:")
        for i, e in enumerate(ranked, 1):
            print(f"  {i:2}. {e['id']:6} {e['score']:6}  {why(spec, e)}")
    if ambiguous:
        print("Ambiguous: " + ", ".join(ambiguous))
    print(f"gaps.json: {rel(folder / 'gaps.json')}")


if __name__ == "__main__":
    sys.exit(main())
