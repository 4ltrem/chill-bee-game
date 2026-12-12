#!/usr/bin/env python3
"""Tests for check.py (every rule), hook_shim.py (each tool's hook JSON) and context_guard.py, in a temp repo.

    python -I _tools/test_check.py
"""
import json
import os
import shutil
import sys
import tempfile
import time
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check  # noqa: E402
import context_guard  # noqa: E402
import hook_shim  # noqa: E402

CFG = {"guard": {"headless_env": "AGENT_HEADLESS", "whole_write_ok": ["_meta/memory/"], "outside_write_ok": ["/.claude/plans/"],
                 "run_owned": ["src/"], "run_lock": "_meta/usage/goal-run.lock", "lock_stale_hours": 12,
                 "runner_role": "script-runner", "runner_scripts": ["test_run"], "votes_paths": ["reports/votes/"],
                 "commit_rewrite_min_lines": 20, "commit_rewrite_share": 0.9, "commit_inline_code_files": [".sh"]},
       "paths": {"drafts": "_meta/drafts", "throwaway": "reports/_runs", "votes_page": "reports/votes/votes.html"},
       "context": {"window": 1000, "warn_at": [50, 75]}, "session": {"handoff": "_meta/memory/session-handoff.md"}}


class CheckTest(unittest.TestCase):
    def setUp(self):
        self.repo = tempfile.mkdtemp()
        Path(self.repo, "README.md").write_text("hi\n", encoding="utf-8")

    def tearDown(self):
        shutil.rmtree(self.repo, ignore_errors=True)

    def c(self, action, env=None):
        return check.check(action, repo=self.repo, cfg=CFG, env=env or {})

    def test_inline_code_refused(self):
        for cmd in ('python -c "print(1)"', "node -e 1", "python - <<EOF\nprint(1)\nEOF", "echo x | python"):
            self.assertEqual(self.c({"kind": "shell", "command": cmd})["rule"], "no-inline-code", cmd)

    def test_script_by_path_allowed(self):
        self.assertEqual(self.c({"kind": "shell", "command": "python -I _tools/links.py"})["decision"], "allow")

    def test_whole_file_rewrites_refused(self):
        self.assertEqual(self.c({"kind": "write", "path": "README.md"})["rule"], "edit-lines-only")
        self.assertEqual(self.c({"kind": "shell", "command": "echo x > README.md"})["rule"], "edit-lines-only")
        self.assertEqual(self.c({"kind": "shell", "command": "sed -i s/a/b/ README.md"})["rule"], "edit-lines-only")

    def test_new_file_and_line_edit_allowed(self):
        self.assertEqual(self.c({"kind": "write", "path": "new.md"})["decision"], "allow")
        self.assertEqual(self.c({"kind": "edit", "path": "README.md"})["decision"], "allow")

    def test_memory_may_be_written_whole(self):
        Path(self.repo, "_meta/memory").mkdir(parents=True)
        Path(self.repo, "_meta/memory/x.md").write_text("a\n", encoding="utf-8")
        self.assertEqual(self.c({"kind": "write", "path": "_meta/memory/x.md"})["decision"], "allow")

    def test_repo_only(self):
        self.assertEqual(self.c({"kind": "shell", "command": f'cd "{self.repo}" && ls'})["rule"], "repo-only")
        self.assertEqual(self.c({"kind": "shell", "command": f"ls {self.repo}/x"})["rule"], "repo-only")

    def test_outside_write_refused_plans_allowed(self):
        out = os.path.join(tempfile.gettempdir(), "elsewhere", "x.md")
        self.assertEqual(self.c({"kind": "write", "path": out})["rule"], "outside-write")
        self.assertEqual(self.c({"kind": "write", "path": "/home/u/.claude/plans/p.md"})["decision"], "allow")

    def test_votes_page_never_published_separately(self):
        self.assertEqual(self.c({"kind": "publish", "path": "reports/votes/votes.html"})["rule"], "one-votes-page")
        self.assertEqual(self.c({"kind": "publish", "path": "docs/page.html"})["decision"], "allow")

    def test_run_owned_paths_while_locked(self):
        lock = Path(self.repo, "_meta/usage/goal-run.lock")
        lock.parent.mkdir(parents=True)
        lock.write_text("", encoding="utf-8")
        self.assertEqual(self.c({"kind": "edit", "path": "src/a.py"})["rule"], "run-owns-paths")
        self.assertEqual(self.c({"kind": "edit", "path": "src/a.py"}, env={"AGENT_HEADLESS": "1"})["decision"], "allow")
        old = time.time() - 13 * 3600
        os.utime(lock, (old, old))
        self.assertEqual(self.c({"kind": "edit", "path": "src/a.py"})["decision"], "allow")

    def test_runner_only(self):
        cmd = "python -I _tools/test_run.py all"
        self.assertEqual(self.c({"kind": "shell", "command": cmd})["rule"], "runner-only")
        self.assertEqual(self.c({"kind": "shell", "command": cmd, "agent": "script-runner"})["decision"], "allow")
        listing = "wc -l _tools/a.py _tools/test_run.py"   # a file list, not a run (the original's false positive)
        self.assertEqual(self.c({"kind": "shell", "command": listing})["decision"], "allow")

    def test_link_delete(self):
        target = tempfile.mkdtemp()
        folder = Path(self.repo, "wt")
        folder.mkdir()
        try:
            os.symlink(target, folder / "link", target_is_directory=True)
        except (OSError, NotImplementedError):
            self.skipTest("cannot create a symlink here")
        self.assertEqual(self.c({"kind": "shell", "command": "rm -rf wt"})["rule"], "link-delete")
        shutil.rmtree(target, ignore_errors=True)

    def test_commit_rules(self):
        old = [f"line {i}" for i in range(30)]
        self.assertEqual(self.c({"kind": "commit", "path": "a.md", "status": "M", "old_lines": old,
                                 "new_lines": [f"new {i}" for i in range(30)]})["rule"], "edit-lines-only")
        self.assertEqual(self.c({"kind": "commit", "path": "a.md", "status": "M", "old_lines": old,
                                 "new_lines": old[:-1] + ["changed"]})["decision"], "allow")
        self.assertEqual(self.c({"kind": "commit", "path": "x.sh", "status": "A", "old_lines": [],
                                 "new_lines": ['python -c "1"']})["rule"], "no-inline-code")
        self.assertEqual(self.c({"kind": "commit", "path": "x.md", "status": "A", "old_lines": [],
                                 "new_lines": ['never run python -c']})["decision"], "allow")

    def test_unreadable_action_fails_open(self):
        self.assertEqual(check.check({"kind": "shell", "command": None}, repo=self.repo, cfg=CFG, env={})["decision"], "allow")


class ShimTest(unittest.TestCase):
    def test_actions_per_tool(self):
        self.assertEqual(hook_shim.actions("claude-code", {"tool_name": "Bash", "tool_input": {"command": "ls"}})[0]["kind"], "shell")
        self.assertEqual(hook_shim.actions("kilo", {"tool": "write", "args": {"filePath": "a"}})[0],
                         {"kind": "write", "path": "a", "agent": None})
        patch = "*** Begin Patch\n*** Add File: a.md\n+x\n*** Update File: b.md\n*** End Patch"
        got = hook_shim.actions("codex", {"tool_name": "apply_patch", "tool_input": {"input": patch}})
        self.assertEqual([(g["kind"], g["path"]) for g in got], [("write", "a.md"), ("edit", "b.md")])
        self.assertEqual(hook_shim.actions("cursor", {"command": "ls"})[0]["kind"], "shell")
        self.assertEqual(hook_shim.actions("codex", {"tool_name": "shell", "tool_input": {"command": ["bash", "-lc", "ls"]}})[0]["command"], "ls")

    def test_deny_output_shapes(self):
        self.assertEqual(hook_shim.deny_output("claude-code", None, "r")["hookSpecificOutput"]["permissionDecision"], "deny")
        self.assertEqual(hook_shim.deny_output("cursor", None, "r")["permission"], "deny")
        self.assertEqual(hook_shim.deny_output("kilo", None, "r")["decision"], "deny")


class ContextTest(unittest.TestCase):
    def test_warns_once_per_threshold(self):
        root = tempfile.mkdtemp()
        try:
            got = [context_guard.warning(u, "s1", root=root, cfg=CFG) for u in (300, 510, 600, 760, 900)]
            self.assertEqual([g is not None for g in got], [False, True, False, True, False])
            self.assertIn("76%", got[3])   # the message gives the actual reading, past the 75% threshold
            self.assertIsNone(context_guard.warning(None, "s1", root=root, cfg=CFG))
        finally:
            shutil.rmtree(root, ignore_errors=True)


if __name__ == "__main__":
    unittest.main(verbosity=1)
