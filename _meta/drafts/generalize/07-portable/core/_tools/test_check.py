#!/usr/bin/env python3
"""Tests for check.py and precommit.py: each rule, the CLI exit codes, and the staged-diff floor.

    python -I _tools/test_check.py

Each test builds its own temp repo (PROJECT_ROOT) with a _tools/project.json. Standard library only.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import project  # noqa: E402
import check  # noqa: E402


def git(root, *args):
    return subprocess.run(["git", *args], cwd=root, capture_output=True, text=True, check=True).stdout


class Base(unittest.TestCase):
    config = {}

    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        (self.root / "_tools").mkdir()
        (self.root / "_tools" / "project.json").write_text(json.dumps(self.config), encoding="utf-8")
        (self.root / "README.md").write_text("".join(f"line {i}\n" for i in range(40)), encoding="utf-8")
        self.old = os.environ.get("PROJECT_ROOT")
        os.environ["PROJECT_ROOT"] = str(self.root)
        os.environ.pop("AGENT_HEADLESS", None)
        os.environ.pop("AGENT_ROLE", None)
        project.reset()

    def tearDown(self):
        if self.old is None:
            os.environ.pop("PROJECT_ROOT", None)
        else:
            os.environ["PROJECT_ROOT"] = self.old
        project.reset()
        shutil.rmtree(self.root, ignore_errors=True)

    def decide(self, **action):
        return check.check(action)["decision"]


class ShellRules(Base):
    def test_inline_code_refused(self):
        for cmd in ["python -c 'print(1)'", "python3 -I -c x", "node -e 1", "python - <<EOF\nx\nEOF",
                    "cat a.py | python", "py -c 1"]:
            self.assertEqual(self.decide(kind="shell", command=cmd), "deny", cmd)

    def test_script_by_path_allowed(self):
        for cmd in ["python -I _tools/links.py", "git status", "grep -n foo README.md", "ls > /dev/null"]:
            self.assertEqual(self.decide(kind="shell", command=cmd), "allow", cmd)

    def test_rewrite_by_shell_refused(self):
        for cmd in ["sed -i s/a/b/ README.md", "echo hi > README.md", "cat x | tee README.md",
                    "Set-Content README.md x"]:
            self.assertEqual(self.decide(kind="shell", command=cmd), "deny", cmd)

    def test_new_file_redirect_allowed(self):
        self.assertEqual(self.decide(kind="shell", command="echo hi > _runs/new.txt"), "allow")

    def test_cd_and_absolute_repo_path_refused(self):
        self.assertEqual(self.decide(kind="shell", command=f'cd "{self.root}" && ls'), "deny")
        self.assertEqual(self.decide(kind="shell", command=f"ls {self.root}/README.md"), "deny")


class WriteRules(Base):
    def test_whole_file_write_over_existing_refused(self):
        self.assertEqual(self.decide(kind="write", path="README.md"), "deny")

    def test_new_file_and_line_edit_allowed(self):
        self.assertEqual(self.decide(kind="write", path="docs/new.md"), "allow")
        self.assertEqual(self.decide(kind="edit", path="README.md"), "allow")

    def test_memory_files_may_be_replaced_whole(self):
        (self.root / "_meta" / "memory").mkdir(parents=True)
        (self.root / "_meta" / "memory" / "a.md").write_text("x", encoding="utf-8")
        self.assertEqual(self.decide(kind="write", path="_meta/memory/a.md"), "allow")

    def test_outside_repo_refused_except_plans(self):
        out = Path(tempfile.gettempdir()) / "elsewhere.txt"
        self.assertEqual(self.decide(kind="write", path=str(out)), "deny")
        self.assertEqual(self.decide(kind="edit", path=str(out)), "deny")
        self.assertEqual(self.decide(kind="write", path="/home/u/.claude/plans/p.md"), "allow")

    def test_check_reason_names_rule(self):
        r = check.check({"kind": "write", "path": "README.md"})
        self.assertEqual(r["rule"], "edit-lines-only")
        self.assertIn("line edit", r["reason"])


class ConfiguredRules(Base):
    config = {"guard": {"run_lock": {"path": "_meta/usage/run.lock", "protects": ["src/"]},
                        "restricted_scripts": {"scripts": ["test_run"], "allowed_roles": ["script-runner"]},
                        "no_publish": ["reports/votes/"],
                        "secrets": {"enabled": True}}}

    def test_run_lock(self):
        self.assertEqual(self.decide(kind="edit", path="src/a.py"), "allow")
        lock = self.root / "_meta" / "usage" / "run.lock"
        lock.parent.mkdir(parents=True)
        lock.write_text("x", encoding="utf-8")
        self.assertEqual(self.decide(kind="edit", path="src/a.py"), "deny")
        os.environ["AGENT_HEADLESS"] = "1"
        self.assertEqual(self.decide(kind="edit", path="src/a.py"), "allow")
        os.environ.pop("AGENT_HEADLESS")
        old = time.time() - 13 * 3600
        os.utime(lock, (old, old))
        self.assertEqual(self.decide(kind="edit", path="src/a.py"), "allow")

    def test_restricted_scripts(self):
        cmd = "python -I _tools/test_run.py all"
        self.assertEqual(self.decide(kind="shell", command=cmd), "deny")
        self.assertEqual(self.decide(kind="shell", command=cmd, role="script-runner"), "allow")
        os.environ["AGENT_ROLE"] = "script-runner"
        self.assertEqual(self.decide(kind="shell", command=cmd), "allow")

    def test_no_publish(self):
        self.assertEqual(self.decide(kind="publish", path="reports/votes/page.html"), "deny")
        self.assertEqual(self.decide(kind="publish", path="docs/explainer.html"), "allow")

    def test_secrets(self):
        self.assertEqual(self.decide(kind="shell", command="cat .env"), "deny")
        self.assertEqual(self.decide(kind="write", path="cfg.py", content="KEY='sk-abcdefghijklmnopqrstuv'"), "deny")
        self.assertEqual(self.decide(kind="write", path="cfg.py", content="KEY=os.environ['KEY']"), "allow")


class LinkDelete(Base):
    def test_folder_with_symlink_refused(self):
        target = self.root / "target"
        target.mkdir()
        folder = self.root / "tree"
        folder.mkdir()
        try:
            os.symlink(target, folder / "link", target_is_directory=True)
        except (OSError, NotImplementedError):
            self.skipTest("symlinks need extra rights on this machine")
        self.assertEqual(self.decide(kind="shell", command="rm -rf tree"), "deny")
        self.assertEqual(self.decide(kind="shell", command="rm -rf target"), "allow")


class FailOpen(Base):
    def test_bad_action_allows(self):
        self.assertEqual(check.check({"kind": "write", "path": None})["decision"], "allow")
        self.assertEqual(check.check({})["decision"], "allow")


class Cli(Base):
    def run_cli(self, *args, stdin=None):
        env = dict(os.environ, PROJECT_ROOT=str(self.root))
        return subprocess.run([sys.executable, "-I", str(HERE / "check.py"), *args], input=stdin, env=env,
                              capture_output=True, text=True, cwd=self.root)

    def test_exit_codes(self):
        self.assertEqual(self.run_cli("shell", "python", "-c", "1").returncode, 2)
        self.assertEqual(self.run_cli("edit", "README.md").returncode, 0)
        r = self.run_cli("--json", stdin=json.dumps({"kind": "write", "path": "README.md"}))
        self.assertEqual(r.returncode, 2)
        self.assertEqual(json.loads(r.stdout)["decision"], "deny")


class Staged(Base):
    def setUp(self):
        super().setUp()
        git(self.root, "init", "-q")
        git(self.root, "config", "user.email", "t@example.invalid")
        git(self.root, "config", "user.name", "t")
        git(self.root, "add", "-A")
        git(self.root, "commit", "-qm", "base")

    def test_line_edit_passes(self):
        text = (self.root / "README.md").read_text(encoding="utf-8").replace("line 3\n", "line three\n")
        (self.root / "README.md").write_text(text, encoding="utf-8")
        git(self.root, "add", "README.md")
        self.assertEqual(check.staged(), [])

    def test_whole_file_rewrite_refused(self):
        (self.root / "README.md").write_text("".join(f"new {i}\n" for i in range(40)), encoding="utf-8")
        git(self.root, "add", "README.md")
        found = check.staged()
        self.assertEqual([f["rule"] for f in found], ["edit-lines-only"])
        os.environ["ALLOW_REWRITE"] = "1"
        try:
            self.assertEqual(check.staged(), [])
        finally:
            os.environ.pop("ALLOW_REWRITE")


if __name__ == "__main__":
    unittest.main(verbosity=1)
