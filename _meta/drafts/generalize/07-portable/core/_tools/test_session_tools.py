#!/usr/bin/env python3
"""Tests for the session and memory tools: links, index, consistency, sync_docs, checkpoint, end_of_day,
export_session, session_digest, run_cost, decision_page, doc_audit, live, watch, rename_paths, status, py_tests.

    python -I core/_tools/test_session_tools.py        (from 07-portable/)

Each test builds its own temp workspace (PROJECT_ROOT) with a minimal _tools/project.json. No network, no real
agent calls. Standard library only.
"""
import contextlib
import io
import json
import os
import shutil
import subprocess
import sys
import tempfile
import types
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
ADAPTER = HERE.parent.parent / "adapters" / "claude-code" / "_tools"
sys.path.insert(0, str(HERE))
import project  # noqa: E402


def call(mod, argv):
    """Run mod.main(argv) in-process; (exit code, stdout)."""
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        try:
            code = mod.main(argv)
        except SystemExit as e:
            code = e.code if isinstance(e.code, int) else 1
    return code or 0, buf.getvalue()


class WS(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self._env = os.environ.get("PROJECT_ROOT")
        os.environ["PROJECT_ROOT"] = str(self.tmp)
        self.config({})

    def tearDown(self):
        if self._env is None:
            os.environ.pop("PROJECT_ROOT", None)
        else:
            os.environ["PROJECT_ROOT"] = self._env
        project.reset()
        shutil.rmtree(self.tmp, ignore_errors=True)

    def config(self, data):
        (self.tmp / "_tools").mkdir(exist_ok=True)
        (self.tmp / "_tools" / "project.json").write_text(json.dumps(data), encoding="utf-8")
        project.reset()

    def write(self, rel, text=""):
        p = self.tmp / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8", newline="\n")
        return p

    def git(self, *args):
        p = subprocess.run(["git", *args], cwd=self.tmp, capture_output=True, text=True, encoding="utf-8")
        return p.stdout.strip()

    def init_git(self):
        self.git("init", "-q")
        self.git("config", "user.email", "t@example.invalid")
        self.git("config", "user.name", "t")
        self.git("config", "commit.gpgsign", "false")


class TestLinks(WS):
    def test_finds_broken_link(self):
        self.write("a.md", "# A\n[ok](b.md) and [bad](missing.md)\n")
        self.write("b.md", "# B\n")
        p = subprocess.run([sys.executable, "-I", str(HERE / "links.py")], capture_output=True, text=True,
                           env=dict(os.environ, PROJECT_ROOT=str(self.tmp)))
        self.assertEqual(p.returncode, 1)
        self.assertIn("a.md: missing.md", p.stdout)
        self.assertNotIn("b.md:", p.stdout)

    def test_clean_exits_zero(self):
        self.write("a.md", "# A\n[ok](b.md)\n```\n[x](nope.md)\n```\n")
        self.write("b.md", "# B\n")
        p = subprocess.run([sys.executable, "-I", str(HERE / "links.py")], capture_output=True, text=True,
                           env=dict(os.environ, PROJECT_ROOT=str(self.tmp)))
        self.assertEqual(p.returncode, 0, p.stdout)


class TestIndex(WS):
    def test_check_catches_stale_then_passes(self):
        import index
        self.write("notes/one.md", "---\ntitle: One\ndescription: first\n---\nbody\n")
        code, out = call(index, ["--check", "notes"])
        self.assertEqual(code, 1)
        self.assertIn("missing", out)
        self.assertEqual(call(index, ["notes"])[0], 0)
        self.assertEqual(call(index, ["--check", "notes"])[0], 0)
        self.write("notes/two.md", "# Two\n")
        code, out = call(index, ["--check", "notes"])
        self.assertEqual(code, 1)
        self.assertIn("stale", out)

    def test_config_folders(self):
        import index
        self.config({"index": {"folders": ["notes"]}})
        self.write("notes/one.md", "# One\n")
        self.assertEqual(call(index, [])[0], 0)
        self.assertTrue((self.tmp / "notes" / "_index.md").is_file())


class TestSyncAndConsistency(WS):
    def roles(self):
        self.write("roles/alpha.md", "---\nname: Alpha\ndescription: Checks things. More text.\nmodel: strong\n---\nbody\n")
        self.write("roles/beta.md", "---\nname: Beta\ndescription: Makes things.\nmodel: cheap\n---\nbody\n")

    def test_sync_docs_check_and_rewrite(self):
        import sync_docs
        self.roles()
        self.write("DOC.md", "# D\n<!-- generated: roles-table -->\nold\n<!-- /generated: roles-table -->\n")
        code, out = call(sync_docs, ["--check"])
        self.assertEqual(code, 1)
        self.assertIn("roles-table", out)
        self.assertEqual(call(sync_docs, [])[0], 0)
        self.assertEqual(call(sync_docs, ["--check"])[0], 0)
        text = (self.tmp / "DOC.md").read_text(encoding="utf-8")
        self.assertIn("**Alpha**", text)
        self.assertIn("Checks things.", text)

    def test_registered_generator(self):
        import sync_docs
        self.write("_tools/mygen.py", "def hello(root):\n    return 'hi\\n'\n")
        sys.path.insert(0, str(self.tmp / "_tools"))
        self.addCleanup(lambda: (sys.path.remove(str(self.tmp / "_tools")), sys.modules.pop("mygen", None)))
        self.config({"sync_docs": {"generators": {"greet": "mygen:hello"}, "docs": ["D.md"]}})
        self.write("D.md", "<!-- generated: greet -->\n<!-- /generated: greet -->\n")
        self.assertEqual(call(sync_docs, [])[0], 0)
        self.assertIn("hi", (self.tmp / "D.md").read_text(encoding="utf-8"))

    def test_roster_mismatch(self):
        import consistency
        self.roles()
        self.write("AGENTS.md", "# A\n## Where things live\n| Path | What |\n|---|---|\n"
                   "| [roles/](roles/alpha.md) | roles |\n\nroute: roles/alpha.md only\n")
        self.write("_meta/team.md", "| Alpha | [d](../roles/alpha.md) | strong |\n"
                   "| Gone | [d](../roles/gone.md) | cheap |\n")
        probs = consistency.check()
        text = "\n".join(probs)
        self.assertIn("roles/beta.md", text)          # no roster row, no route
        self.assertIn("gone.md", text)                # roster row links a missing definition

    def test_roster_model_disagreement_and_toggle(self):
        import consistency
        self.roles()
        self.write("_meta/team.md", "| [a](../roles/alpha.md) | cheap |\n| [b](../roles/beta.md) | cheap |\n")
        self.assertTrue(any("listed as cheap" in p for p in consistency.check_roster(self.tmp, consistency.roles(self.tmp))))
        self.config({"consistency": {"checks": {"roster": False, "map": False, "generated": False}}})
        self.assertEqual(consistency.check(), [])

    def test_map_check(self):
        import consistency
        self.write("AGENTS.md", "# A\n## Where things live\n|x|y|\n|---|---|\n| `src/` | code |\n")
        probs = consistency.check_map(self.tmp, names=["src", "docs", "AGENTS.md"])
        self.assertEqual(len(probs), 1)
        self.assertIn("`docs`", probs[0])


class TestCheckpointAndEndOfDay(WS):
    def test_checkpoint_refuses_detached_head(self):
        import checkpoint
        self.init_git()
        self.write("f.txt", "1\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "one")
        self.git("checkout", "-q", "--detach")
        self.write("f.txt", "2\n")
        code, out = call(checkpoint, ["note"])
        self.assertEqual(code, 2)
        self.assertIn("detached HEAD", out)

    def test_checkpoint_commits_with_trailer_and_counts(self):
        import checkpoint
        self.config({"commit": {"attribution": "Co-Authored-By: Tester <t@example.invalid>"},
                     "checkpoint": {"test_log_glob": "logs/*/t.log", "version_file": "VERSION",
                                    "partial_regex": "^ONLY"}})
        self.init_git()
        self.write("VERSION", "version 1.4.2\n")
        self.write("logs/2/t.log", "PASS a\nFAIL b\nPASS c\n")
        self.write("logs/3/t.log", "ONLY\nPASS b\n")
        self.write("f.txt", "x\n")
        code, out = call(checkpoint, ["did a thing", "f.txt", "VERSION"])
        self.assertEqual(code, 0, out)
        msg = self.git("log", "-1", "--format=%B")
        self.assertTrue(msg.startswith("1.4 checkpoint: did a thing (tests green)"), msg)
        self.assertIn("3 passed, 0 failed", msg)
        self.assertIn("Co-Authored-By: Tester", msg)

    def test_checkpoint_refuses_never_staged(self):
        import checkpoint
        self.init_git()
        self.write("_meta/sessions/x/session.jsonl", "{}\n")
        code, out = call(checkpoint, ["n", "_meta"])
        self.assertEqual(code, 2)
        self.assertIn("never-commit", out)
        self.assertEqual(self.git("diff", "--cached", "--name-only"), "")

    def test_never_staged_guard(self):
        import end_of_day
        self.init_git()
        self.write("ok.md", "x\n")
        self.write("_meta/sessions/d-1/session.jsonl", "{}\n")
        self.git("add", "-A", "-f")
        self.assertEqual(end_of_day.never_staged(["ok.md", "_meta/sessions/d-1/session.jsonl",
                                                  "a/subagents/x.jsonl", "_meta/sessions/runs/r/a.txt"]),
                         ["_meta/sessions/d-1/session.jsonl", "a/subagents/x.jsonl", "_meta/sessions/runs/r/a.txt"])
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            ok = end_of_day.staged_guard()
        self.assertFalse(ok)
        self.assertIn("FAIL staged", buf.getvalue())

    def test_end_of_day_skips_absent_tool_and_stops_on_failure(self):
        import end_of_day
        self.config({"end_of_day": {"checks": [{"label": "ghost", "cmd": ["_tools/not_there.py"]},
                                               {"label": "bad", "cmd": [sys.executable, "-c", "raise SystemExit(3)"]}]}})
        self.init_git()
        code, out = call(end_of_day, ["checks"])
        self.assertEqual(code, 1)
        self.assertIn("skip ghost", out)
        self.assertIn("FAIL bad", out)


class FakeSource(types.ModuleType):
    def __init__(self, tmp):
        super().__init__("fake_src")
        self.tmp = tmp

    def sessions(self, root):
        return [{"id": "abcdef123456", "path": self.tmp / "raw.jsonl", "start": "2026-01-02T10:00:00Z",
                 "end": "2026-01-02T11:00:00Z"}]

    def messages(self, path):
        yield {"role": "assistant", "text": "Which option?", "ts": "2026-01-02T10:01:00Z"}
        yield {"role": "user", "text": "option b please", "ts": "2026-01-02T10:02:00Z"}

    def calls(self, path):
        return [("t", {"model": "m-big-1", "input_tokens": 1_000_000, "output_tokens": 100_000,
                       "cache_read_tokens": 0, "cache_write_5m_tokens": 0, "cache_write_1h_tokens": 0})]

    def answers(self, path):
        return [{"ts": "2026-01-02T10:03:00Z", "text": "User has answered: b"}]


class TestTranscriptTools(WS):
    def test_export_without_source_exits_zero(self):
        import export_session
        self.config({"sessions": {"transcript_source": "none"}})
        code, out = call(export_session, ["--all"])
        self.assertEqual(code, 0)
        self.assertIn("no transcript source", out)

    def test_default_source_absent_exits_zero(self):
        import export_session
        sys.modules.pop("claude_transcripts", None)
        code, out = call(export_session, [])
        self.assertEqual(code, 0)
        # without the claude-code adapter the source is missing ("skipping"); with it, the temp workspace
        # simply has no sessions ("nothing to export"): either way the end-of-day prep must not fail
        self.assertRegex(out, "skipping|nothing to export")

    def _fake(self):
        self.write("raw.jsonl", "{}\n{}\n")
        sys.modules["fake_src"] = FakeSource(self.tmp)
        self.addCleanup(lambda: sys.modules.pop("fake_src", None))
        self.config({"sessions": {"transcript_source": "fake_src"},
                     "run_cost": {"prices": {"m-big": [5, 25, 0.5]}}})

    def test_export_digest_cost_with_fake_source(self):
        import export_session, session_digest, run_cost
        self._fake()
        code, out = call(export_session, ["--all"])
        self.assertEqual(code, 0, out)
        self.assertIn("-> _meta/sessions/2026-01-02-abcdef12/", out)
        folder = self.tmp / "_meta" / "sessions" / "2026-01-02-abcdef12"
        self.assertTrue((folder / "manifest.json").is_file())
        self.assertIn("0 session(s) exported", call(export_session, ["--all"])[1])
        code, out = call(session_digest, [str(folder)])
        self.assertIn("ASKED: ...Which option?", out)
        self.assertIn("USER: option b please", out)
        self.assertIn("ANSWER: User has answered", out)
        code, out = call(run_cost, [str(folder)])
        self.assertIn("$7.50", out)       # 1M in * 5 + 0.1M out * 25

    def test_run_cost_without_prices_names_unpriced(self):
        import run_cost
        self._fake()
        self.config({"sessions": {"transcript_source": "fake_src"}})
        code, out = call(run_cost, [str(self.tmp / "raw.jsonl")])
        self.assertEqual(code, 0)
        self.assertIn("unpriced", out)

    def test_claude_transcripts_parser(self):
        sys.path.insert(0, str(ADAPTER))
        self.addCleanup(lambda: (sys.path.remove(str(ADAPTER)), sys.modules.pop("claude_transcripts", None)))
        try:
            import claude_transcripts as ct
        except ImportError:   # installed for a target other than claude-code: the parser is not there
            self.skipTest("claude_transcripts.py is a claude-code adapter file")
        rows = [
            {"type": "assistant", "timestamp": "2026-01-02T10:00:00Z", "message": {"id": "m1", "model": "x-1",
             "content": [{"type": "text", "text": "hello"}], "usage": {"input_tokens": 3, "output_tokens": 4,
             "cache_creation_input_tokens": 9}}},
            {"type": "assistant", "timestamp": "2026-01-02T10:00:01Z", "message": {"id": "m1", "model": "x-1",
             "content": [], "usage": {"input_tokens": 3, "output_tokens": 5, "cache_creation_input_tokens": 9}}},
            {"type": "user", "timestamp": "2026-01-02T10:00:02Z", "message": {"content": "my reply"}},
            {"type": "user", "timestamp": "2026-01-02T10:00:03Z", "message": {"content": "<system>x"}},
            {"type": "user", "timestamp": "2026-01-02T10:00:04Z", "isSidechain": True, "message": {"content": "side"}},
            {"type": "user", "timestamp": "2026-01-02T10:00:05Z", "message": {"content": [
                {"type": "tool_result", "content": "User has answered your questions: a"}]}},
        ]
        f = self.write("s.jsonl", "\n".join(json.dumps(r) for r in rows) + "\n")
        self.assertEqual([m["text"] for m in ct.messages(f)], ["hello", "my reply"])
        c = ct.calls(f)
        self.assertEqual(len(c), 1)
        self.assertEqual(c[0][1]["output_tokens"], 5)
        self.assertEqual(c[0][1]["cache_write_1h_tokens"], 9)
        self.assertEqual(len(ct.answers(f)), 1)
        cfg = self.tmp / "cfg" / "projects"
        d = cfg / str(self.tmp.resolve()).replace(":", "-").replace("\\", "-").replace("/", "-").lower()
        d.mkdir(parents=True)
        shutil.copy(f, d / "sid12345.jsonl")
        os.environ["CLAUDE_CONFIG_DIR"] = str(self.tmp / "cfg")
        self.addCleanup(lambda: os.environ.pop("CLAUDE_CONFIG_DIR", None))
        found = ct.sessions(self.tmp)
        self.assertEqual([s["id"] for s in found], ["sid12345"])
        self.assertEqual(found[0]["start"], "2026-01-02T10:00:00Z")


class TestDecisionPage(WS):
    def test_builds_html_from_two_logs(self):
        import decision_page
        self.write("_meta/sessions/2026-01-01-aaaa/decisions.md",
                   "# log\n### D1 · 2026-01-01 · Scope · Keep it small\n- Decided: yes\n  wrapped\n\n## Still open\n- old q\n")
        self.write("_meta/sessions/2026-01-02-bbbb/decisions.md",
                   "### D2 · 2026-01-02 · Scope · Add a thing\n- Why: needed\n\n## Still open\n- new q\n")
        code, out = call(decision_page, [])
        self.assertEqual(code, 0)
        self.assertIn("2 decisions over 2 day(s) from 2 session(s), 1 still open", out)
        html = (self.tmp / "_meta" / "sessions" / "decision-comb.html").read_text(encoding="utf-8")
        self.assertIn('"id": "D2"', html)
        self.assertIn("new q", html)
        self.assertNotIn("old q", html)
        self.assertIn("Decided", html)
        self.assertNotIn("/*__DATA__*/", html)


class FakeRunner(types.ModuleType):
    class AgentError(Exception):
        pass

    def __init__(self, reply):
        super().__init__("agent_runner")
        self.reply, self.calls = reply, []

    def run(self, agent, prompt, tools=None, max_turns=None, cwd=None, timeout=None):
        self.calls.append(agent)
        return self.reply, {"tokens": 10, "seconds": 1}


class TestDocAudit(WS):
    def test_clean_when_nothing_staged_and_findings_exit_one(self):
        import doc_audit
        self.init_git()
        self.write("a.md", "x\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "one")
        self.assertEqual(call(doc_audit, [])[0], 0)
        self.write("a.md", "y\n")
        self.git("add", "-A")
        fake = FakeRunner("noise\nDOC AUDIT: 1 finding\n- a.md is wrong")
        sys.modules["agent_runner"] = fake
        self.addCleanup(lambda: sys.modules.pop("agent_runner", None))
        code, out = call(doc_audit, [])
        self.assertEqual(code, 1)
        self.assertEqual(fake.calls, ["doc-auditor"])
        self.assertIn("DOC AUDIT: 1 finding", out)
        runs = list((self.tmp / "_meta" / "sessions" / "runs").glob("*-doc-audit/audit.md"))
        self.assertEqual(len(runs), 1)


class TestLiveWatchStatus(WS):
    def test_live_state_and_watch_format(self):
        import live, watch
        key = live.start("unit", text="go")
        self.assertEqual([r["agent"] for r in live.running()], ["unit"])
        live.end(key, "unit", "PASS", seconds=75)
        self.assertEqual(live.running(), [])
        events = watch.read_events(live.log_path())
        self.assertEqual([e["kind"] for e in events], ["start", "end"])
        self.assertIn("1m15s", watch.fmt(events[-1]))
        code, out = call(watch, ["--once"])
        self.assertEqual(code, 0)
        self.assertIn("nothing running", out)

    def test_tool_line_strips_root(self):
        import live
        msg = {"message": {"content": [{"type": "tool_use", "name": "Edit",
                                        "input": {"file_path": str(self.tmp / "src" / "a.py")}}]}}
        self.assertEqual(live.tool_line(msg).replace("\\", "/"), "Edit src/a.py")

    def test_status_in_bare_git_repo(self):
        import status
        self.init_git()
        code, out = call(status, [])
        self.assertEqual(code, 0)
        self.assertIn("Branch:", out)
        self.assertIn("Next decision ID: D1", out)
        self.assertNotIn("Goal runs", out)       # section skipped: no path configured
        self.assertNotIn("Newest test run", out)

    def test_status_configured_sections(self):
        import status
        self.config({"status": {"goal_boards_glob": "boards/*/bb.md", "test_runs_glob": "runs/*"}})
        self.init_git()
        self.write("boards/g1/bb.md", "---\nresult: waiting-owner\n---\n## Waiting for the owner\n\nPick A or B\n")
        self.write("runs/2026-01-01/unit.log", "12 passed, 0 failed\n")
        self.write("_meta/memory/session-handoff.md", "**STOP: decide X**\n")
        self.write("_meta/sessions/s/decisions.md", "### D7 · 2026-01-01 · T · t\n")
        out = call(status, [])[1]
        self.assertIn("g1: waiting-owner (Pick A or B)", out)
        self.assertIn("unit PASS 12", out)
        self.assertIn("STOP: decide X", out)
        self.assertIn("Next decision ID: D8", out)


class TestRename(WS):
    def test_dry_run_counts_and_writes_nothing(self):
        import rename_paths
        self.init_git()
        self.write("moves.tsv", "# c\nold/dir\tnew/dir\n")
        self.write("doc.md", "see old/dir/a.md and old/dir-2/b.md\n")
        self.git("add", "-A")
        code, out = call(rename_paths, ["--rewrite", "moves.tsv"])
        self.assertEqual(code, 0)
        self.assertIn("would rewrite 1 path(s) in 1 file(s)", out)
        self.assertIn("old/dir/a.md", (self.tmp / "doc.md").read_text(encoding="utf-8"))
        code, out = call(rename_paths, ["--rewrite", "moves.tsv", "--apply"])
        text = (self.tmp / "doc.md").read_text(encoding="utf-8")
        self.assertIn("new/dir/a.md", text)
        self.assertIn("old/dir-2/b.md", text)    # a longer name is not matched

    def test_missing_map(self):
        import rename_paths
        self.assertEqual(call(rename_paths, ["--rewrite"])[0], 1)

    def test_move_tracked(self):
        import rename_paths
        self.init_git()
        self.write("moves.tsv", "a.txt\tsub/b.txt\n")
        self.write("a.txt", "x\n")
        self.git("add", "-A")
        self.assertEqual(call(rename_paths, ["--move", "moves.tsv"])[0], 0)
        self.assertTrue((self.tmp / "sub" / "b.txt").is_file())


class TestMdToPdfAndPyTests(WS):
    def test_md_to_pdf_without_browser_is_a_clear_error(self):
        import md_to_pdf
        if md_to_pdf.load_markdown() is None:
            self.skipTest("markdown package not installed")
        self.write("d.md", "# T\ntext\n")
        old = md_to_pdf.find_browser
        md_to_pdf.find_browser = lambda explicit=None: None
        self.addCleanup(lambda: setattr(md_to_pdf, "find_browser", old))
        code, out = call(md_to_pdf, [str(self.tmp / "d.md")])
        self.assertEqual(code, 1)
        self.assertIn("--browser", out)
        self.assertTrue((self.tmp / "d.html").is_file())

    def test_py_tests_selftest(self):
        p = subprocess.run([sys.executable, "-I", str(HERE / "py_tests.py"), "--selftest"],
                           capture_output=True, text=True, timeout=50)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        self.assertIn("selftest: PASS", p.stdout)


if __name__ == "__main__":
    unittest.main()
