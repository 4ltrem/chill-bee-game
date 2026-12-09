#!/usr/bin/env python3
"""Tests for goal_agent.py, stack.py, refine_loop.py and domain_check.py: the reasoning layer on a fixture project, and
both loops with fake agents and fake commands.

    python -I core/_tools/test_goal_loops.py          (from the package root, or python -I _tools/... in a repo)

Each test builds its own temp workspace (a minimal `_tools/project.json` and a tiny project: change 1 done, change 2
partial, change 3 missing), points PROJECT_ROOT at it, and replaces the agent call (the `g.run_agent` seam), the
command runner (`goal_agent.run_cmd`, `refine_loop.run`) and the budget guard with fakes: no agent CLI, test runner,
network or git is touched. What this proves is the loops' logic, not the agents' work. If `generate.py` is not
installed beside this file yet, a minimal stand-in with the same board functions is used (REAL_GENERATE says which).
Standard library only; under 60 s.
"""
import contextlib
import importlib.util
import io
import json
import os
import re
import shutil
import sys
import tempfile
import types
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))  # -I leaves the script's folder off sys.path


def _stub_generate():
    """The board functions goal_agent and refine_loop use, as in generate.py (only until the real port exists)."""
    import datetime
    m = types.ModuleType("generate")

    class AgentError(Exception):
        pass

    def run_agent(agent, prompt, tools=None, max_turns=None):
        raise AgentError("no agent in tests")

    def append(path, text):
        with Path(path).open("a", encoding="utf-8", newline="\n") as f:
            f.write(text)

    def set_front(path, **fields):
        text = path.read_text(encoding="utf-8")
        end = text.find("\n---", 3)
        fr, body = text[3:end], text[end:]
        for k, v in fields.items():
            fr, n = re.subn(rf"^{k}:.*$", f"{k}: {v}", fr, flags=re.M)
            if not n:
                fr = fr.rstrip("\n") + f"\n{k}: {v}\n"
        path.write_text("---" + fr.rstrip("\n") + body, encoding="utf-8", newline="\n")

    def get_front(path, key):
        mm = re.search(rf"^{key}:\s*(\S.*)$", path.read_text(encoding="utf-8").split("\n---", 1)[0], re.M)
        return mm.group(1).strip() if mm else ""

    def calls_file(board):
        return board.with_name(f"{board.stem}.calls.json")

    def board_start(path, front, title, request):
        path.parent.mkdir(parents=True, exist_ok=True)
        for side in (calls_file(path), path.with_name(f"{path.stem}.pass.json")):
            side.unlink(missing_ok=True)
        fields = "".join(f"{k}: {v}\n" for k, v in front.items())
        path.write_text(f"---\n{fields}result: running\n---\n# {title}\n\nThe shared record of this run.\n\n"
                        f"## Request\n{request}\n", encoding="utf-8", newline="\n")

    def waiting(board, text):
        append(board, f"\n## Waiting for the owner\n\n{text.strip()}\n")

    def resumed(board, text):
        set_front(board, result="running")
        append(board, f"\n## Resumed {datetime.date.today()}\n\n{text.strip()}\n")

    def run_dir(parent, newest=False):
        nums = sorted(int(p.name[4:]) for p in Path(parent).glob("run-*") if p.name[4:].isdigit())
        if newest:
            return Path(parent) / f"run-{nums[-1]}" if nums else None
        return Path(parent) / f"run-{(nums[-1] if nums else 0) + 1}"

    def finish_board(board, calls, result, summary, run_folder=None):
        side = calls_file(board)
        rows = json.loads(side.read_text(encoding="utf-8")) if side.is_file() else []
        rows += [{"call": label, "tokens": u["tokens"], "turns": u["turns"], "seconds": u["seconds"]}
                 for label, u in calls]
        if rows:
            side.write_text(json.dumps(rows), encoding="utf-8")
        total = sum(r["tokens"] for r in rows)
        text = re.sub(r"\n## Result\b.*?(?=\n## |\Z)", "", board.read_text(encoding="utf-8"), flags=re.S).rstrip("\n")
        table = ("\n\n| Call | Total processed | Turns | Duration |\n|---|---|---|---|\n" + "".join(
            f"| {r['call']} | {r['tokens']:,} | {r['turns']} | {r['seconds']} s |\n" for r in rows)
                 + f"| **Total** | **{total:,}** | | |") if rows else "\n\nNo agent calls."
        board.write_text(f"{text}\n\n## Result\n\n{summary.strip()}{table}\n", encoding="utf-8", newline="\n")
        set_front(board, result=result)
        return total

    def verdict_of(text):
        mm = re.search(r"VERDICT:\s*\**\s*(PASS|FAIL)", text)
        return mm.group(1) if mm else None

    def critic_block(reply, n):
        mm = re.search(rf"^### Critic, round {n}\b.*", reply, re.M | re.S)
        if not mm:
            return None
        block = "\n".join(l for l in mm.group(0).splitlines() if not l.strip().startswith("```"))
        return block.strip() if verdict_of(block) else None

    def fail_rows(block):
        rows = [l for l in block.splitlines() if re.match(r"\|\s*\d+\s*\|", l)]
        return [r for r in rows if "(minor)" not in r]

    for name, obj in list(locals().items()):
        if not name.startswith("_") and name not in ("m", "datetime"):
            setattr(m, name, obj)
    return m


REAL_GENERATE = (TOOLS / "generate.py").is_file()
if REAL_GENERATE:
    try:
        import generate  # noqa: F401
    except Exception as e:   # a half-ported generate.py must not hide these tests: say so and use the stand-in
        print(f"test_goal_loops: generate.py failed to import ({type(e).__name__}: {e}); using the stand-in")
        REAL_GENERATE = False
        sys.modules["generate"] = _stub_generate()
else:
    sys.modules["generate"] = _stub_generate()

import project  # noqa: E402
import stack  # noqa: E402
import goal_agent as ga  # noqa: E402
import refine_loop as rl  # noqa: E402
import domain_check as dc  # noqa: E402

SPEC = """---
status: approved
version: 9.9
---
# 9.9 Fixture

Built in steps: **9.9a** meter (item 1), **9.9b** the rest (items 2, 3).

## Changes

1. **Meter on the button** (play-test: "the meter should fill the button"). The `FillNode` shows the fill.

2. **Tag moved** (owner). The `TagNode` sits under the money line.

3. **Bigger frames** (owner). The frames scale up; the `OldBar` name is removed.

**Config**: `frame_scale` (start 1.0).

## Contract

- **Code (`src/`):**
  - Item 1: the meter fill.
  - Item 3: the frame scale.
  - The config keys above.
  - Writes any name changes first, as a handoff.
- **Layout (`layout/`):**
  - Item 2: the tag's new spot. Item 3: the bigger frames.
- **Verifier (`tests/`):**
  - the meter fill equals the fill;
  - item 3: the frames scale with the config;
  - mutations prove the new tests.
"""

CONFIG = {
    "project": {"main_branch": "main", "source_of_truth": "SPEC.md"},
    "commit": {"attribution": "Co-Authored-By: Test Bot <bot@example.invalid>"},
    "guard": {"run_lock": {"path": "_meta/usage/run.lock"}},
    "paths": {"throwaway": "_runs"},
    "goal": {
        "specs_dir": "specs", "reports_dir": "reports/goal", "factcheck": True,
        "owners": {"Code": {"role": "maker", "folders": ["src/"]},
                   "Layout": {"role": "layout-maker", "folders": ["layout/"]},
                   "Verifier": {"role": "qa-verifier", "folders": ["tests/"], "kind": "test"}},
        "build_paths": ["src", "layout", "tests", "specs"],
        "checks": [{"label": "contract", "cmd": ["python", "-I", "contract.py"], "gate": True}],
    },
    "stack": {"config_files": ["src/config.py"], "config_key_regex": r"^([a-z][a-z0-9_]*)\s*=",
              "name_files": ["src/**/*.py", "layout/**/*.txt"]},
    "spec": {"dir": "specs", "test_owner": "Verifier"},
    "tests": {"files": ["tests/**/*.py"], "run": ["python", "-I", "run_tests.py", "--only", "{only}"],
              "run_all": ["python", "-I", "run_tests.py", "all"]},
    "refine": {"target": "site", "check_cmd": None, "max_rounds": 3},
}

FILES = {
    "specs/9.9-fixture.md": SPEC,
    "src/app.py": 'FillNode = "fill"\nTagNode = "tag"\nOldBar = "bar"\n',
    "src/config.py": "speed = 1\n",
    "layout/main.txt": "TagNode under money\n",
    "tests/test_app.py": ("# goal 9.9 C1\ndef test_fill_node():\n    assert FillNode\n\n"
                          "# goal 9.9 C2\ndef test_tag_node():\n    assert TagNode\n"),
    "reports/goal/test-results.json": json.dumps({"results": {"test_fill_node": "PASS", "test_tag_node": "FAIL"}}),
    "site/index.txt": "color = blue\nspeed = 3\ntitle = Home\n",
}

USAGE = {"tokens": 10, "turns": 1, "seconds": 1, "start": None, "end": None}
WAITING = "\n## Waiting for the "   # generate.py's stop heading ("... owner" in the port)


def waiting_part(board):
    """The board text after its last Waiting heading (the stop's text), or "" when the run did not stop."""
    return board.rsplit(WAITING, 1)[1] if WAITING in board else ""


class Workspace(unittest.TestCase):
    """A temp repo with _tools/project.json and the fixture project; PROJECT_ROOT points at it."""
    config = CONFIG

    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.write_config(self.config)
        for rel, text in FILES.items():
            p = self.tmp / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(text, encoding="utf-8")
        self.old_env = os.environ.get("PROJECT_ROOT")
        os.environ["PROJECT_ROOT"] = str(self.tmp)
        project.reset()
        self.saved = {k: getattr(ga, k) for k in ("ROOT", "run_cmd", "budget_ok", "log_usage", "change_snapshot",
                                                  "file_diff", "factcheck_gate")}
        self.saved_g = ga.g.run_agent
        self.saved_rl = {k: getattr(rl, k) for k in ("ROOT", "run", "render", "measure")}
        ga.ROOT = rl.ROOT = self.tmp
        ga.run_cmd = lambda cmd, env=None, timeout=0: (1, "")   # never a real git or test run
        ga._SPEC_BASE.clear()

    def write_config(self, cfg):
        (self.tmp / "_tools").mkdir(parents=True, exist_ok=True)
        (self.tmp / "_tools" / "project.json").write_text(json.dumps(cfg), encoding="utf-8")
        project.reset()

    def config_with(self, **goal):
        cfg = json.loads(json.dumps(self.config))
        for k, v in goal.items():
            sec, _, key = k.partition("__")
            if key:
                cfg.setdefault(sec, {})[key] = v
            else:
                cfg[sec] = v
        self.write_config(cfg)

    def tearDown(self):
        for k, v in self.saved.items():
            setattr(ga, k, v)
        ga.g.run_agent = self.saved_g
        for k, v in self.saved_rl.items():
            setattr(rl, k, v)
        if self.old_env is None:
            os.environ.pop("PROJECT_ROOT", None)
        else:
            os.environ["PROJECT_ROOT"] = self.old_env
        project.reset()
        shutil.rmtree(self.tmp, ignore_errors=True)

    def spec(self):
        return ga.parse_spec(self.tmp / "specs" / "9.9-fixture.md")

    def plan(self, ledger=None):
        spec = self.spec()
        found = ga.scan(ledger_path=self.tmp / "none.json")
        if ledger:
            found["ledger"] = {spec["file"]: {gid: {"run": "t"} for gid in ledger}}
        report = ga.gaps(spec, found)
        ranked, amb = ga.order(spec, report, {"Code": 8.0, "Layout": 5.0, "Verifier": 10.0})
        return spec, report, ranked, amb


class Parse(Workspace):
    def test_goals_from_changes_contract_and_test_lines(self):
        spec = self.spec()
        self.assertEqual(list(spec["goals"]), ["H", "C1", "C2", "C3", "T1.1", "T3.1", "T.1"])
        g = spec["goals"]
        self.assertEqual(g["C3"]["keys"], ["frame_scale"])                 # the config paragraph's key, by its words
        self.assertEqual(g["C3"]["removed"], ["OldBar"])
        self.assertEqual(g["C1"]["names"], ["FillNode"])
        self.assertEqual(g["C2"]["owners"], ["Layout"])
        self.assertEqual(g["C3"]["owners"], ["Code", "Layout"])
        self.assertEqual(g["C2"]["depends"], ["H"])                        # another owner's work waits on the handoff
        self.assertEqual(g["C1"]["depends"], [])                           # the handoff owner only: no wait
        self.assertEqual(g["T1.1"]["depends"], ["C1"])                     # matched by its words (meter, fill)
        self.assertEqual(g["T3.1"]["depends"], ["C3"])                     # named: "item 3"
        self.assertEqual(g["T.1"]["depends"], ["C1", "C2", "C3"])          # mutations prove every new test
        self.assertEqual(spec["steps"], {"a": [1], "b": [2, 3]})
        self.assertEqual(g["C1"]["value"], ga.VALUE["playtest"])

    def test_a_replaced_name_must_be_gone(self):
        p = self.tmp / "specs" / "9.9-fixture.md"
        p.write_text(SPEC.replace("The `FillNode` shows the fill.", "The `FillNode` shows the fill. Replaces the hand "
                                  "fix (`OldScroll` one-row height)."), encoding="utf-8")
        g = ga.parse_spec(p)["goals"]
        self.assertEqual(g["C1"]["names"], ["FillNode"])
        self.assertIn("OldScroll", g["C1"]["removed"])

    def test_project_classes_are_not_name_checks(self):
        p = self.tmp / "specs" / "9.9-fixture.md"
        p.write_text(SPEC.replace("The `FillNode` shows the fill.", "The `FillNode` shows the fill, drawn by "
                                  "`JarThing`."), encoding="utf-8")
        (self.tmp / "src" / "jar.py").write_text("class JarThing:\n    pass\n", encoding="utf-8")
        report = ga.gaps(ga.parse_spec(p), ga.scan(ledger_path=self.tmp / "none.json"))
        self.assertEqual([e["name"] for e in report["C1"]["evidence"] if e["kind"] == "name"], ["FillNode"])
        self.assertEqual(report["C1"]["status"], "done")

    def test_a_built_change_with_no_tests_is_done_when_every_test_goal_is(self):
        """04-learnings §H, L63: a test line naming no item left its change waiting forever."""
        def goal(kind, items, text):
            return {"kind": kind, "title": text, "items": items, "text": text, "keys": [], "names": [],
                    "removed": [], "lines": {}, "owners": [], "depends": [], "extra": {}}
        spec = {"file": "s.md", "version": "9.8", "steps": {},
                "goals": {"C1": goal("change", [1], "Runs with juice off."), "T1.1": goal("test", [2], "item 2: juice.")}}
        found = {"ledger": {"s.md": {"C1": {"run": "t"}, "T1.1": {"run": "t"}}}, "keys": set(), "names": set(),
                 "ignore": set(), "groups": [("9.8 item 2", ["t_a"])], "manual": set(), "results": {"t_a": "PASS"},
                 "handoffs": [], "handoff_text": {}, "marks": {"T1.1": ["t_a"]}, "vmarks": {}, "extra": {}}
        report = ga.gaps(spec, found)
        self.assertEqual((report["T1.1"]["status"], report["C1"]["status"]), ("done", "done"))
        found["results"]["t_a"] = "FAIL"                                   # a red test goal keeps it waiting
        self.assertEqual(ga.gaps(spec, found)["C1"]["status"], "partial")

    def test_item_numbers_ranges_and_sub_bullets(self):
        self.assertEqual(ga.match_items("the speed row (report open item 6)", [(1, "S", "speed row"), (2, "C", "cam")]), [1])
        self.assertEqual(ga.item_numbers("Items 2-6 and item 8"), [2, 3, 4, 5, 6, 8])
        body = ("- **Layout (`layout/`):**\n  - Items 1–2: promote the picks.\n    - A new part from the pick.\n"
                "  - Item 1: the list.\n")
        self.assertEqual(ga.parse_contract(body)["Layout"], [
            ("line", "Items 1–2: promote the picks."), ("sub", "A new part from the pick."), ("line", "Item 1: the list.")])

    def test_extra_evidence_from_the_stack(self):
        """A goal naming a debug button nobody built must not read as done (the stack.extra example)."""
        self.config_with(stack__config_files=["src/config.py"], stack__config_key_regex=r"^([a-z][a-z0-9_]*)\s*=",
                         stack__name_files=["src/**/*.py"],
                         stack__extra={"debug button": {"sentence": r"\bDebug panel\b", "files": ["src/panel.py"]}})
        p = self.tmp / "specs" / "9.9-fixture.md"
        p.write_text(SPEC.replace("The `FillNode` shows the fill.", 'The `FillNode` shows the fill. The Debug panel '
                                  'gets "Fill up" and "Empty".'), encoding="utf-8")
        (self.tmp / "src" / "panel.py").write_text('BUTTONS = ["Fill up"]\n', encoding="utf-8")
        spec = ga.parse_spec(p)
        self.assertEqual(spec["goals"]["C1"]["extra"], {"debug button": ["Fill up", "Empty"]})
        ev = ga.gaps(spec, ga.scan(ledger_path=self.tmp / "none.json"))["C1"]["evidence"]
        self.assertEqual([(e["name"], e["ok"]) for e in ev if e["kind"] == "debug button"], [("Fill up", True),
                                                                                             ("Empty", False)])


class Gaps(Workspace):
    def test_done_partial_missing_with_evidence(self):
        spec, report, ranked, amb = self.plan()
        self.assertEqual(report["C1"]["status"], "done")
        self.assertEqual(report["C2"]["status"], "partial")                # name there, its test red
        self.assertEqual(report["C3"]["status"], "missing")                # key absent, removed name still there
        self.assertEqual(report["H"]["status"], "missing")
        ev = {(e["kind"], e["name"]): e["ok"] for e in report["C3"]["evidence"]}
        self.assertEqual(ev, {("config", "frame_scale"): False, ("name removed", "OldBar"): False})

    def test_ledger_marks_a_built_goal(self):
        spec, report, ranked, amb = self.plan(ledger=["C3"])
        self.assertTrue(report["C3"]["built"])
        self.assertTrue(report["C3"]["waits_on_tests"])
        self.assertNotIn("C3", [e["id"] for e in ranked])

    def test_version_marks_win_and_bare_marks_need_no_registry(self):
        (self.tmp / "tests" / "test_more.py").write_text("# goal T3.1\ndef test_frames():\n    pass\n"
                                                         "# goal 9.8 T3.1\ndef test_old():\n    pass\n", encoding="utf-8")
        self.assertEqual(ga.marked_tests("T3.1", "9.9"), ["test_frames"])   # bare, new (no git history): counts
        self.assertEqual(ga.marked_tests("T3.1", "9.8"), ["test_old"])
        report = ga.gaps(self.spec(), ga.scan(ledger_path=self.tmp / "none.json"))
        self.assertEqual([e["name"] for e in report["T3.1"]["evidence"] if e["kind"] == "test"], ["test_frames"])

    def test_other_version_subject_hides_an_old_specs_mark(self):
        self.assertTrue(ga.other_version("1.4 goal T3.1: x", "1.5"))
        self.assertFalse(ga.other_version("1 checkpoint", "1.5"))
        self.assertFalse(ga.other_version("1.5 goal C1", "1.5"))


class Score(Workspace):
    def test_weighted_sum_ready_and_order(self):
        spec, report, ranked, amb = self.plan()
        self.assertEqual(ranked[0]["id"], "H")                             # every other owner's change waits on it
        f = dict(ranked[0]["factors"])
        self.assertEqual((f["unblocks"], f["ready"]), (2, 1))
        t31 = next(e for e in ranked if e["id"] == "T3.1")
        self.assertEqual((t31["score"], t31["factors"]["ready"]), (0, 0))  # C3 missing: not ready
        self.assertLess([e["id"] for e in ranked].index("C3"), [e["id"] for e in ranked].index("T3.1"))

    def test_owner_costs_from_the_run_log(self):
        rows = [{"agent": "Code (maker)", "five_hour_before": "10", "five_hour_after": "14"},
                {"agent": "Code (maker)", "five_hour_before": "20", "five_hour_after": "22"},
                {"agent": "Someone", "five_hour_before": "1", "five_hour_after": "9"}]
        costs = ga.owner_costs(rows)
        self.assertEqual(costs["Code"], 3.0)
        self.assertEqual(costs["Layout"], 0.0)


class Loop(Workspace):
    def setUp(self):
        super().setUp()
        ga.factcheck_gate = lambda spec_path: (True, "")
        self.calls, self.cmds, self.codes, self.budget, self.idle = [], [], [], (True, "allow"), False
        self.turn_caps, self.outs, self.scope_rows, self.mut_outs, self.code_idle = [], [], [], [], False
        self.usage = dict(USAGE)
        ga.g.run_agent = self.fake_agent
        ga.run_cmd = self.fake_cmd
        ga.change_snapshot = lambda: {}
        ga.file_diff = lambda path: ""
        ga.budget_ok = lambda agent: self.budget
        ga.log_usage = lambda usage, run: None

    def fake_agent(self, agent, prompt, tools=None, max_turns=None, **_):
        self.calls.append((agent, prompt))
        self.turn_caps.append((agent, max_turns, tools))
        if "Write the handoff" in prompt:
            (self.tmp / "specs" / "9.9-handoff.md").write_text("# handoff\n", encoding="utf-8")
        return "done", dict(self.usage)

    def fake_cmd(self, cmd, env=None, timeout=0):
        self.cmds.append(cmd)
        if cmd[0] == "git":
            if cmd[1:3] == ["rev-parse", "--abbrev-ref"]:
                return 0, "main\n"
            if cmd[1:3] == ["rev-parse", "--short"]:
                return 0, "abc1234\n"
            if "-uall" in cmd:                                              # file_states: the scope check's view
                return 0, self.scope_rows.pop(0) if self.scope_rows else ""
            if "--untracked-files=all" in cmd:
                return 0, ""
            if cmd[1] in ("status", "diff") and "--cached" not in cmd:     # each agent call changes the tree
                if self.code_idle and "tests" not in cmd:
                    return 0, ""
                return 0, "" if self.idle else f" M src/x.py {len(self.calls)}\n"
            return 0, ""
        code = self.codes.pop(0) if self.codes else 0
        if "run_tests.py" in cmd:
            return code, self.outs.pop(0) if self.outs else ("PASS test_fill_node" if not code else "FAIL test_x broken")
        if any("mutate" in str(c) for c in cmd) and self.mut_outs:
            return code, self.mut_outs.pop(0)
        return code, "FAIL contract broken" if code else "ok"

    def run_main(self, *args):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = ga.main(["9.9-fixture.md", "--run", "t", *args])
        board = self.tmp / "reports" / "goal" / "t" / "blackboard.md"
        return code, out.getvalue(), board.read_text(encoding="utf-8") if board.is_file() else None

    def handoff(self):
        (self.tmp / "specs" / "9.9-handoff.md").write_text("# handoff\n", encoding="utf-8")

    def commits(self):
        return [c for c in self.cmds if c[:2] == ["git", "commit"]]

    def test_plan_calls_no_agent(self):
        code, out, board = self.run_main("--plan")
        self.assertEqual((code, self.calls), (0, []))
        self.assertIn("1. H", out)
        self.assertTrue((self.tmp / "reports" / "goal" / "t" / "gaps.json").is_file())
        self.assertIsNone(board)

    def test_a_build_run_refuses_an_unchecked_spec(self):
        ga.factcheck_gate = lambda spec_path: (False, "no fact-check of the spec's claims yet")
        code, out, board = self.run_main()
        self.assertEqual((code, self.calls, board), (2, [], None))
        self.assertIn("no fact-check", out)
        self.assertEqual(self.run_main("--plan")[0], 0)                     # the plan only reads: no gate

    def test_the_real_gate_refuses_without_spec_factcheck_and_can_be_turned_off(self):
        ga.factcheck_gate = self.saved["factcheck_gate"]
        if importlib.util.find_spec("spec_factcheck") is None:
            ok, msg = ga.factcheck_gate(self.tmp / "specs" / "9.9-fixture.md")
            self.assertFalse(ok)
            self.assertIn("not installed", msg)
        self.config_with(goal__factcheck=False)
        self.assertTrue(ga.factcheck_gate(self.tmp / "specs" / "9.9-fixture.md")[0])

    def test_dry_run_prints_briefs_and_spends_nothing(self):
        code, out, board = self.run_main("--dry-run")
        self.assertEqual((code, self.calls), (0, []))
        self.assertIn("brief for Code (maker)", out)
        self.assertFalse(self.commits())
        self.assertIsNone(board)
        self.assertFalse((self.tmp / "reports" / "goal" / "t" / "briefs").exists())

    def test_one_green_step_commits_with_the_configured_trailer_and_rescans(self):
        code, out, board = self.run_main("--max-goals", "1")
        self.assertEqual(code, 0)
        self.assertEqual([a for a, _ in self.calls], ["maker"])
        ledger = json.loads((self.tmp / "reports" / "goal" / "ledger.json").read_text(encoding="utf-8"))
        self.assertEqual(ledger["9.9-fixture.md"]["H"]["commit"], "abc1234")
        msg = self.commits()[0][self.commits()[0].index("-m") + 1]
        self.assertTrue(msg.endswith("Co-Authored-By: Test Bot <bot@example.invalid>"))
        self.assertNotIn("Claude", msg)
        add = next(c for c in self.cmds if c[:2] == ["git", "add"])
        self.assertNotIn("-A", add)
        self.assertFalse(any("ledger.json" in p for p in add))              # the run's state is not in a goal commit
        self.assertIn("## Pass 2", board)
        self.assertEqual(self.turn_caps[0][2], "Bash,Read,Grep,Glob,Write,Edit")

    def test_the_run_state_is_one_commit_of_its_own_paths(self):
        folder = self.tmp / "reports" / "goal" / "t"
        folder.mkdir(parents=True)
        (folder / "blackboard.md").write_text("x", encoding="utf-8")
        ledger = folder.parent / "ledger.json"
        ledger.write_text("{}", encoding="utf-8")
        ga.run_cmd = lambda cmd, env=None, timeout=0: (self.cmds.append(cmd) or
                                                       ((1, "") if cmd[1:3] == ["diff", "--cached"] else self.fake_cmd(cmd)))
        self.assertEqual(ga.commit_state({"version": "9.9"}, "t", folder, ledger, "done"), "state committed")
        commit = self.commits()[0]
        self.assertIn("--only", commit)
        self.assertEqual(commit[commit.index("--") + 1:], ["reports/goal/ledger.json", "reports/goal/t"])

    def test_run_lock_lives_only_while_the_run_does(self):
        seen = []
        orig = self.fake_agent
        lock = self.tmp / "_meta" / "usage" / "run.lock"
        ga.g.run_agent = lambda *a, **k: (seen.append(lock.is_file()), orig(*a, **k))[1]
        self.run_main("--max-goals", "1")
        self.assertEqual(seen, [True])
        self.assertFalse(lock.exists())

    def test_a_step_builds_the_change_with_both_owners_in_parallel(self):
        self.handoff()
        code, out, board = self.run_main("--max-goals", "1")
        self.assertEqual(sorted(a for a, _ in self.calls), ["layout-maker", "maker"])
        code_brief = next(p for a, p in self.calls if a == "maker")
        self.assertIn("frame_scale", code_brief)
        self.assertIn("9.9-handoff.md", code_brief)
        self.assertNotIn("Tag moved", code_brief)                          # only its own change's slice
        self.assertTrue(any("contract.py" in c for c in self.cmds))

    def test_failed_checks_get_two_fix_rounds_then_stop(self):
        self.handoff()
        self.codes = [1, 1, 1]                                              # the contract gate fails every round
        code, out, board = self.run_main()
        self.assertEqual(code, 1)
        self.assertEqual(len(self.calls), 2 + 2)                            # C3's two owners, then one owner per round
        self.assertIn("fix round 2", self.calls[-1][1])
        self.assertNotEqual(self.calls[-2][0], self.calls[-1][0])           # round 2 goes to the other owner
        self.assertIn("You alone work this round", self.calls[-1][1])
        self.assertIn("Do not run the test suite", self.calls[-1][1])
        self.assertEqual([t for _, t, _ in self.turn_caps], [ga.BUILD_MAX_TURNS] * 2 + [ga.FIX_MAX_TURNS] * 2)
        self.assertTrue(waiting_part(board).split("\n\n", 1)[1].startswith("2 fix rounds failed on C3"))
        self.assertIn("result: waiting-owner", board)
        self.assertIn("briefs/C3-fix2-", board)
        self.assertFalse(self.commits())
        self.assertIn("**Over the turn cap:** 16", ga.call_line({"turns": 17, "calls": 16, "cmd": "x"}, 15))
        self.assertNotIn("Over", ga.call_line({"turns": None, "cmd": None}, 15))   # unknown usage: no claim

    def test_usage_values_may_be_unknown(self):
        self.usage = {"tokens": None, "turns": None, "seconds": None}
        code, out, board = self.run_main("--max-goals", "1")
        self.assertEqual(code, 0)
        self.assertIn("tokens unknown, ? turns, ? s", board)
        self.assertIn("## Result", board)

    def test_an_assumption_stops_after_the_green_commit(self):
        line = "- I assumed `TagNode` still sits under the money line and moves with it."
        orig = self.fake_agent
        ga.g.run_agent = lambda a, p, **k: (line, orig(a, p, **k)[1])
        code, out, board = self.run_main("--max-goals", "1")
        self.assertTrue(self.commits())
        self.assertIn("Check `assumptions`: STOP (1)", board)
        self.assertIn("| 1 | Code | I assumed `TagNode` still sits", waiting_part(board))
        self.assertIn("result: waiting-owner", board)

    def test_assumption_rows_skip_mentions(self):
        said = [("Verifier", "I made no assumptions, and no line says \"I assumed\".\nPresumably the toast waits."),
                ("Code", "Nothing to flag: `assuming` is a variable name.\nI took it that Reset hides it.")]
        self.assertEqual(ga.assumption_rows(said), [("Verifier", "Presumably the toast waits."),
                                                    ("Code", "I took it that Reset hides it.")])

    def test_green_with_no_change_is_held_not_committed(self):
        self.handoff()
        self.idle = True
        code, out, board = self.run_main("--max-goals", "1")
        self.assertIn("**Held:**", board)
        self.assertFalse(self.commits())
        ledger = json.loads((self.tmp / "reports" / "goal" / "ledger.json").read_text(encoding="utf-8"))
        self.assertIn("held", ledger["9.9-fixture.md"]["C3"])

    def test_a_held_goal_waits_until_its_spec_text_changes(self):
        spec = self.spec()
        ga.hold(spec, spec["goals"]["C2"], "t", self.tmp / "reports" / "goal" / "ledger.json", "why no change?")
        _, report, ranked, amb = self.plan_with_ledger()
        self.assertIn("C2", amb)
        p = self.tmp / "specs" / "9.9-fixture.md"
        p.write_text(SPEC.replace("sits under the money line", "sits above the money line"), encoding="utf-8")
        _, report, ranked, amb = self.plan_with_ledger()
        self.assertNotIn("C2", amb)

    def plan_with_ledger(self):
        spec = self.spec()
        report = ga.gaps(spec, ga.scan())
        ranked, amb = ga.order(spec, report, {})
        return spec, report, ranked, amb

    def test_pending_work_is_saved_after_agents_and_cleared_on_green(self):
        self.handoff()
        self.scope_rows = ["", " M src/x.py\n", " M src/x.py\n"]
        (self.tmp / "src" / "x.py").write_text("x = 1\n", encoding="utf-8")
        seen = []
        orig = ga.pending_store

        def spy(folder, goal_id, states=None):
            if states:
                seen.append(dict(states))
            return orig(folder, goal_id, states)
        ga.pending_store = spy
        try:
            self.run_main("--max-goals", "1")
        finally:
            ga.pending_store = orig
        self.assertTrue(any("src/x.py" in s for s in seen))
        self.assertEqual(ga.pending_store(self.tmp / "reports" / "goal" / "t", "C3"), {})

    def test_budget_guard_pauses_never_skips(self):
        self.budget = (False, "5-hour usage at 96%")
        code, out, board = self.run_main()
        self.assertEqual(self.calls, [])
        self.assertIn("**Paused:** 5-hour usage at 96%", board)
        self.assertIn("result: paused", board)

    def test_a_crashed_agent_is_recorded_as_failed(self):
        def boom(*a, **k):
            raise ga.g.AgentError("maker failed (exit 1)")
        ga.g.run_agent = boom
        with self.assertRaises(ga.g.AgentError):
            self.run_main()
        board = (self.tmp / "reports" / "goal" / "t" / "blackboard.md").read_text(encoding="utf-8")
        self.assertIn("result: failed", board)
        self.assertFalse((self.tmp / "_meta" / "usage" / "run.lock").exists())

    def test_a_network_error_is_retried_once_then_pauses(self):
        n = []

        def flaky(agent, prompt, **k):
            n.append(1)
            if len(n) == 1:
                raise ga.g.AgentError("API Error: Connection error")
            return self.fake_agent(agent, prompt, **k)
        ga.g.run_agent = flaky
        code, out, board = self.run_main("--max-goals", "1")
        self.assertIn("transient error", board)
        self.assertEqual(code, 0)

        def down(*a, **k):
            raise ga.g.AgentError("getaddrinfo ENOTFOUND api.example")
        ga.g.run_agent = down
        code, out, board = self.run_main("--run", "t2")
        board = (self.tmp / "reports" / "goal" / "t2" / "blackboard.md").read_text(encoding="utf-8")
        self.assertIn("result: paused", board)

    def test_accept_records_a_manual_fix_and_commits(self):
        code, out, board = self.run_main("--accept", "C2", "--note", "moved the tag by hand")
        self.assertEqual(code, 0)
        self.assertIn("Change (by hand): moved the tag by hand", board)
        self.assertTrue(self.commits())
        self.assertEqual(self.run_main("--accept", "C2")[0], 2)            # a note is required

    def test_ambiguous_goal_is_skipped_then_stops_the_run(self):
        p = self.tmp / "specs" / "9.9-fixture.md"
        p.write_text(SPEC.replace("The `TagNode` sits under the money line.", "Where the `TagNode` sits is TBD."),
                     encoding="utf-8")
        spec, report, ranked, amb = self.plan()
        self.assertIn("C2", amb)
        self.assertNotIn("C2", [e["id"] for e in ranked])

    def test_open_question_in_the_handoff_holds_its_change(self):
        (self.tmp / "specs" / "9.9-handoff.md").write_text(
            "# handoff\n\n## Open questions\n\n1. How big are the bigger frames (item 3)?\n", encoding="utf-8")
        spec, report, ranked, amb = self.plan()
        self.assertIn("C3", amb)
        self.assertEqual(report["C3"]["questions"], ["How big are the bigger frames (item 3)?"])

    def test_board_format_one_result_across_invocations(self):
        self.run_main("--max-goals", "1")
        code, out, board = self.run_main("--max-goals", "1")
        self.assertTrue(board.startswith("---\n"))
        self.assertEqual(board.count("\n## Result"), 1)
        self.assertIn("## Resumed", board)
        self.assertIn("| **Total** | **30**", board)                    # both invocations' calls (H, then C3 x2)

    def test_unapproved_spec_is_refused(self):
        (self.tmp / "specs" / "9.9-fixture.md").write_text(SPEC.replace("status: approved", "status: draft"),
                                                           encoding="utf-8")
        code, out, board = self.run_main()
        self.assertEqual((code, board), (2, None))
        self.assertIn("not approved", out)

    def test_the_impact_list_briefs_the_test_owner_beside_the_build(self):
        self.handoff()
        (self.tmp / "tests" / "test_frames.py").write_text("def test_frame_scale_default():\n    assert frame_scale\n",
                                                           encoding="utf-8")
        code, out, board = self.run_main("--max-goals", "1")
        qa_brief = next(p for a, p in self.calls if a == "qa-verifier")
        self.assertIn("test_frame_scale_default", qa_brief)
        self.assertIn("Update only a test whose expectation this change replaces", qa_brief)

    def test_full_suite_red_gets_one_test_owner_round_then_commits(self):
        self.write_ledger(["H", "C1", "C2", "C3", "T1.1", "T3.1", "T.1"])
        self.done_results()
        self.codes = [1, 0]
        self.outs = ["FAIL test_old stale", "PASS test_old"]
        code, out, board = self.run_main()
        self.assertIn("Check `full suite`: FAIL", board)
        self.assertEqual([a for a, _ in self.calls], ["qa-verifier"])
        self.assertIn("tests committed", board)
        self.assertEqual(code, 0)

    def test_full_suite_red_twice_waits_for_the_owner(self):
        self.write_ledger(["H", "C1", "C2", "C3", "T1.1", "T3.1", "T.1"])
        self.done_results()
        self.codes = [1, 1]
        code, out, board = self.run_main()
        self.assertIn("result: waiting-owner", board)

    def test_tests_not_configured_are_said_never_passed(self):
        cfg = json.loads(json.dumps(CONFIG))
        cfg["tests"] = {"files": ["tests/**/*.py"]}
        self.write_config(cfg)
        self.handoff()
        (self.tmp / "tests" / "test_frames.py").write_text("def test_frame_scale_default():\n    assert frame_scale\n",
                                                           encoding="utf-8")
        code, out, board = self.run_main("--max-goals", "1")
        self.assertIn("Check `tests`: NOT CONFIGURED", board)
        self.assertIn("Check `full suite`: NOT CONFIGURED", board)
        self.assertEqual(stack.run_tests(["a"]), (None, stack.NOT_CONFIGURED))
        self.assertEqual(stack.run_full(), (None, stack.NOT_CONFIGURED))

    def write_ledger(self, ids):
        p = self.tmp / "reports" / "goal" / "ledger.json"
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(json.dumps({"9.9-fixture.md": {i: {"run": "t"} for i in ids}}), encoding="utf-8")
        self.handoff()

    def done_results(self):
        (self.tmp / "src" / "config.py").write_text("frame_scale = 1.0\n", encoding="utf-8")
        (self.tmp / "src" / "app.py").write_text('FillNode = 1\nTagNode = 2\n', encoding="utf-8")
        (self.tmp / "tests" / "test_app.py").write_text(
            "# goal 9.9 C1\ndef test_fill_node():\n    pass\n# goal 9.9 C2\ndef test_tag_node():\n    pass\n"
            "# goal 9.9 T1.1\ndef test_meter():\n    pass\n# goal 9.9 T3.1\ndef test_frames():\n    pass\n",
            encoding="utf-8")
        (self.tmp / "reports" / "goal" / "test-results.json").write_text(json.dumps({"results": {
            t: "PASS" for t in ("test_fill_node", "test_tag_node", "test_meter", "test_frames")}}), encoding="utf-8")

    def test_a_test_that_passes_alone_on_rerun_is_flaky_not_a_fix_round(self):
        self.handoff()
        self.codes = [0, 1, 0]                                              # contract, tests red, rerun alone green
        self.outs = ["FAIL test_tag_node timing", "PASS test_tag_node"]
        (self.tmp / "tests" / "test_frames.py").write_text("def test_tag_node2():\n    assert frame_scale\n",
                                                           encoding="utf-8")
        code, out, board = self.run_main("--max-goals", "1")
        self.assertIn("Flaky: `test_tag_node`", board)
        self.assertNotIn("Fix round", board)

    def test_a_fix_round_that_changes_a_locked_value_stops_for_a_vote(self):
        cfg = json.loads(json.dumps(CONFIG))
        cfg["goal"]["locked_values"] = {"regex": r"^\s*\w*(?:size|margin)\w*\s*=\s*\d", "paths": ["layout/**/*.txt"],
                                        "label": "sizes and margins"}
        self.write_config(cfg)
        self.handoff()
        self.codes = [1]                                                    # the contract fails once
        style = self.tmp / "layout" / "style.txt"
        style.write_text("button_size = 120\n", encoding="utf-8")
        orig = self.fake_agent

        def agent(a, p, **k):
            if "fix round 1" in p:
                style.write_text("button_size = 64\n", encoding="utf-8")
            return orig(a, p, **k)
        ga.g.run_agent = agent
        code, out, board = self.run_main("--max-goals", "1")
        self.assertIn("Check `locked values`: STOP (1 for the owner)", board)
        self.assertIn("button_size = 64", board)
        self.assertIn("result: waiting-owner", board)
        self.assertIn("Never change a locked value (sizes and margins)", self.calls[0][1])

    def test_a_behaviour_owner_row_is_a_question_not_a_vote(self):
        self.handoff()
        self.codes = [1]
        orig = self.fake_agent

        def agent(a, p, **k):
            r = orig(a, p, **k)
            return ("- Keep the paused job or reset it? A: keep; B: reset (owner)" if "fix round" in p else "done"), r[1]
        ga.g.run_agent = agent
        code, out, board = self.run_main("--max-goals", "1")
        self.assertIn("Check `owner questions`: STOP (1)", board)
        self.assertIn("Check `locked values`: PASS", board)
        self.assertIn("result: waiting-owner", board)

    def test_goal_list_skips_done_goals_and_builds_the_rest_in_order(self):
        code, out, board = self.run_main("--goal", "C1,H", "--max-goals", "1")
        self.assertIn("C1 is already done; skipped", out)
        self.assertEqual([a for a, _ in self.calls], ["maker"])
        self.assertEqual(self.run_main("--goal", "C9")[0], 2)

    def test_a_timeout_with_no_failing_test_is_retried_once_then_pauses(self):
        self.handoff()
        self.codes = [0, 124, 124]
        self.outs = ["timed out after 3600 s", "timed out after 3600 s"]
        (self.tmp / "tests" / "test_frames.py").write_text("def test_scale():\n    assert frame_scale\n", encoding="utf-8")
        code, out, board = self.run_main("--max-goals", "1")
        self.assertIn("TIMEOUT with no failing test; retrying once", board)
        self.assertIn("**Paused:** `tests` timed out twice", board)
        self.assertNotIn("Fix round", board)

    def test_skipped_mutations_leave_the_goal_pending(self):
        cfg = json.loads(json.dumps(CONFIG))
        cfg["tests"]["mutate"] = {"cmd": ["python", "-I", "mutate.py"], "budget_s": 5}
        self.write_config(cfg)
        self.write_ledger(["H", "C1", "C2", "C3"])
        self.codes = [0, 0, 0]
        self.mut_outs = ["CAUGHT a\nSKIPPED (budget) m2\nSKIPPED (budget) m3", "SKIPPED (budget) m2\nSKIPPED (budget) m3"]
        code, out, board = self.run_main("--goal", "T3.1")
        self.assertIn("Check `mutations`: PENDING (2 SKIPPED (budget)", board)
        self.assertEqual(ga.skipped_store(self.tmp / "reports" / "goal" / "t", "T3.1"), ["m2", "m3"])
        mut = [c for c in self.cmds if "mutate.py" in c]
        self.assertIn("--budget", mut[0])
        self.assertEqual(mut[1][3:5], ["m2", "m3"])                         # the retry runs only the skipped names

    def test_a_failing_test_the_step_wrote_goes_to_the_test_owner_first(self):
        goal = {"kind": "test"}
        failed = [("tests", None, "FAIL test_new")]
        self.assertEqual(ga.qa_round(goal, failed, {"test_new"}, {"test_new"}, {}, ["Code"]),
                         "the failing tests are ones this step wrote")
        self.assertEqual(ga.qa_round(goal, failed, {"test_new"}, {"test_new"}, {}, ["Verifier"]), "")
        replies = {"Code": "The fault is in the tests: test_new reads a stale value."}
        self.assertIn("put the fault in the tests", ga.qa_round({"kind": "change"}, failed, set(), set(), replies, []))

    def test_fix_routing_follows_the_named_owner(self):
        self.assertEqual(ga.named_owner({"Layout": "The cause is in `src/app.py`; next round to Code."}), "Code")
        self.assertIsNone(ga.named_owner({"Code": "nothing to say"}))
        self.assertEqual(ga.one_owner("FAIL in layout/main.txt", 1), "Layout")
        self.assertEqual(ga.one_owner("no folder named", 1), "Code")
        self.assertEqual(ga.one_owner("no folder named", 2), "Layout")
        self.assertTrue(ga.passed_on(["Layout"], {}, {}, {"Layout": "Fix belongs in src/app.py"}))
        self.assertEqual(ga.out_of_scope({}, {"src/a.py": "1", "tests/t.py": "2"}, ["Code"]), ["tests/t.py"])

    def test_a_bug_test_that_passes_first_goes_back_to_the_test_owner_alone(self):
        p = self.tmp / "specs" / "9.9-fixture.md"
        p.write_text(SPEC.replace("item 3: the frames scale", "item 3 (shown failing on the current build): the frames "
                                  "scale"), encoding="utf-8")
        self.write_ledger(["H", "C3"])
        (self.tmp / "tests" / "test_frames.py").write_text("# goal 9.9 T3.1\ndef test_frames_scale():\n    pass\n",
                                                           encoding="utf-8")
        self.codes = [0, 0, 0, 1, 0, 0, 0]   # r0: contract, tests green; r1: contract, tests red; r2: green ...
        self.outs = ["PASS test_frames_scale", "FAIL test_frames_scale frames 1.0, expected 2.0", "PASS test_frames_scale"]
        code, out, board = self.run_main("--goal", "T3.1")
        self.assertIn("Check `fail-first`: FAIL (T3.1 not shown failing)", board)
        self.assertEqual([a for a, p_ in self.calls if "fix round 1" in p_], ["qa-verifier"])
        self.assertIn("does not reproduce it", next(p_ for a, p_ in self.calls if "fix round 1" in p_))
        self.assertIn("Check `fail-first`: PASS (T3.1 shown failing)", board)


class KeysFragment(Workspace):
    KEYS = TOOLS.parent.parent / "_keys" / "goal-loops.json"   # only in the package drafts, not in an installed repo

    @unittest.skipUnless(KEYS.is_file(), "no _keys/goal-loops.json beside the package")
    def test_the_documented_defaults_load_and_run(self):
        """Every key of the fragment, null values included, with the fixture's settings laid over it."""
        def merge(base, over):
            for k, v in over.items():
                base[k] = merge(base.get(k, {}), v) if isinstance(v, dict) and isinstance(base.get(k), dict) else v
            return base
        keys = json.loads(self.KEYS.read_text(encoding="utf-8"))
        cfg = merge(keys, json.loads(json.dumps(CONFIG)))
        cfg["tests"].pop("run_all")
        self.write_config(cfg)
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(ga.main(["9.9-fixture.md", "--run", "t", "--plan"]), 0)
            self.assertEqual(ga.main(["9.9-fixture.md", "--run", "t", "--dry-run"]), 0)
        self.assertIn("1. H", out.getvalue())
        self.assertIn("mutate.py", " ".join(stack.mutate_cmd(since="abc")))
        self.assertEqual(stack.summary_of("x\nFAIL a\n"), "FAIL a")
        self.assertTrue(str(stack.results_path()).endswith("test-results.json"))
        self.assertEqual(dc.run(self.tmp / "site"), [])                     # x1 off: no files configured
        cfg["tests"]["run"] = None
        self.write_config(cfg)
        self.assertIsNone(stack.mutate_cmd(since="abc"))                    # mutate.py needs the shared test command


class Stack(Workspace):
    def test_results_are_stored_and_scanned(self):
        stack.save_results("PASS test_a\nFAIL test_b boom\n")
        found = stack.scan()
        self.assertEqual((found["results"]["test_a"], found["results"]["test_b"]), ("PASS", "FAIL"))
        self.assertEqual(stack.failing_tests("PASS a\nFAIL b x\nERROR c\n"), (["b", "c"], True))
        self.assertFalse(stack.failing_tests("FAIL b\n... 3 more FAIL lines")[1])
        self.assertTrue(stack.timed_out("TIMEOUT unit"))
        self.assertFalse(stack.timed_out("TIMEOUT unit\nFAIL test_a"))

    def test_marks_and_change_impact(self):
        self.assertEqual([m[2:] for m in stack.marks()], [("9.9", "C1", "test_fill_node"), ("9.9", "C2", "test_tag_node")])
        imp = stack.change_impact({"src/app.py": {"untracked": False, "lines": ['TagNode = "tag2"']},
                                   "tests/test_app.py": {"untracked": False, "lines": ["    assert FillNode"]},
                                   "src/lonely.py": {"untracked": True, "lines": None}})
        self.assertIn("test_tag_node", imp["tests"])
        self.assertEqual(imp["written"], {"test_fill_node"})
        self.assertEqual(imp["uncovered"], ["src/lonely.py"])

    def test_checks_and_locked_changes(self):
        self.config_with(goal__checks=[{"label": "lint", "cmd": ["lint", "{goal}"], "when": "change"},
                                       {"label": "look", "cmd": ["look"], "when": "owner:Layout", "owner": "Layout"}])
        c = stack.checks("change", ["Code", "Layout"], {"goal": "C3"})
        self.assertEqual([(x[0], x[1], x[3]) for x in c], [("lint", ["lint", "C3"], None), ("look", ["look"], "Layout")])
        self.assertEqual(stack.checks("test", ["Verifier"], {"goal": "T1"}), [])
        self.config_with(goal__locked_values={"minimums": [120]})
        self.assertEqual(stack.locked_changes({"a": ["size = 90"]}, {"a": ["size = 120"]}), [])   # a minimum
        self.assertEqual(len(stack.locked_changes({"a": ["size = 90"]}, {"a": ["size = 64"]})), 1)
        self.assertEqual(stack.locked_changes({"a": ["size = 90"]}, {"a": ["size = 64"]}, "make it 64"), [])


class RefineLoop(Workspace):
    def setUp(self):
        super().setUp()
        self.calls, self.verdicts, self.rows, self.edits = [], [], [], []
        ga.g.run_agent = self.fake_agent
        rl.render = lambda target, out: False
        rl.measure = lambda target, shots: list(self.rows.pop(0)) if self.rows else []
        rl.run = lambda cmd, timeout=0: (0, "")

    def fake_agent(self, agent, prompt, tools=None, max_turns=None, **_):
        self.calls.append((agent, prompt))
        if agent == "critic":
            return self.verdicts.pop(0), {"tokens": None, "turns": 1, "seconds": None}
        if self.edits:
            self.edits.pop(0)(self.tmp / re.search(r"copy at `([^`]+)/`", prompt).group(1))
        return "edited", dict(USAGE)

    def board(self, slug="1.0-home", run="run-1"):
        return (self.tmp / "reports" / "refine" / slug / run / "blackboard.md").read_text(encoding="utf-8")

    def go(self, *args):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            try:
                code = rl.main(["1.0-home", *args])
            except SystemExit as e:
                code = e.code
        return code

    FAIL = "### Critic, round {n}\nVERDICT: FAIL\n| # | Rule | Where | Finding | Fix |\n|---|---|---|---|---|\n{rows}"
    PASS = "### Critic, round {n}\nVERDICT: PASS\n| # | Rule | Where | Finding | Fix |\n|---|---|---|---|---|"

    def test_pass_in_round_one(self):
        self.verdicts = [self.PASS.format(n=1)]
        self.assertEqual(self.go("--no-gate"), 0)
        b = self.board()
        self.assertIn("result: pass", b)
        self.assertIn("PASS in round 1.", b)
        self.assertEqual([a for a, _ in self.calls], ["critic"])

    def test_fail_then_pass_edits_the_sandbox_and_writes_a_patch(self):
        self.verdicts = [self.FAIL.format(n=1, rows="| 1 | R1 | `index.txt:1` | blue is loud | use green |"),
                         self.PASS.format(n=2)]
        self.edits = [lambda t: (t / "index.txt").write_text("color = green\nspeed = 3\ntitle = Home\n", encoding="utf-8")]
        self.assertEqual(self.go("--no-gate"), 0)
        self.assertEqual([a for a, _ in self.calls], ["critic", "maker", "critic"])
        self.assertIn("blue is loud", self.calls[1][1])
        self.assertEqual((self.tmp / "site" / "index.txt").read_text(encoding="utf-8").splitlines()[0], "color = blue")
        patch = (self.tmp / "reports" / "refine" / "1.0-home" / "run-1" / "sandbox.patch").read_text(encoding="utf-8")
        self.assertIn("+color = green", patch)
        self.assertIn("Your round 1 verdict", self.calls[2][1])

    def test_the_guard_puts_back_locked_lines_and_keeps_the_rest(self):
        cfg = json.loads(json.dumps(CONFIG))
        cfg["refine"]["locks"] = [{"files": ["*.txt"], "line": r"^speed\s*=", "reason": "motion"}]
        cfg["refine"]["refiners"] = [{"label": "Maker", "role": "maker", "files": ["*.txt"]}]
        self.write_config(cfg)
        target = self.tmp / "box"
        target.mkdir()
        (target / "index.txt").write_text("color = blue\nspeed = 3\n", encoding="utf-8")
        (target / "other.md").write_text("keep\n", encoding="utf-8")
        before = rl.snapshot(target)
        (target / "index.txt").write_text("color = green\nspeed = 9\n", encoding="utf-8")
        (target / "other.md").write_text("changed\n", encoding="utf-8")
        (target / "new.md").write_text("new\n", encoding="utf-8")
        put_back = rl.guard(before, target, "Maker")
        self.assertEqual((target / "index.txt").read_text(encoding="utf-8"), "color = green\nspeed = 3\n")
        self.assertEqual((target / "other.md").read_text(encoding="utf-8"), "keep\n")
        self.assertFalse((target / "new.md").exists())
        self.assertTrue(any("(motion)" in x for x in put_back))

    def test_a_gate_failure_undoes_the_turn(self):
        cfg = json.loads(json.dumps(CONFIG))
        cfg["refine"]["gate_cmd"] = ["python", "-I", "gate.py", "{target}"]
        self.write_config(cfg)
        outs = ["PASS t_a\nFAIL t_old", "FAIL t_a\nFAIL t_old"]
        rl.run = lambda cmd, timeout=0: (1, outs.pop(0))
        self.verdicts = [self.FAIL.format(n=1, rows="| 1 | R1 | `index.txt:1` | loud | use green |"),
                         self.FAIL.format(n=2, rows="| 1 | R1 | `index.txt:1` | loud | use green |")]
        self.edits = [lambda t: (t / "index.txt").write_text("color = green\n", encoding="utf-8")]
        self.assertEqual(self.go("--max-rounds", "2"), 1)
        b = self.board()
        self.assertIn("Test gate baseline (before any edit): exit 1, 1 passed, 1 failing", b)
        self.assertIn("edits this round were undone, they broke t_a", b)
        self.assertEqual((self.tmp / "reports" / "refine" / "1.0-home" / "run-1" / "sandbox.patch")
                         .read_text(encoding="utf-8"), "")

    def test_option_a_is_taken_and_a_true_stop_waits_then_resumes(self):
        self.verdicts = [self.FAIL.format(n=1, rows="| 1 | R2 | `index.txt:3` | title tone | A: say Welcome; B: keep "
                                                    "Home (owner) |\n| 2 | R3 | `index.txt:1` | needs a new token | "
                                                    "add a token to the guide (owner) |")]
        self.assertEqual(self.go("--no-gate"), 1)
        b = self.board()
        self.assertIn("### Loop's choices, round 1", b)
        self.assertIn("say Welcome (the loop's choice A)", self.calls[1][1])
        self.assertIn("result: waiting-owner", b)
        self.assertIn("needs a new token", waiting_part(b))
        self.verdicts = [self.PASS.format(n=2)]
        self.assertEqual(self.go("--no-gate", "--resume", "--note", "keep the token set"), 0)
        self.assertIn("keep the token set", self.calls[-1][1])
        self.assertIn("result: pass", self.board())

    def test_max_rounds_and_unknown_tokens(self):
        row = "| 1 | R1 | `index.txt:1` | loud | use green |"
        self.verdicts = [self.FAIL.format(n=i, rows=row) for i in (1, 2)]
        self.rows = [[{"rule": "X1", "where": "index.txt:1", "finding": "long", "fix": "wrap", "minor": False}]]
        self.assertEqual(self.go("--no-gate", "--max-rounds", "2"), 1)
        b = self.board()
        self.assertIn("result: needs-review", b)
        self.assertIn("| 1 | X1 | `index.txt:1` | long | wrap |", b)

    def test_rows_go_to_the_refiner_they_name(self):
        cfg = json.loads(json.dumps(CONFIG))
        cfg["refine"]["refiners"] = [{"label": "Maker", "role": "maker", "files": ["**/*"]},
                                     {"label": "Ui", "role": "ui-maker", "files": ["ui/*"], "rules": ["R10"]}]
        self.write_config(cfg)
        split = rl.split_rows(["| 1 | R1 | `a.txt:1` | x | y |", "| 2 | R10 | `a.txt:2` | x | y |",
                               "| 3 | R2 | `ui/b.txt:1` | x | y |", "| 4 | R1 | `a.txt:3` | x | (Ui) restyle |"])
        self.assertEqual([r[2] for r in split["Maker"]], ["1"])
        self.assertEqual([r[2] for r in split["Ui"]], ["2", "3", "4"])


class DomainCheck(Workspace):
    def test_every_fixture_with_an_expect_file_is_caught(self):
        fixtures = [p for p in sorted((TOOLS / "critic_fixtures").iterdir()) if (p / "expect.json").is_file()]
        self.assertTrue(fixtures)
        for f in fixtures:
            exp = json.loads((f / "expect.json").read_text(encoding="utf-8"))
            self.config_with(domain_check=exp.get("settings", {}))
            rows = dc.run(f)
            blocking = {r["rule"] for r in rows if not r["minor"]}
            for rid in exp["rules"]:
                self.assertIn(rid, blocking if exp.get("blocking", True) else {r["rule"] for r in rows}, f.name)
            if not exp["rules"]:
                self.assertEqual(rows, [], f.name)

    def test_exit_codes_json_rows_and_the_option_a_convention(self):
        self.config_with(domain_check={"x1": {"files": ["*.md"], "max": 10}})
        d = self.tmp / "doc"
        d.mkdir()
        (d / "a.md").write_text("short\n" + "x" * 15 + "\n" + "y" * 30 + "\n", encoding="utf-8")
        out = self.tmp / "rows.json"
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(dc.main(["--root", str(d), "--json", str(out)]), 1)
            self.assertEqual(dc.main(["--root", str(self.tmp / "nope")]), 2)
            self.assertEqual(dc.main(["--list"]), 0)
        rows = json.loads(out.read_text(encoding="utf-8"))
        self.assertEqual([r["where"] for r in rows], ["a.md:2", "a.md:3"])
        self.assertTrue(rows[0]["owner"] and rows[0]["fix"].startswith("A: wrap"))
        self.assertFalse(rows[1]["owner"])
        self.assertEqual(rl.choose([f"| 1 | X1 | `a.md:2` | long | {rows[0]['fix']} |"])[0][0][2], "A: wrap the line under 10")

    def test_registry_blocking_and_advisory_rows(self):
        @dc.rule("Z9", "every file ends with a newline")
        def newline(ctx, rep):
            for f in dc.files(ctx["root"], ["*.txt"]):
                if not f.read_text(encoding="utf-8").endswith("\n"):
                    rep.add("Z9", f, 1, "no final newline", "add one", minor=True)
        try:
            d = self.tmp / "z"
            d.mkdir()
            (d / "a.txt").write_text("x", encoding="utf-8")
            rows = dc.run(d)
            self.assertEqual([(r["rule"], r["minor"]) for r in rows], [("Z9", True)])
            with contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(dc.main(["--root", str(d)]), 0)            # advisory rows never fail the run
            self.assertEqual(dc.run(d, only={"X1"}), [])
        finally:
            dc.RULES.pop("Z9", None)


if __name__ == "__main__":
    print(f"generate.py: {'the real port' if REAL_GENERATE else 'not installed yet; using the stand-in'}")
    unittest.main(verbosity=1)
