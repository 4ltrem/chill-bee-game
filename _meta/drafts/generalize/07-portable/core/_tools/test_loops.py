#!/usr/bin/env python3
"""Tests for the loop core: agent_runner, generate, prose_check, critic_check, source_cache, spec_lint,
spec_factcheck, compare_page, votes_server, contact_sheet, mutate and code_map. No agent CLI, no network, no tokens.

    python -I _tools/test_loops.py

Each test builds its own throwaway workspace (a temp folder with `_tools/project.json`, pointed at through
PROJECT_ROOT) and replaces `generate.run_agent`, the one function loops call, with a fake. The agent_runner tests
use a tiny fake CLI that the test writes into its temp folder and points `command` at (run by path, never `-c`).
What this proves is the scripts' logic: round order, what each agent is shown, verdict parsing, the blackboard,
research routing, the token cap, crash handling, prompt modes, result parsers, transient classification, persona
prefix, vote pages and mutation verdicts. Whether a real agent writes well is checked by real runs. Standard library.
"""
import contextlib
import datetime
import http.client
import io
import json
import os
import re
import shutil
import sys
import tempfile
import threading
import time
import types
import unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))  # -I leaves the script's folder off sys.path
import agent_runner as ar  # noqa: E402
import code_map  # noqa: E402
import compare_page as cp  # noqa: E402
import contact_sheet  # noqa: E402
import critic_check as cc  # noqa: E402
import generate as g  # noqa: E402
import mutate  # noqa: E402
import project  # noqa: E402
import prose_check as pc  # noqa: E402
import source_cache as sc  # noqa: E402
import spec_factcheck as sf  # noqa: E402
import spec_lint as sl  # noqa: E402
import votes_server  # noqa: E402


class Temp(unittest.TestCase):
    """A throwaway workspace: temp root, `_tools/project.json`, PROJECT_ROOT pointing at it, project cache reset."""
    cfg = {}

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name).resolve()
        (self.root / "_tools").mkdir()
        self._env = os.environ.get("PROJECT_ROOT")
        os.environ["PROJECT_ROOT"] = str(self.root)
        self.configure(**self.cfg)

    def tearDown(self):
        if self._env is None:
            os.environ.pop("PROJECT_ROOT", None)
        else:
            os.environ["PROJECT_ROOT"] = self._env
        project.reset()
        self.tmp.cleanup()

    def configure(self, **cfg):
        (self.root / "_tools" / "project.json").write_text(json.dumps(cfg), encoding="utf-8")
        project.reset()

    def write(self, rel, text):
        p = self.root / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8")
        return p


# ================================================================================================ agent_runner
FAKE_CLI = r'''
import json, os, sys, time
args = sys.argv[1:]
mode = os.environ.get("FAKE_MODE", "plain")
if "--stdin" in args:
    prompt = sys.stdin.read()
elif "--file" in args:
    prompt = open(args[args.index("--file") + 1], encoding="utf-8").read()
else:
    prompt = args[-1]
json.dump({"args": args, "prompt": prompt, "headless": os.environ.get("AGENT_HEADLESS"),
           "role": os.environ.get("AGENT_ROLE"), "extra": os.environ.get("FAKE_EXTRA")},
          open(os.environ["FAKE_LOG"], "w", encoding="utf-8"))
if mode == "stream":
    print(json.dumps({"type": "assistant", "message": {"content": [{"type": "tool_use", "name": "Read"}]}}))
    print("not json: ignored")
    print(json.dumps({"type": "result", "subtype": "success", "is_error": False, "result": "reply to " + prompt[:12],
                      "num_turns": 3, "duration_ms": 2500, "session_id": "s1",
                      "usage": {"input_tokens": 10, "output_tokens": 5, "cache_creation_input_tokens": 1,
                                "cache_read_input_tokens": 4}, "modelUsage": {"m-1": {}}}))
elif mode == "maxturns":
    print(json.dumps({"type": "result", "subtype": "error_max_turns", "is_error": True, "result": "partial",
                      "num_turns": 2, "usage": {"input_tokens": 1, "output_tokens": 1}}))
elif mode == "iserror":
    print(json.dumps({"type": "result", "subtype": "error", "is_error": True, "result": "API Error: 529 overloaded_error"}))
elif mode == "plain":
    print("plain reply")
elif mode == "codex":
    print(json.dumps({"type": "thread.started", "thread_id": "t1"}))
    print(json.dumps({"type": "item.completed", "item": {"type": "agent_message", "text": "codex says hi"}}))
    print(json.dumps({"type": "turn.completed", "usage": {"input_tokens": 7, "cached_input_tokens": 2, "output_tokens": 3}}))
elif mode == "kilo":
    print(json.dumps({"type": "text", "part": {"type": "text", "text": "Hel"}}))
    print(json.dumps({"type": "text", "part": {"type": "text", "text": "lo"}}))
elif mode == "jsondoc":
    print(json.dumps({"result": "one document", "usage": {"input_tokens": 2, "output_tokens": 2}, "model": "mm"}))
elif mode == "fail":
    sys.stderr.write("boom: bad flag")
    sys.exit(3)
elif mode == "transient":
    sys.stderr.write("fetch failed: ECONNRESET")
    sys.exit(1)
elif mode == "sleep":
    time.sleep(30)
'''


class RunnerTest(Temp):
    def setUp(self):
        super().setUp()
        self.cli = self.write("fake_cli.py", FAKE_CLI)
        self.log = self.root / "fake.log.json"

    def runner(self, mode="plain", command=None, **over):
        cfg = {"command": [sys.executable, str(self.cli), "--stdin"], "prompt_via": "stdin", "persona_mode": "flag",
               "result_format": "plain", "default_tools": "",
               "env": {"FAKE_MODE": mode, "FAKE_LOG": str(self.log)}}
        cfg.update(over)
        if command:
            cfg["command"] = command
        self.configure(agent_runner=cfg)

    def seen(self):
        return json.loads(self.log.read_text(encoding="utf-8"))

    def test_stdin_prompt_env_and_plain_parsing(self):
        self.runner("plain")
        reply, usage = ar.run("critic", "hello there")
        self.assertEqual(reply, "plain reply")
        got = self.seen()
        self.assertEqual((got["prompt"], got["headless"], got["role"]), ("hello there", "1", "critic"))
        self.assertIsNone(usage["tokens"])      # a plain CLI reports nothing: unknown stays None
        self.assertIsNone(usage["turns"])
        self.assertIsInstance(usage["seconds"], int)   # wall time is always known
        self.assertTrue(usage["start"].endswith("Z") and usage["end"].endswith("Z"))

    def test_extra_env_is_passed_and_headless_cannot_be_unset(self):
        self.runner("plain", env={"FAKE_MODE": "plain", "FAKE_LOG": str(self.log), "FAKE_EXTRA": "yes", "AGENT_HEADLESS": "0"})
        ar.run("a", "p")
        self.assertEqual((self.seen()["extra"], self.seen()["headless"]), ("yes", "1"))

    def test_arg_prompt_is_the_last_argument(self):
        self.runner("plain", command=[sys.executable, str(self.cli), "--agent", "{agent}"], prompt_via="arg")
        ar.run("critic", "a prompt with spaces\nand a second line")
        got = self.seen()
        self.assertEqual(got["args"][-1], "a prompt with spaces\nand a second line")
        self.assertEqual(got["args"][:2], ["--agent", "critic"])

    def test_arg_prompt_placeholder_slot(self):
        self.runner("plain", command=[sys.executable, str(self.cli), "--p", "{prompt}", "--tail"], prompt_via="arg")
        ar.run("critic", "P {agent}")   # placeholder-looking text inside the prompt is not expanded
        self.assertEqual(self.seen()["args"], ["--p", "P {agent}", "--tail"])

    def test_file_prompt_is_a_temp_file_removed_afterwards(self):
        self.runner("plain", command=[sys.executable, str(self.cli), "--file", "{prompt_file}"], prompt_via="file")
        ar.run("critic", "from a file")
        got = self.seen()
        self.assertEqual(got["prompt"], "from a file")
        self.assertFalse(os.path.exists(got["args"][1]))

    def test_claude_stream_json_parsing(self):
        self.runner("stream", result_format="claude-stream-json")
        reply, usage = ar.run("critic", "hello there world")
        self.assertEqual(reply, "reply to hello there ")
        self.assertEqual((usage["tokens"], usage["turns"], usage["seconds"]), (20, 3, 2))   # 10+5+1+4, 2.5 s rounds to 2
        self.assertEqual((usage["session_id"], usage["model"], usage["subtype"]), ("s1", "m-1", "success"))

    def test_the_live_feed_is_optional_and_gets_tool_calls(self):
        self.runner("stream", result_format="claude-stream-json")
        events = []
        fake = types.SimpleNamespace(start=lambda *a, **k: "key", end=lambda *a, **k: None,
                                     tool_line=lambda msg: "Read", event=lambda *a: events.append(a),
                                     note=lambda *a, **k: None)
        with mock.patch.object(ar, "live", fake):
            ar.run("critic", "p")
        self.assertEqual(events, [("tool", "critic", "Read")])
        with mock.patch.object(ar, "live", None):   # no live module at all
            self.assertEqual(ar.run("critic", "p")[0], "reply to p")

    def test_max_turns_is_a_stop_not_a_crash_and_adds_the_flag(self):
        self.runner("maxturns", result_format="claude-stream-json", max_turns_args=["--max-turns", "{max_turns}"])
        reply, usage = ar.run("maker", "p", max_turns=7)
        self.assertTrue(reply.startswith("(stopped at the 7-turn cap before a reply)"))
        self.assertEqual(usage["subtype"], "error_max_turns")
        self.assertEqual(self.seen()["args"][-2:], ["--max-turns", "7"])
        ar.run("maker", "p")   # no cap given: no flag
        self.assertNotIn("--max-turns", self.seen()["args"])

    def test_json_formats_codex_kilo_and_one_document(self):
        self.runner("codex", result_format="json")
        reply, usage = ar.run("critic", "p")
        self.assertEqual((reply, usage["tokens"], usage["session_id"]), ("codex says hi", 10, "t1"))
        self.assertIsNone(usage["turns"])
        self.runner("kilo", result_format="json")
        self.assertEqual(ar.run("critic", "p")[0], "Hello")   # text parts of a stream form one reply
        self.runner("jsondoc", result_format="json")
        reply, usage = ar.run("critic", "p")
        self.assertEqual((reply, usage["tokens"], usage["model"]), ("one document", 4, "mm"))

    def test_tools_placeholder_is_dropped_with_its_flag_when_empty(self):
        cmd = [sys.executable, str(self.cli), "--stdin", "--allowedTools", "{tools}"]
        self.runner("plain", command=cmd, default_tools="")
        ar.run("critic", "p")
        self.assertNotIn("--allowedTools", self.seen()["args"])
        ar.run("critic", "p", tools="Read,Grep")
        self.assertEqual(self.seen()["args"][-2:], ["--allowedTools", "Read,Grep"])
        self.runner("plain", command=cmd, default_tools="WebFetch")
        ar.run("critic", "p")
        self.assertEqual(self.seen()["args"][-1], "WebFetch")

    def test_persona_prefix_reads_the_role_and_maps_tier_to_model_and_tools_to_sandbox(self):
        self.write("roles/critic.md", "---\nname: critic\ntier: cheap\n---\nYou are the critic. Be brief.\n")
        self.configure(models={"cheap": {"codex": "small-model", "kilo": "other"}},
                       agent_runner={"preset": "codex", "result_format": "plain",
                                     "command": [sys.executable, str(self.cli), "--stdin", "-m", "{model}",
                                                 "--sandbox", "{sandbox}"],
                                     "env": {"FAKE_MODE": "plain", "FAKE_LOG": str(self.log)}})
        ar.run("critic", "Judge this.", tools="Read,Grep,Glob")
        got = self.seen()
        self.assertTrue(got["prompt"].startswith("You are the critic. Be brief."))
        self.assertTrue(got["prompt"].endswith("Judge this."))
        self.assertNotIn("name: critic", got["prompt"])   # frontmatter dropped
        self.assertEqual(got["args"][-4:], ["-m", "small-model", "--sandbox", "read-only"])
        ar.run("critic", "Write it.", tools="Read,Edit")
        self.assertEqual(self.seen()["args"][-1], "workspace-write")

    def test_persona_prefix_without_a_model_drops_the_model_flag_and_a_missing_role_is_an_error(self):
        self.write("roles/maker.md", "Just a body, no frontmatter.\n")
        self.runner("plain", persona_mode="prefix", command=[sys.executable, str(self.cli), "--stdin", "-m", "{model}"])
        ar.run("maker", "go")
        self.assertNotIn("-m", self.seen()["args"])
        with self.assertRaises(ar.AgentError) as cm:
            ar.run("nobody", "go")
        self.assertIn("role file not found", str(cm.exception))

    def test_failure_is_an_agent_error_with_stderr_and_transient_is_classified(self):
        self.runner("fail")
        with self.assertRaises(ar.AgentError) as cm:
            ar.run("critic", "p")
        self.assertNotIsInstance(cm.exception, ar.Transient)
        self.assertIn("boom: bad flag", str(cm.exception))
        self.assertIn("exit 3", str(cm.exception))
        self.runner("transient")
        with self.assertRaises(ar.Transient):
            ar.run("critic", "p")
        self.runner("iserror", result_format="claude-stream-json")   # an API overload reported inside the result
        with self.assertRaises(ar.Transient):
            ar.run("critic", "p")

    def test_transient_regex_is_configurable(self):
        self.runner("fail", transient_regex="bad flag")
        with self.assertRaises(ar.Transient):
            ar.run("critic", "p")
        self.assertTrue(ar.TRANSIENT.search("API Error: 503 service"))
        self.assertTrue(ar.TRANSIENT.search("read ECONNRESET"))
        self.assertFalse(ar.TRANSIENT.search("the agent said no"))

    def test_timeout_kills_the_call(self):
        self.runner("sleep", timeout=1)
        t0 = time.time()
        with self.assertRaises(ar.AgentError) as cm:
            ar.run("critic", "p")
        self.assertIn("timed out", str(cm.exception))
        self.assertLess(time.time() - t0, 20)

    def test_timeout_per_turn_applies_when_the_tool_has_no_turn_cap(self):
        self.runner("sleep", timeout_per_turn=1, max_turns_args=[])
        with self.assertRaises(ar.AgentError) as cm:
            ar.run("critic", "p", max_turns=1)
        self.assertIn("timed out after 1 s", str(cm.exception))

    def test_a_missing_cli_is_an_agent_error(self):
        self.runner("plain", command=["definitely-not-installed-cli-xyz", "--x"])
        with self.assertRaises(ar.AgentError) as cm:
            ar.run("critic", "p")
        self.assertIn("not found on PATH", str(cm.exception))

    def test_presets_are_complete_and_the_unverified_ones_say_so(self):
        self.assertEqual(sorted(ar.PRESETS), ["claude-code", "codex", "kilo"])
        for name, preset in ar.PRESETS.items():
            for key in ("command", "prompt_via", "persona_mode", "result_format"):
                self.assertIn(key, preset, name)
        src = (TOOLS / "agent_runner.py").read_text(encoding="utf-8")
        self.assertEqual(src.count("unverified: CLI not installed where this was built"), 2)   # kilo and codex
        shown = ar.expand(ar.PRESETS["claude-code"]["command"], {"agent": "critic", "tools": "Read,Grep"})
        self.assertEqual(shown[:5], ["claude", "-p", "--agent", "critic", "--output-format"])
        self.assertEqual(shown[-2:], ["--allowedTools", "Read,Grep"])
        self.assertEqual(ar.PRESETS["codex"]["persona_mode"], "prefix")
        self.assertEqual(ar.PRESETS["kilo"]["prompt_via"], "arg")
        self.configure()
        self.assertEqual(ar.config()["preset"], "claude-code")   # the default
        self.configure(agent_runner={"preset": "nope"})
        with self.assertRaises(ar.AgentError):
            ar.config()


# ================================================================================================ generate
BAD, GOOD = "The moon is made of cheese.", "The moon is made of rock."
ROWS = {  # the finding a scripted FAIL carries
    "FAIL": "| 1 | Style | \"x\" | Tone | reword |",
    "FAIL:source": f"| 1 | Facts | \"{BAD}\" | Sources | Find a source that supports it |",
    "FAIL:other": "| 1 | Facts | \"x\" | Wording | rephrase it |",
}
DOC = ("# Spec\n## Mechanics\n### 2. Phase One Intake & Review\n* **Stage 1: Intake (Manual)**\n"
       "### 4. Layout, Grid & Units\n### 7. Overview & Onboarding\n* **Track C: Support Plan**\n"
       "### 9. Screens & Menus\n## Visual Identity\n### Release Tiers & Phases\n## Glossary\n"
       "### Currencies & Credits\n| Term | Meaning |\n|---|---|\n| Bonus points | — | **Rejected.** Extra. |\n")
BAD_CITE = "| Order | SPEC §9 Release Tiers | ✓ SPEC |"


class Fake:
    """Stands in for run_agent. verdicts: what the critic says on each call, in order."""

    def __init__(self, root, verdicts, tokens=1, crash_on=None, projects=None):
        self.root, self.verdicts, self.tokens, self.crash_on = root, list(verdicts), tokens, crash_on
        self.projects = projects  # when set, each call leaves a transcript there, as a CLI that keeps them does
        self.calls, self.prompts = [], []

    def __call__(self, agent, prompt):
        self.calls.append(agent)
        self.prompts.append(prompt)
        if self.crash_on == len(self.calls):
            raise g.AgentError("simulated CLI failure")
        draft, reply = self.root / "drafts" / "x.md", ""
        if agent == g.WRITER:
            if draft.is_file():  # a revision: change only the bad line
                draft.write_text(draft.read_text(encoding="utf-8").replace(BAD, GOOD), encoding="utf-8")
            else:  # a new draft, with the known error in it
                draft.write_text(f"---\nauthor: maker\nstatus: draft\n---\n# X\n**Sources:** SPEC.md\n{BAD}\n",
                                 encoding="utf-8")
        elif agent == g.RESEARCHER:
            path = re.search(r"`(research/[^`]+\.md)`", prompt).group(1)
            (self.root / path).write_text("---\nauthor: researcher\ntype: research\nstatus: draft\n---\n# Brief\n",
                                          encoding="utf-8")
        else:
            n = re.search(r"round (\d+)", prompt).group(1)
            said = self.verdicts.pop(0)
            reply = (f"Here is my verdict.\n\n```\n### Critic, round {n}\nVERDICT: {said.split(':')[0]}\n"
                     f"Checked:\n- Tone: ok\n| # | Check | Quote from draft | Section | Fix |\n"
                     f"|---|---|---|---|---|\n{ROWS.get(said, '')}\n```")
        usage = {"tokens": self.tokens, "turns": 1, "seconds": 1}
        if self.projects:
            sid = f"session-{len(self.calls)}"
            (self.projects / f"{sid}.jsonl").write_text('{"type":"assistant"}\n', encoding="utf-8")
            usage["session_id"] = sid
        return reply, usage


class Workspace(Temp):
    """A throwaway workspace with generate.py pointed at it; no tests of its own."""
    cfg = {"generate": {"types": ["story", "journal"], "research_types": ["journal"]}}

    def setUp(self):
        super().setUp()
        for folder in ("drafts", "research", "_meta"):
            (self.root / folder).mkdir()
        for name in (g.WRITER, g.CRITIC, g.RESEARCHER):
            self.write(f"roles/{name}.md", f"---\nname: {name}\nmodel: sonnet\n---\n")
        self.rows = []
        stub = types.SimpleNamespace(parse_ts=lambda s: s, usage_at=lambda *a, **k: (None, None),
                                     upsert=lambda row, root: self.rows.append(row))
        self.saved = g.ROOT, g.run_agent, g.runlog, g.measure
        g.ROOT, g.runlog = self.root, stub
        g.measure = lambda path: {"final": 701, "calls": 1}

    def tearDown(self):
        g.ROOT, g.run_agent, g.runlog, g.measure = self.saved
        super().tearDown()

    def run_main(self, fake, *args):
        g.run_agent = fake
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            g.main(["x", *args])
        return out.getvalue()

    def new(self, fake, *extra, kind="story"):
        return self.run_main(fake, "--type", kind, "--request", "a test request", *extra)

    def status(self):
        return g.get_front(self.root / "drafts" / "x.md", "status")

    def board(self, run=None):
        runs = self.root / "drafts" / "_runs" / "x"
        return ((runs / f"run-{run}" if run else g.run_dir(runs, newest=True)) / "blackboard.md").read_text(encoding="utf-8")


class GenerateTest(Workspace):
    def test_the_public_names_other_loops_import_exist(self):
        for name in ("ROOT WRITER CRITIC RESEARCHER NAMES TYPES LOG_TABLE RUNS ASKS_FOR_SOURCE BOARD_LINE AgentError "
                     "Transient TRANSIENT run_agent stream_agent live LIVE_FILE set_live_tag live_update projects_dir "
                     "keep_transcript append board_start waiting resumed run_dir calls_file finish_board critic_block "
                     "verdict_of verdict fail_rows cap_stop set_front get_front model_of briefs next_brief research "
                     "now_iso log_runs fmt finish main prose_check voice_check source_cache").split():
            self.assertTrue(hasattr(g, name), name)
        self.assertIs(g.AgentError, ar.AgentError)
        self.assertTrue(issubclass(g.Transient, g.AgentError))

    def test_run_agent_delegates_to_the_runner(self):
        seen = {}
        with mock.patch.object(ar, "run", side_effect=lambda *a, **k: seen.update(a=a, k=k) or ("r", {})):
            self.assertEqual(g.run_agent("critic", "p", tools="Read", max_turns=5), ("r", {}))
        self.assertEqual((seen["a"], seen["k"]["tools"], seen["k"]["max_turns"], seen["k"]["cwd"]),
                         (("critic", "p"), "Read", 5, self.root))

    def test_new_draft_passes_in_round_one(self):
        fake = Fake(self.root, ["PASS"])
        self.new(fake)
        self.assertEqual(fake.calls, [g.WRITER, g.CRITIC])
        self.assertEqual(self.status(), "draft")
        self.assertIn("result: draft", self.board())

    def test_critic_is_shown_the_draft_and_its_block_lands_on_the_blackboard(self):
        fake = Fake(self.root, ["PASS"])
        self.new(fake)
        self.assertIn(BAD, fake.prompts[1])  # the draft is in the critic's prompt
        self.assertNotIn("blackboard", fake.prompts[1].lower())  # it is never sent to the file
        board = self.board()
        self.assertIn("### Critic, round 1\nVERDICT: PASS", board)
        self.assertNotIn("```", board)  # fences and chatter are stripped
        self.assertNotIn(BAD, board)  # the draft goes by reference (an input), the verdict inline (an output)
        snap = self.root / "drafts" / "_runs" / "x" / "run-1" / "round-1.md"
        self.assertIn(BAD, snap.read_text(encoding="utf-8"))
        self.assertIn("`drafts/_runs/x/run-1/round-1.md`", board)
        self.assertTrue(board.startswith("---\nslug: x\n") and board.count("## Result") == 1)

    def test_fail_then_pass_hands_out_slices(self):
        fake = Fake(self.root, ["FAIL", "PASS"])
        self.new(fake)
        maker2, critic2 = fake.prompts[2], fake.prompts[3]
        self.assertIn(ROWS["FAIL"], maker2)  # the maker gets the FAIL rows, not the blackboard
        self.assertNotIn("blackboard", maker2.lower())
        self.assertIn(f"-{BAD}", critic2)  # the critic gets the diff and its old verdict
        self.assertIn("Your round 1 verdict", critic2)
        self.assertNotIn("author: maker", critic2)  # not the full draft again
        round2 = self.board()[self.board().index("## Round 2"):]
        self.assertIn(f"+{GOOD}", round2)
        self.assertNotIn("~~~~markdown", round2)

    def test_three_fails_need_review(self):
        self.new(Fake(self.root, ["FAIL", "FAIL", "FAIL"]))
        self.assertEqual(self.status(), "needs-review")
        self.assertIn("Still FAIL after 3 round(s)", self.board())

    def test_unparseable_verdict_is_retried_then_fails_the_run(self):
        fake = Fake(self.root, ["PASS"])
        replies = []
        fake_reply = lambda agent, prompt: (replies.append(1) or "no block here", {"tokens": 1, "turns": 1, "seconds": 1}) \
            if agent == g.CRITIC else fake(agent, prompt)
        with self.assertRaises(SystemExit):
            self.run_main(fake_reply, "--type", "story", "--request", "r")
        self.assertEqual(len(replies), 2)   # one retry
        self.assertIn("result: failed", self.board())

    def test_token_cap_stops_before_a_new_round(self):
        fake = Fake(self.root, ["FAIL", "PASS"], tokens=300_000)
        out = self.new(fake, "--max-tokens", "500000")
        self.assertEqual(fake.calls, [g.WRITER, g.CRITIC])
        self.assertIn("token cap reached", out)
        self.assertEqual(self.status(), "needs-review")

    def test_token_cap_lists_open_rows_owner_and_rerun_command(self):
        out = self.new(Fake(self.root, ["FAIL", "PASS"], tokens=300_000), "--max-tokens", "500000")
        cmd = "python -I _tools/generate.py x --revise --max-tokens 500000"
        for text in (out, self.board()):
            self.assertIn("Open FAIL rows (1):", text)
            self.assertIn(f"- Maker: {ROWS['FAIL']}", text)
            self.assertIn(cmd, text)

    def test_token_cap_gives_source_rows_to_the_researcher_on_a_researched_run(self):
        out = self.new(Fake(self.root, ["FAIL:source", "PASS"], tokens=300_000), "--max-tokens", "500000", kind="journal")
        self.assertIn(f"- Researcher: {ROWS['FAIL:source']}", out)
        self.assertIn(f"- Researcher: {ROWS['FAIL:source']}", self.board())

    def test_unknown_token_counts_never_break_a_run(self):
        fake = Fake(self.root, ["PASS"], tokens=None)
        self.new(fake)
        self.assertIn("| Maker, round 1 | — |", self.board())   # shown as a dash, counted as 0
        self.assertEqual(self.status(), "draft")

    def test_researched_types_run_research_first_and_the_maker_cites_the_brief(self):
        fake = Fake(self.root, ["PASS"])
        self.new(fake, kind="journal")
        self.assertEqual(fake.calls, [g.RESEARCHER, g.WRITER, g.CRITIC])
        self.assertIn("`research/x.md`", fake.prompts[1])
        self.assertIn("Brief: `research/x.md`", self.board())

    def test_no_research_skips_the_researcher(self):
        fake = Fake(self.root, ["PASS"])
        self.new(fake, "--no-research", kind="journal")
        self.assertEqual(fake.calls, [g.WRITER, g.CRITIC])

    def test_source_fail_goes_to_the_researcher_before_the_maker(self):
        fake = Fake(self.root, ["FAIL:source", "PASS"])
        self.new(fake, kind="journal")
        self.assertEqual(fake.calls, [g.RESEARCHER, g.WRITER, g.CRITIC, g.RESEARCHER, g.WRITER, g.CRITIC])
        self.assertIn(ROWS["FAIL:source"], fake.prompts[3])
        self.assertTrue((self.root / "research" / "x-2.md").is_file())
        self.assertIn("`research/x.md`, `research/x-2.md`", fake.prompts[4])

    def test_a_non_source_fail_does_not_call_the_researcher(self):
        fake = Fake(self.root, ["FAIL:other", "PASS"])
        self.new(fake, kind="journal")
        self.assertEqual(fake.calls.count(g.RESEARCHER), 1)  # only the initial brief

    def test_revise_unedited_pass_keeps_status(self):
        self.new(Fake(self.root, ["PASS"]))
        g.set_front(self.root / "drafts" / "x.md", status="approved")
        fake = Fake(self.root, ["PASS"])
        self.run_main(fake, "--revise")
        self.assertEqual(fake.calls, [g.CRITIC])
        self.assertEqual(self.status(), "approved")
        self.assertIn("unchanged from the previous run", self.board(2))

    def test_revise_with_notes_calls_the_maker_first(self):
        self.new(Fake(self.root, ["PASS"]))
        g.set_front(self.root / "drafts" / "x.md", status="approved")
        fake = Fake(self.root, ["PASS"])
        self.run_main(fake, "--revise", "--request", "fix the moon line")
        self.assertEqual(fake.calls, [g.WRITER, g.CRITIC])
        self.assertIn("fix the moon line", fake.prompts[0])
        self.assertEqual(self.status(), "draft")

    def test_revise_researched_type_without_a_brief_verifies_the_draft(self):
        self.new(Fake(self.root, ["PASS"]), "--no-research", kind="journal")
        fake = Fake(self.root, ["PASS"])
        self.run_main(fake, "--revise")
        self.assertEqual(fake.calls, [g.RESEARCHER, g.CRITIC])
        self.assertIn("Verify the real-world claims in `drafts/x.md`", fake.prompts[0])

    def test_crash_marks_failed_and_a_fresh_run_replaces_it(self):
        with self.assertRaises(SystemExit):
            self.new(Fake(self.root, [], crash_on=1))
        self.assertIn("result: failed", self.board())
        self.new(Fake(self.root, ["PASS"]))
        self.assertIn("result: draft", self.board())
        self.assertIn("result: failed", self.board(1))                      # the failed run stays as history
        self.assertEqual(sorted(p.name for p in (self.root / "drafts" / "_runs" / "x").iterdir()), ["run-1", "run-2"])

    def test_a_finished_run_is_not_overwritten(self):
        self.new(Fake(self.root, ["PASS"]))
        with self.assertRaises(SystemExit):
            self.new(Fake(self.root, ["PASS"]))

    def test_calls_are_logged_with_names_and_the_log_is_optional(self):
        self.new(Fake(self.root, ["FAIL:source", "PASS"]), kind="journal")
        self.assertEqual(len(self.rows), 6)
        self.assertTrue(all(r["table"] == "Generated drafts" for r in self.rows))
        researcher = next(r for r in self.rows if r["agent"] == "Researcher" and r["run"] == "x, round 2")
        self.assertEqual((researcher["model"], researcher["total_processed"], researcher["turns"]), ("Sonnet", 1, 1))
        self.assertIn(("Critic", "x, round 1"), [(r["agent"], r["run"]) for r in self.rows])
        g.runlog = None   # no runlog module: nothing logged, nothing breaks
        g.log_runs("x", [(g.WRITER, 1, {"tokens": 1})])

    def test_transcripts_move_into_the_run_folder_when_the_tool_keeps_them(self):
        projects = self.root / "projects"
        projects.mkdir()
        (projects / "session-1").mkdir()  # tool results saved beside the maker's transcript (call 1)
        self.configure(generate=self.cfg["generate"], agent_runner={"transcripts": f"{projects.as_posix()}/{{session_id}}.jsonl"})
        self.new(Fake(self.root, ["FAIL", "PASS"], projects=projects))
        runs = list((self.root / "_meta" / "sessions" / "runs").iterdir())
        self.assertEqual(len(runs), 1)
        self.assertTrue(runs[0].name.endswith("-x-run-1"))
        self.assertEqual(sorted(p.name for p in runs[0].iterdir()),
                         ["critic-round-1.jsonl", "critic-round-2.jsonl", "maker-round-1", "maker-round-1.jsonl",
                          "maker-round-2.jsonl"])
        self.assertEqual(list(projects.iterdir()), [])  # nothing left behind
        self.assertIn(f"Transcripts: `_meta/sessions/runs/{runs[0].name}/`", self.board())
        maker = next(r for r in self.rows if r["agent"] == "Maker" and r["run"] == "x, round 1")
        self.assertEqual((maker["total_processed"], maker["final_context"]), (1, 701))

    def test_without_a_transcripts_setting_nothing_moves(self):
        projects = self.root / "projects"
        projects.mkdir()
        self.new(Fake(self.root, ["PASS"], projects=projects))
        self.assertEqual(len(list(projects.iterdir())), 2)   # the fake's files stay where the tool left them
        self.assertIsNone(g.projects_dir())

    def test_a_repeated_label_never_overwrites_a_kept_transcript(self):
        projects, dest = self.root / "projects", self.root / "runs"
        projects.mkdir()
        self.configure(agent_runner={"transcripts": f"{projects.as_posix()}/{{session_id}}.jsonl"})
        for n in (1, 2):   # the same step ran twice in one run
            (projects / f"s{n}.jsonl").write_text('{"type":"assistant"}\n', encoding="utf-8")
            u = {"session_id": f"s{n}"}
            g.keep_transcript(u, dest, "fix-1-maker")
            self.assertEqual(u["calls"], 1)
        self.assertEqual(sorted(p.name for p in dest.iterdir()), ["fix-1-maker-2.jsonl", "fix-1-maker.jsonl"])

    def test_board_helpers(self):
        board = self.root / "b" / "blackboard.md"
        g.board_start(board, {"slug": "s"}, "T", "the request")
        g.waiting(board, "pick A or B")
        self.assertIn("## Waiting for the owner", board.read_text(encoding="utf-8"))
        g.resumed(board, "went with A")
        self.assertEqual(g.get_front(board, "result"), "running")
        total = g.finish_board(board, [("a", {"tokens": 5, "turns": None, "seconds": 2}),
                                       ("b", {"tokens": None, "turns": 1, "seconds": None, "final": 9})], "draft", "done")
        self.assertEqual(total, 5)
        text = board.read_text(encoding="utf-8")
        self.assertIn("| a | 5 | — | — | 2 s |", text)
        self.assertIn("| b | — | 9 | 1 | — |", text)
        total = g.finish_board(board, [("c", {"tokens": 1, "turns": 1, "seconds": 1})], "draft", "again")   # a resume adds
        self.assertEqual((total, text.count("## Result"), board.read_text(encoding="utf-8").count("## Result")), (6, 1, 1))
        self.assertEqual(g.run_dir(self.root / "r"), self.root / "r" / "run-1")
        self.assertEqual(g.fail_rows("| 1 | A | x |\n| 2 | B (minor) | y |\nnot a row"), ["| 1 | A | x |"])
        self.assertEqual(g.verdict_of("VERDICT: **FAIL**"), "FAIL")


class ScriptCheckLoopTest(Workspace):
    def agents(self, fake, bad_on, fixed_on):
        """The fake, with the maker adding a wrong citation on its call bad_on and removing it on fixed_on."""
        (self.root / "SPEC.md").write_text(DOC, encoding="utf-8")
        draft, calls = self.root / "drafts" / "x.md", []

        def agent(name, prompt):
            reply = fake(name, prompt)
            if name == g.WRITER:
                calls.append(1)
                text = draft.read_text(encoding="utf-8")
                if len(calls) == bad_on:
                    draft.write_text(text + BAD_CITE + "\n", encoding="utf-8")
                elif len(calls) == fixed_on:
                    draft.write_text(text.replace(BAD_CITE + "\n", ""), encoding="utf-8")
            return reply
        return agent

    def test_script_fail_goes_to_the_maker_without_a_critic_call(self):
        fake = Fake(self.root, ["PASS"])
        self.new(self.agents(fake, 1, 2))
        self.assertEqual(fake.calls, [g.WRITER, g.WRITER, g.CRITIC])
        self.assertIn("### Script check, round 1\nVERDICT: FAIL", self.board())
        self.assertIn("SPEC §9 Release Tiers", fake.prompts[1])  # the maker gets the script's row
        self.assertIn("~~~~markdown", fake.prompts[2])  # the critic's first look is the whole draft
        self.assertNotIn("Your round", fake.prompts[2])
        self.assertIn("### Script check, round 2\nVERDICT: PASS", self.board())
        self.assertEqual(self.status(), "draft")

    def test_critic_diff_starts_from_the_draft_it_judged(self):
        fake = Fake(self.root, ["FAIL", "PASS"])
        self.new(self.agents(fake, 2, 3))  # round 2: the maker fixes the critic's row but adds a bad citation
        self.assertEqual(fake.calls, [g.WRITER, g.CRITIC, g.WRITER, g.WRITER, g.CRITIC])
        critic2 = fake.prompts[4]
        self.assertIn("Your round 1 verdict", critic2)
        self.assertIn(f"-{BAD}", critic2)
        self.assertNotIn("§9", critic2)  # the citation came and went between its looks

    def test_check_script_can_be_turned_off_or_named(self):
        self.configure(generate=dict(self.cfg["generate"], check_script=None))
        fake = Fake(self.root, ["PASS"])
        self.new(self.agents(fake, 1, 2))   # the bad citation is never looked at
        self.assertEqual(fake.calls, [g.WRITER, g.CRITIC])


# ================================================================================================ prose_check
def vc(text, terms=(), rules=None):
    return pc.check(text, DOC, terms=list(terms), rules=rules)


class ProseCheckTest(Temp):
    def test_sources_line_forms_that_name_real_sections_pass(self):
        v, block = vc('**Sources:** `SPEC.md` (Overview & Onboarding: "a guide (e.g., a queen; TBD)", '
                      "Phase One Intake & Review §2, Layout Grid & Units; Track C: Support Plan — "
                      "its table, Glossary > Currencies & Credits), `notes.md`.\nSPEC §2 Stage 1 says so.")
        self.assertEqual(v, "PASS", block)
        self.assertIn("Layout Grid & Units", block)

    def test_a_wrong_number_or_an_unknown_name_fails(self):
        v, block = vc(f"**Sources:** `SPEC.md` (Overview & Onboarding §4, Track D).\n{BAD_CITE}\n{BAD_CITE}")
        self.assertEqual(v, "FAIL")
        self.assertIn("numbered §7, not §4", block)
        self.assertIn("| Sources (R1) | \"Track D\"", block)
        self.assertIn('§9 is "Screens & Menus"', block)
        self.assertEqual(block.count("SPEC §9 Release Tiers"), 2)  # listed once as checked, one row, though cited twice
        self.assertEqual(len(g.fail_rows(block)), 3)

    def test_empty_or_placeholder_table_cells_fail(self):
        v, block = vc("# X\n| # | EN | FR |\n|---|---|---|\n| 1 | Hello | Bonjour |\n| 2 | Bye | to write |\n"
                      "| 3 | Hi | |\nThe name is TBD for now.\n")
        self.assertEqual(v, "FAIL")
        self.assertEqual(len(g.fail_rows(block)), 2)  # rows 2 and 3; the sentence stays with the critic
        self.assertIn("Completeness (R3): 2", block)

    def test_glossary_and_listed_terms(self):
        v, block = vc("# X\nThe bonus points help.\n")  # Rejected in the glossary: blocks
        self.assertEqual((v, len(g.fail_rows(block))), ("FAIL", 1))
        terms = [{"pattern": "utili[sz]e", "use": "use", "section": "Style", "confirmed": False}]
        v, block = vc("# X\nWe utilize tools.\n## 2. Texte (FR)\nOn utilize en francais.\n", terms)
        self.assertEqual(v, "PASS")  # unconfirmed: a (minor) row only
        self.assertIn('(minor) "We utilize tools."', block)
        self.assertNotIn("en francais", block)  # second-language sections are skipped
        terms[0]["confirmed"] = True
        self.assertEqual(vc("We utilise tools.", terms)[0], "FAIL")

    def test_word_limits_and_the_fact_tag_citation_rule(self):
        rules = pc.load_rules()
        rules["rules"].update(max_words_per_line=5, max_words_total=12, min_words_total=0)
        v, block = vc("# T\nThis line has far too many words in it.\nShort one.\n| a | b |\n|---|---|\n", rules=rules)
        self.assertEqual(v, "FAIL")
        self.assertIn("9 words; at most 5 per line", block)
        self.assertNotIn("Short one", block)
        self.assertIn("at most 12 words in all", vc("one two three four five.\n" * 3, rules=rules)[1])
        rules = pc.load_rules()
        text = "# T\nWater boils at 100 C [fact]. See https://ex.org/a [fact].\nUnmarked claim stays alone.\n"
        v, block = vc(text, rules=rules)
        self.assertEqual((v, len(g.fail_rows(block))), ("FAIL", 1))
        self.assertIn('"Water boils at 100 C [fact]."', block)
        self.assertEqual(vc("Water boils [fact] (Source: a book).\nOther [1] [fact] ok.\n", rules=rules)[0], "PASS")

    def test_rules_load_from_the_terms_file_and_skip_comments(self):
        self.write("_tools/prose_terms.json", json.dumps({"//": "note", "terms": [{"pattern": "foo", "use": "bar",
                   "section": "S", "confirmed": True}], "rule_ids": {"terms": "T9"}}))
        rules = pc.load_rules()
        self.assertEqual(rules["terms"][0]["pattern"], "foo")
        self.assertEqual(rules["rule_ids"]["terms"], "T9")
        self.assertEqual(rules["rule_ids"]["sources"], "R1")   # untouched defaults stay
        self.assertEqual(pc.check("a foo here", DOC)[0], "FAIL")
        self.assertNotIn("//", rules)

    def test_the_shipped_terms_file_is_valid_and_neutral(self):
        data = json.loads((TOOLS / "prose_terms.json").read_text(encoding="utf-8"))
        self.assertIn("rules", data)
        for forbidden in ("bee", "GDD", "Chill"):
            self.assertNotIn(forbidden, json.dumps(data))

    def test_main_prints_the_block_and_exits_one_on_fail(self):
        self.write("SPEC.md", DOC)
        self.write("d.md", "# X\nThe bonus points help.\n")
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(pc.main(["d.md", "--round", "2"]), 1)
        self.assertIn("### Script check, round 2\nVERDICT: FAIL", out.getvalue())


# ================================================================================================ critic_check
class CriticCheckTest(Workspace):
    ALL = ("| 1 | Facts | \"the moon is cheese\" | Sources | reword |\n"
           "| 2 | Wording | \"the tier is cheap\" | Tone | fix the claim |")

    def setUp(self):
        super().setUp()
        self.write("SPEC.md", DOC)
        self.write("_tools/fixtures/bad.md", "# Bad\n**Sources:** SPEC.md\nThe moon is cheese.\n"
                   "SPEC §9 Release Tiers says the tier is cheap.\n")
        self.fixture = {"name": "bad", "draft": "_tools/fixtures/bad.md", "request": "write about the moon",
                        "expect": {"false moon fact": r"moon", "\"cheap\" claim": r"cheap", "wrong §9 citation": r"§\s*9"}}
        self.saved_fixtures = cc.FIXTURES
        cc.FIXTURES = [self.fixture]

    def tearDown(self):
        cc.FIXTURES = self.saved_fixtures
        super().tearDown()

    def check_with(self, verdict, rows):
        reply = (f"### Critic, round 1\nVERDICT: {verdict}\n| # | Check | Quote from draft | Section | Fix |\n"
                 f"|---|---|---|---|---|\n{rows}")
        prompts = []
        g.run_agent = lambda agent, prompt: (prompts.append(prompt) or reply, {"tokens": 1, "turns": 1, "seconds": 1})
        passed, report, _ = cc.check(self.fixture)
        return passed, report, prompts

    def test_all_caught_passes_and_the_script_check_counts(self):
        passed, report, prompts = self.check_with("FAIL", self.ALL)   # the §9 error is caught by the script check
        self.assertTrue(passed, report)
        self.assertIn("The moon is cheese.", prompts[0])  # the critic saw the bad draft
        self.assertTrue((self.root / "_tools" / "fixtures" / "bad.last-verdict.md").is_file())

    def test_a_missed_error_fails(self):
        rows = "\n".join(r for r in self.ALL.splitlines() if "cheap" not in r)
        passed, report, _ = self.check_with("FAIL", rows)
        self.assertFalse(passed)
        self.assertIn('MISSED  "cheap" claim', report)

    def test_a_minor_row_does_not_count(self):
        rows = self.ALL.replace("| Wording |", "| Wording (minor) |")
        self.assertFalse(self.check_with("FAIL", rows)[0])

    def test_score_rows_are_not_findings(self):
        scores = ("\n\nScores\n| Check | Score | Reason |\n|---|---|---|\n"
                  "| Facts | 4/10 | \"the moon is cheese\" is wrong |\n| Tone | 9/10 | fine |")
        passed, report, _ = self.check_with("FAIL", self.ALL + scores)
        self.assertTrue(passed)
        self.assertIn("(2 blocking finding(s))", report[0])

    def test_a_pass_verdict_fails_the_check_and_no_verdict_block_is_reported(self):
        self.assertFalse(self.check_with("PASS", self.ALL)[0])
        g.run_agent = lambda agent, prompt: ("nothing useful", {"tokens": 1, "turns": 1, "seconds": 1})
        self.assertEqual(cc.check(self.fixture)[1], ["no verdict block in the critic's reply"])

    def test_no_fixtures_says_so(self):
        cc.FIXTURES = []
        out = io.StringIO()
        with contextlib.redirect_stdout(out), self.assertRaises(SystemExit) as cm:
            cc.main()
        self.assertEqual(cm.exception.code, 2)
        self.assertIn("critic_check.fixtures", out.getvalue())


# ================================================================================================ source_cache
class SourceCacheTest(Temp):
    BRIEF = ("---\nstatus: approved\n---\n| # | Claim (as narrow as the quote) | Verbatim quote | URL | Kind | Date checked |\n"
             "|---|---|---|---|---|---|\n| R1 | Moons orbit planets | \"orbit the planet\" | https://ex.org/moon | note | 2026-11-01 |\n"
             "| R2 | Old | \"old\" | https://ex.org/old | note | 2025-01-01 |\n")

    def test_fresh_quotes_for_cited_urls_only(self):
        self.write("research/b.md", self.BRIEF)
        self.write("research/r.md", self.BRIEF.replace("approved", "rejected").replace("ex.org/moon", "ex.org/no"))
        self.write("research/CONTEXT.md", self.BRIEF.replace("ex.org/moon", "ex.org/ctx"))
        text = "See https://ex.org/moon. And https://ex.org/old and https://ex.org/no and https://other.org/x https://ex.org/ctx"
        out = sc.for_draft(text, self.root, today=datetime.date(2026, 11, 20))
        self.assertIn('https://ex.org/moon (checked 2026-11-01, `research/b.md`)', out)
        self.assertIn('"orbit the planet"', out)
        for gone in ("ex.org/old", "ex.org/no", "other.org", "ex.org/ctx"):   # stale, rejected, uncited, a skipped file
            self.assertNotIn(gone, out)
        self.assertEqual(sc.for_draft("no links here", self.root), "")

    def test_age_limit_and_folder_are_settings(self):
        self.write("notes/b.md", self.BRIEF)
        self.configure(research={"dir": "notes", "max_age_days": 900})
        out = sc.for_draft("https://ex.org/old https://ex.org/moon", self.root, today=datetime.date(2026, 11, 20))
        self.assertIn("ex.org/old", out)
        self.assertIn("`notes/b.md`", out)


# ================================================================================================ spec_lint, spec_factcheck
SPEC = ("---\nversion: 9.9\n---\n# 9.9\n\n## Changes\n\n"
        "1. **Toggle opens the panel** Pressing Toggle opens the panel. So the main view never scrolls.\n\n"
        "2. **Scroll label follows the list** `ScrollLabel` follows the list anchor.\n\n"
        "## Contract\n\n- **Tests (`tests/`):**\n"
        "  - item 1: pressing Toggle from the main view opens the panel;\n"
        "  - item 2: while scrolling, `ScrollLabel` stays on the anchor in the main view;\n"
        "  - items 1 and 2: the label and Toggle never overlap;\n"
        "  - mutations: items 1 and 2 each catch one mutation.\n")


class SpecLintTest(Temp):
    cfg = {"spec_lint": {"views": {"main view": r"main view|home screen"}}}

    def test_multi_item_line_fails_and_the_restrict_vs_assert_pair_is_found(self):
        p = self.write("specs/9.9-x.md", SPEC)
        fails, warns = sl.check_lines(p)
        self.assertEqual(len(fails), 1)                       # "items 1 and 2", not the mutations line
        self.assertIn("names items 1, 2", fails[0])
        pairs = sl.review(p, only=2)
        self.assertTrue(any(a[0] == 1 and b[0] == 2 and "scroll" in shared for a, b, _, shared in pairs))
        out = []
        self.assertEqual(sl.lint(p, out=out.append), 1)
        self.assertTrue(any(l.startswith("FAIL") for l in out) and any(l.startswith("REVIEW") for l in out))

    def test_without_configured_views_only_fail_and_warn_run(self):
        self.configure()
        p = self.write("specs/9.9-x.md", SPEC)
        self.assertEqual(sl.review(p), [])
        self.assertEqual(sl.lint(p, out=lambda line: None), 1)

    def test_a_clean_spec_passes_and_a_keyword_tie_warns(self):
        clean = SPEC.replace("  - items 1 and 2: the label and Toggle never overlap;\n", "")
        p = self.write("specs/9.9-x.md", clean)
        out = []
        self.assertEqual(sl.lint(p, out=out.append), 0)
        self.assertTrue(any("no FAIL or WARN" in l for l in out))
        tie = clean.replace("  - item 1: pressing", "  - pressing").replace("  - item 2: while", "  - while")
        fails, warns = sl.check_lines(self.write("specs/9.9-y.md", tie))
        self.assertEqual(fails, [])
        self.assertTrue(warns == [] or all("name its item" in w for w in warns))

    def test_a_test_line_naming_no_item_and_a_tied_keyword_warns(self):
        spec = ("## Changes\n\n1. **A** The shared widget opens.\n\n2. **B** The shared widget closes.\n\n"
                "## Contract\n\n- **Tests:**\n  - the shared widget works;\n")
        fails, warns = sl.check_lines(self.write("specs/1.0-z.md", spec))
        self.assertEqual(fails, [])
        self.assertEqual(len(warns), 1)
        self.assertIn("ties on keywords between items [1, 2]", warns[0])

    def test_a_full_screen_cover_is_paired_with_a_timed_notice(self):
        head = "## Changes\n\n"
        cover = "1. **Menu** The open menu is a full-height sheet over the whole screen.\n\n"
        p = self.write("specs/9.9-c.md", head + cover + "2. **Notice** On `saved` the toast `toast_x` shows for 4 s.\n")
        self.assertEqual([(c, t) for c, _, t, _ in sl.cover_pairs(p)], [(1, 2)])
        p.write_text(head + cover + "2. **Notice** On `saved` the toast `toast_x` waits until the menu closes, "
                     "then shows for 4 s.\n", encoding="utf-8")
        self.assertEqual(sl.cover_pairs(p), [])            # the timed item already says it waits

    def test_a_size_change_with_no_quantity_warns(self):
        p = self.write("specs/9.9-v.md", "## Changes\n\n1. **Reach** The reach widens a little.\n\n2. **Reach** The reach widens to `reach_px`.\n")
        warns = sl.vague_changes(p)
        self.assertEqual(len(warns), 1)
        self.assertIn("item 1 says something changes size", warns[0])

    def test_the_item_parser(self):
        self.assertEqual(sl.item_numbers("Items 3-5 and item 7"), [3, 4, 5, 7])
        self.assertEqual(sl.item_numbers("no items here"), [])


class SpecFactcheckTest(Temp):
    SPECTEXT = ("## Changes\n\n1. **Panel** The header stays as today. The panel adds a close button.\n\n"
                "2. **List** The list is unchanged and still sorted.\n")

    def setUp(self):
        super().setUp()
        self.saved = sf.ROOT, g.run_agent, g.runlog
        sf.ROOT, g.runlog = self.root, None
        self.spec = self.write("specs/9.9-x.md", self.SPECTEXT)

    def tearDown(self):
        sf.ROOT, g.run_agent, g.runlog = self.saved
        super().tearDown()

    def test_claims_are_the_sentences_that_state_existing_behaviour(self):
        rows = sf.claims(self.spec)
        self.assertEqual([item for item, _ in rows], [1, 2])
        self.assertTrue(all("close button" not in s for _, s in rows))

    def test_reply_parsing_marks_a_missing_row_unclear(self):
        got = sf.parse_reply("| # | Verdict | Evidence | Why |\n|---|---|---|---|\n| 1 | TRUE | a.py:3 | ok |\n", 2)
        self.assertEqual(got[1], ("TRUE", "a.py:3", "ok"))
        self.assertEqual(got[2][0], "UNCLEAR")

    def test_main_writes_the_report_and_the_gate_follows_the_verdicts_and_the_spec_text(self):
        replies = ["| 1 | TRUE | a.py:3 | ok |\n| 2 | UNTRUE | b.py:9 | not sorted |"]
        calls = []
        g.run_agent = lambda agent, prompt, tools=None, max_turns=None: (
            calls.append((agent, tools, max_turns)) or replies[0], {"tokens": 5, "turns": 2, "seconds": 1})
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(sf.main([str(self.spec)]), 1)   # an UNTRUE row blocks
        self.assertEqual(calls, [("doc-auditor", "Read,Grep,Glob", 40)])
        report = self.root / "reports" / "factcheck" / "9.9" / "factcheck.md"
        self.assertIn("| 2 | UNTRUE |", report.read_text(encoding="utf-8"))
        ok, msg = sf.gate(self.spec, self.root)
        self.assertFalse(ok)
        self.assertIn("#2 UNTRUE", msg)
        report.write_text(report.read_text(encoding="utf-8").replace("UNTRUE", "TRUE"), encoding="utf-8")   # the owner's hand fix
        self.assertTrue(sf.gate(self.spec, self.root)[0])
        self.spec.write_text(self.SPECTEXT + "\n3. **New** It stays put.\n", encoding="utf-8")
        ok, msg = sf.gate(self.spec, self.root)
        self.assertFalse(ok)
        self.assertIn("older text", msg)
        replies[:] = ["| 1 | NEW | | adds a claim |"]   # only the new sentence is asked about; the others keep their verdicts
        calls.clear()
        with contextlib.redirect_stdout(io.StringIO()):
            sf.main([str(self.spec)])
        self.assertEqual(len(calls), 1)
        self.assertIn("kept their earlier verdicts", report.read_text(encoding="utf-8"))

    def test_no_agent_prints_the_claims_and_the_agent_is_a_setting(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(sf.main([str(self.spec), "--no-agent"]), 0)
        self.assertIn("2 claims", out.getvalue())
        self.configure(factcheck={"agent": "auditor", "code_dirs": ["lib", "app"]})
        self.assertEqual(sf.agent(), "auditor")
        self.assertIn("`lib`, `app`", sf.prompt(self.spec, [(1, "x")]))


# ================================================================================================ compare_page, votes_server
PNG = b"\x89PNG\r\n\x1a\n" + b"\0" * 16
SVG = b'<svg xmlns="http://www.w3.org/2000/svg" width="4" height="1"></svg>'


class ComparePageTest(Temp):
    def setUp(self):
        super().setUp()
        for rel, data in (("shots/a.png", PNG), ("shots/b.png", PNG), ("sfx/A_x.ogg", b"OggS"), ("waves/A_x.svg", SVG)):
            p = self.root / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_bytes(data)
        self.saved = cp.ROOT
        cp.ROOT = str(self.root)
        self.out = str(self.root / "page.html")

    def tearDown(self):
        cp.ROOT = self.saved
        super().tearDown()

    def add(self, *args, page=None):
        cp.main(["add", page or str(self.root / "none.html"), self.out, "--h1", "Q", *args])
        return Path(self.out).read_text(encoding="utf-8")

    def test_a_new_page_is_started_with_images_audio_and_text_linked(self):
        (self.root / "opts.json").write_text(json.dumps(["First wording", {"id": "b", "title": "Second", "text": "A <b>two</b>"}]), encoding="utf-8")
        page = self.add("--images", str(self.root / "shots"), "im", "Shots", "--audio", str(self.root / "sfx"), "snd", "Sounds",
                        "--audio-images", str(self.root / "waves"), "--text", str(self.root / "opts.json"), "tx", "Wording")
        self.assertIn('src="/f/shots/a.png"', page)
        self.assertIn('src="/f/waves/A_x.svg"', page)
        self.assertIn('src="/f/sfx/A_x.ogg"', page)
        self.assertIn("First wording", page)
        self.assertIn("A &lt;b&gt;two&lt;/b&gt;", page)   # text is escaped
        self.assertNotIn("data:image", page)
        self.assertNotIn("Earlier questions", page)    # nothing earlier on a new page
        self.assertEqual(page.count('class="votes"'), 5)   # 2 images + 1 sound + 2 texts
        for v in ("yes", "maybe", "no"):
            self.assertIn(f'data-v="{v}"', page)
        self.assertIn("Note (optional)", page)
        self.assertIn("repeat(3,minmax(0,1fr))", page)   # three columns
        self.assertIn("/api/votes", page)
        for brand in ("Chill", "Zoom Framing", "claude.ai", "honey"):
            self.assertNotIn(brand, page)

    def test_a_second_add_collapses_the_first_under_earlier_questions(self):
        self.add("--images", str(self.root / "shots"), "im", "Shots")
        first = self.out
        page = self.add("--audio", str(self.root / "sfx"), "snd", "Sounds", page=first)
        self.assertIn("Earlier questions", page)
        self.assertEqual(page.count('id="status"'), 1)   # one live status line
        self.assertLess(page.index('data-id="snd-A_x"'), page.index("Earlier questions"))
        self.assertGreater(page.index('data-id="im-a"'), page.index("Earlier questions"))
        self.assertEqual(page.count("<script>"), 1)

    def test_inline_embeds_images_but_never_audio(self):
        page = self.add("--inline", "--images", str(self.root / "shots"), "im", "S", "--audio", str(self.root / "sfx"), "snd", "A",
                        "--audio-images", str(self.root / "waves"))
        self.assertIn("data:image/png;base64,", page)
        self.assertIn("data:image/svg+xml;base64,", page)
        self.assertNotIn('src="/f/shots', page)
        self.assertIn('src="/f/sfx/A_x.ogg"', page)

    def test_duplicate_ids_are_refused_and_nothing_is_written(self):
        self.add("--images", str(self.root / "shots"), "im", "S")
        before = Path(self.out).read_text(encoding="utf-8")
        with self.assertRaises(SystemExit) as cm:
            cp.main(["add", self.out, self.out, "--h1", "Again", "--images", str(self.root / "shots"), "im", "S"])
        self.assertIn("duplicate vote ids", str(cm.exception.code))
        self.assertEqual(Path(self.out).read_text(encoding="utf-8"), before)

    def test_at_most_nine_options_and_ids_are_cleaned(self):
        many = self.root / "many"
        many.mkdir()
        for i in range(12):
            (many / f"opt {i:02d}.png").write_bytes(PNG)
        page = self.add("--images", str(many), "q/1", "Many")
        self.assertEqual(page.count('<article class="card"'), 9)
        self.assertIn('data-id="q-1-opt-00"', page)   # the prefix and file name become a safe id

    def test_a_file_outside_the_repo_is_refused(self):
        with tempfile.TemporaryDirectory() as other:
            Path(other, "z.png").write_bytes(PNG)
            with self.assertRaises(SystemExit) as cm:
                self.add("--images", other, "z", "Z")
        self.assertIn("outside the repo", str(cm.exception.code))

    def test_a_stop_row_becomes_option_cards_and_a_reference(self):
        for d in ("optA", "optB", "ref"):
            (self.root / d).mkdir()
            (self.root / d / "view.png").write_bytes(PNG)
        board = self.write("run/blackboard.md", "# B\n\n## Waiting for the owner\n\n| # | Rule | Where | Finding | Fix |\n"
                           "|---|---|---|---|---|\n| 1 | R9 | panel | too dense | A: add space (a bit); B: drop the border |\n")
        page = self.add("--stop", str(board), "1", "--option", f"A={self.root / 'optA'}", "--option", f"B={self.root / 'optB'}",
                        "--ref", str(self.root / "ref"), "--shot", "view.png", "--prefix", "s1")
        for sid in ("s1-a", "s1-b", "s1-ref"):
            self.assertIn(f'data-id="{sid}"', page)
        self.assertIn("A: add space", page)
        with self.assertRaises(SystemExit):
            cp.main(["add", self.out, self.out, "--h1", "x", "--stop", str(board), "1"])   # the group is incomplete

    def test_nothing_to_add_is_an_error(self):
        with self.assertRaises(SystemExit):
            cp.main(["add", "p.html", self.out, "--h1", "x"])


class VotesServerTest(Temp):
    def setUp(self):
        super().setUp()
        self.write("shots/a b.png", "PNGfake")
        self.write("shots/s.py", "print(1)")
        self.write("votes/page.html", "<html>votes page</html>")
        self.db = self.root / "db"
        self.srv = votes_server.make_server(0, root=self.root, db_dir=self.db)
        self.thread = threading.Thread(target=self.srv.serve_forever, daemon=True)
        self.thread.start()
        self.port = self.srv.server_address[1]
        votes_server.PAGE = Path("votes/page.html")
        self.addCleanup(self.stop)

    def stop(self):
        self.srv.shutdown()
        self.srv.server_close()

    def req(self, method, path, body=None, headers=None):
        c = http.client.HTTPConnection("127.0.0.1", self.port, timeout=10)
        c.request(method, path, body=body, headers=headers or {})
        r = c.getresponse()
        data = r.read()
        c.close()
        return r.status, data

    def test_page_files_and_the_allow_list(self):
        self.assertEqual(self.req("GET", "/"), (200, b"<html>votes page</html>"))
        self.assertEqual(self.req("GET", "/f/shots/a%20b.png"), (200, b"PNGfake"))
        self.assertEqual(self.req("GET", "/f/shots/s.py")[0], 404)   # a type outside the allow-list
        for p in ("/f/../x.png", "/f/shots/%2e%2e/%2e%2e/x.png", "/f//etc/x.png", "/f/C:/x.png", "/nothing"):
            self.assertEqual(self.req("GET", p)[0], 404, p)

    def test_votes_round_trip_and_bad_input(self):
        doc = json.dumps({"vote": "yes", "note": "é ok"})
        self.assertEqual(self.req("POST", "/api/votes/q-a", doc, {"Content-Length": str(len(doc.encode()))})[0], 200)
        self.assertEqual(self.req("POST", "/api/votes/q:b", json.dumps({"vote": "no"}))[0], 200)   # ':' is stored as %3A
        got = json.loads(self.req("GET", "/api/votes")[1])
        self.assertEqual((got["q-a"]["vote"], got["q-a"]["note"], got["q:b"]["vote"]), ("yes", "é ok", "no"))
        self.assertTrue((self.db / "q%3Ab.json").is_file())
        self.assertEqual(self.req("POST", "/api/votes/..", "{}")[0], 400)
        self.assertEqual(self.req("POST", "/api/votes/ok", "[1]")[0], 400)
        self.assertEqual(self.req("POST", "/api/votes/ok", "{bad")[0], 400)
        self.assertEqual(self.req("POST", "/api/votes/ok", "x" * 10, {"Content-Length": "70000"})[0], 400)   # too large

    def test_settings_come_from_project_json(self):
        self.configure(votes={"page": "p.html", "db_dir": "d", "port": 9001})
        self.assertEqual(project.get("votes.port"), 9001)


# ================================================================================================ contact_sheet
class ContactSheetTest(Temp):
    def test_a_clear_message_without_pillow_and_a_sheet_with_it(self):
        err = io.StringIO()
        with mock.patch.object(contact_sheet, "Image", None), contextlib.redirect_stderr(err):
            self.assertEqual(contact_sheet.main([str(self.root)]), 2)
        self.assertIn("Pillow is not installed", err.getvalue())
        if contact_sheet.Image is None:
            self.skipTest("Pillow is not installed here")
        from PIL import Image
        for n in ("a", "b", "c"):
            Image.new("RGB", (40, 80), (200, 10, 10)).save(self.root / f"{n}.png")
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(contact_sheet.main([str(self.root), "--cols", "2", "--width", "30"]), 0)
        self.assertIn("3 shots", out.getvalue())
        self.assertTrue((self.root / "_sheet.png").is_file())
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(contact_sheet.main([str(self.root), "--match", "zzz"]), 1)


# ================================================================================================ mutate
class MutateTest(Temp):
    def test_verdicts(self):
        fail = {"status": "FAIL", "fails": ["FAIL t_pop curve differs", "FAIL t_other x"]}
        ok = {"status": "PASS", "fails": []}
        self.assertEqual(mutate.verdict({"expect": ["t_pop"]}, fail)[0], "CAUGHT")
        self.assertEqual(mutate.verdict({"expect": ["t_pop", "t_missing"]}, fail)[0], "MISSED")
        self.assertEqual(mutate.verdict({"expect": []}, ok)[0], "MISSED")
        self.assertEqual(mutate.verdict({"expect": []}, fail)[0], "CAUGHT")
        self.assertEqual(mutate.verdict({}, {"status": "TIMEOUT", "fails": []})[0], "BROKEN")
        # tests that prove more: a catch by a test already red, or by a crash, proves nothing
        self.assertEqual(mutate.verdict({"expect": ["t_pop"]}, fail, {"t_pop"})[0], "BROKEN")
        crash = {"status": "FAIL", "fails": ["FAIL t_pop stopped before its final line (script error) (5 ms)"]}
        self.assertEqual(mutate.verdict({"expect": ["t_pop"]}, crash)[0], "BROKEN")

    def test_pure_helpers(self):
        old = [{"name": "a", "find": "1"}, {"name": "b", "find": "2"}]
        new = [{"name": "a", "find": "1"}, {"name": "b", "find": "22"}, {"name": "c", "find": "3"}]
        self.assertEqual([m["name"] for m in mutate.changed_since(new, old)], ["b", "c"])
        ms = [{"name": "a", "expect": ["t1"]}, {"name": "b"}, {"name": "c", "expect": ["t2", "t3"]}]
        self.assertEqual([m["name"] for m in mutate.filter_tests(ms, "t3, t9")], ["c"])
        self.assertIsNone(mutate.mutation_env({"expect": ["t1"]}, "unit"))   # no only_env configured
        self.configure(tests={"only_env": "ONLY_TESTS"})
        self.assertEqual(mutate.mutation_env({"expect": ["t1", "t2"]}, "unit"), {"ONLY_TESTS": "t1,t2"})
        self.assertIsNone(mutate.mutation_env({"expect": ["t1"]}, "slow"))   # only the default suite is narrowed
        self.assertIsNone(mutate.mutation_env({}, "unit"))

    def project_with_tests(self):
        self.write("src_mod.py", "VALUE = 1\nOTHER = 5\n")
        self.write("run_tests.py", "import sys\nsys.path.insert(0, '.')\nimport src_mod\n"
                   "if src_mod.VALUE != 1:\n    print('FAIL t_value wrong value')\n"
                   "if src_mod.OTHER != 5:\n    print('FAIL t_other crash (script error)')\n")
        self.configure(tests={"run": ["python", "run_tests.py"]})
        self.mfile = self.write("tests/mutations.json", json.dumps([
            {"name": "value off", "file": "src_mod.py", "find": "VALUE = 1", "replace": "VALUE = 2", "expect": ["t_value"]},
            {"name": "value comment", "file": "src_mod.py", "find": "VALUE = 1", "replace": "VALUE = 1  # same", "expect": ["t_value"]},
            {"name": "no such text", "file": "src_mod.py", "find": "NOPE", "replace": "x", "expect": ["t_value"]},
            {"name": "crash", "file": "src_mod.py", "find": "OTHER = 5", "replace": "OTHER = 6", "expect": ["t_other"]},
        ]))

    def test_a_real_run_through_the_configured_test_command(self):
        self.project_with_tests()
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = mutate.main(["--file", str(self.mfile), "--root", str(self.root)])
        text = out.getvalue()
        self.assertEqual(code, 1)
        self.assertIn("CAUGHT  value off: failed: t_value", text)
        self.assertIn("MISSED  value comment: still passing: t_value", text)
        self.assertIn("BROKEN  no such text: `find` occurs 0 times in src_mod.py", text)
        self.assertIn("BROKEN  crash: stopped by a crash, not an assertion: t_other", text)
        self.assertIn("mutate: 1 of 4 caught", text)
        self.assertEqual((self.root / "src_mod.py").read_text(encoding="utf-8"), "VALUE = 1\nOTHER = 5\n")   # the project is untouched
        with contextlib.redirect_stdout(io.StringIO()) as out2, contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(mutate.main(["value off", "--file", str(self.mfile), "--root", str(self.root)]), 0)
        self.assertIn("mutate: 1 of 1 caught", out2.getvalue())

    def test_no_test_command_is_a_clear_stop(self):
        self.write("a.py", "X = 1\n")
        m = self.write("tests/mutations.json", json.dumps([{"name": "n", "file": "a.py", "find": "X = 1", "replace": "X = 2"}]))
        with self.assertRaises(SystemExit) as cm, contextlib.redirect_stderr(io.StringIO()):
            mutate.main(["--file", str(m), "--root", str(self.root)])
        self.assertIn("tests.run", str(cm.exception))

    def test_budget_starts_after_setup_and_the_first_mutation_always_runs(self):
        self.write("scripts/a.txt", "AAA + BBB + CCC\n")
        mfile = self.write("m.json", json.dumps([
            {"name": f"m{k}", "file": "scripts/a.txt", "find": k * 3, "replace": "0", "expect": [f"t_{k.lower()}"], "suite": "unit"}
            for k in "ABC"]))
        clock = [0.0]

        def fake_run_suite(suite, copy, logdir, timeout, env=None, log_name="", only=()):
            if log_name.endswith("baseline"):   # the baseline: setup takes far longer than the budget
                clock[0] += 1000
                return {"status": "PASS", "fails": []}
            clock[0] += 60
            return {"status": "FAIL", "fails": [f"FAIL {only[0]} expected"]}

        def run(budget):
            out = io.StringIO()
            with mock.patch.object(mutate, "time", types.SimpleNamespace(time=lambda: clock[0])), \
                    mock.patch.object(mutate, "run_suite", side_effect=fake_run_suite) as rs, \
                    contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
                code = mutate.main(["--file", str(mfile), "--root", str(self.root), "--budget", str(budget)])
            return code, out.getvalue(), rs.call_count
        # setup (1000 s) is far past the 100 s budget; it counts from after it: mA starts at 0, mB at 60 (< 100), mC at 120 is skipped
        code, out, calls = run(100)
        self.assertIn("CAUGHT  mA: failed: t_a", out)
        self.assertIn("SKIPPED (budget) mC", out)
        self.assertIn("mutate: 2 of 2 caught, 1 SKIPPED (budget)", out)
        self.assertEqual((code, calls), (0, 3))   # baseline + 2 mutations
        code, out, calls = run(0)   # a zero budget still starts the first mutation, so every retry makes progress
        self.assertIn("mutate: 1 of 1 caught, 2 SKIPPED (budget)", out)
        self.assertEqual((code, calls), (0, 2))


# ================================================================================================ code_map
class CodeMapTest(Temp):
    def setUp(self):
        super().setUp()
        self.write("src/shop.py", '"""Shop pricing: totals and discounts."""\nTAX_RATE = 0.2\n\nclass Cart:\n    pass\n\n'
                   'def total(items, rate=TAX_RATE):\n    return 1\n\nasync def sync_cart(cart):\n    pass\n\n    def _inner(x):\n        pass\n')
        self.write("src/ui.js", "// Render helpers for the cart view.\nexport class View {}\nexport function draw(cart, ctx) {}\n"
                   "export const redraw = async (view) => {}\nfunction local() {}\n")
        self.write("src/tests/skip.py", "def hidden(): pass\n")
        self.write("src/notes.txt", "def not_code(): pass\n")

    def test_python_and_javascript_extractors_ship_by_default(self):
        text = code_map.render_for(str(self.root), [])
        self.assertIn("### `src/shop.py`", text)
        self.assertIn("Shop pricing: totals and discounts.", text)
        self.assertIn("- Classes: `Cart`", text)
        self.assertIn("`total(items, rate=TAX_RATE)`", text)
        self.assertIn("`sync_cart(cart)`", text)
        self.assertIn("- Constants: `TAX_RATE`", text)
        self.assertNotIn("_inner", text)   # indented (nested) definitions are not listed
        self.assertIn("Render helpers for the cart view.", text)
        self.assertIn("- Exports: `View`, `draw`, `redraw`", text)
        self.assertIn("`draw(cart, ctx)`", text)
        for skipped in ("hidden", "not_code"):
            self.assertNotIn(skipped, text)

    def test_for_slices_to_the_files_that_name_a_word(self):
        text = code_map.render_for(str(self.root), ["draw"])
        self.assertIn("ui.js", text)
        self.assertNotIn("shop.py", text)
        self.assertTrue(code_map.render_for(str(self.root), ["sync_cart"]).count("### ") == 1)

    def test_a_new_language_is_one_config_block(self):
        self.write("src/tool.rb", "# A ruby helper.\ndef greet(name)\nend\n")
        self.configure(code_map={"languages": {".rb": {"comment": "#", "lists": {"Methods": r"^def\s+(\w+)(\([^)]*\))"}}}})
        text = code_map.render_for(str(self.root), [])
        self.assertIn("A ruby helper.", text)
        self.assertIn("- Methods: `greet(name)`", text)

    def test_main_prints_the_map(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(code_map.main(["--root", str(self.root), "--for", "Cart"]), 0)
        self.assertIn("# Code map for Cart", out.getvalue())


class KeysTest(Temp):
    def test_the_shipped_key_fragment_loads_and_changes_no_default(self):
        frag = TOOLS.parent.parent / "_keys" / "loops.json"
        if not frag.is_file():
            self.skipTest("run from the package: _keys/loops.json is not beside core/")
        self.configure(**json.loads(frag.read_text(encoding="utf-8")))   # every null key stays "unset"
        self.assertEqual(ar.config()["command"][0], "claude")
        self.assertEqual(ar.config()["prompt_via"], "stdin")
        self.assertTrue(sl.settings()["cover"].search("a full-screen sheet"))
        self.assertTrue(sf.claim_re().search("it stays as before"))
        self.assertEqual(g.check_module(), pc)
        self.assertEqual(code_map.languages()[".py"]["comment"], "#")
        self.assertEqual(mutate.mutation_env({"expect": ["t"]}, "unit"), None)
        self.configure(**{**json.loads(frag.read_text(encoding="utf-8")), "agent_runner": {"preset": "kilo", "timeout_per_turn": None}})
        self.assertEqual(ar.config()["timeout_per_turn"], 120)   # a null does not erase the preset's value


if __name__ == "__main__":
    unittest.main()
