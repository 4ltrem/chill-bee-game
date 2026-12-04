#!/usr/bin/env python3
"""Tests for the --time-scale passthrough of the shot tools (plan-fast-tests.md, criterion 10, task T1).

    python -I _tools/test_shot_tools.py

ui_shots.py, model_shots.py, model_snap.py and style_loop.py's shot run each pass --time-scale X (default 6) to the
Godot child as CB_TIME_SCALE. subprocess.run is faked: no Godot runs, and every file goes to a throwaway folder.
Standard library only.
"""
import contextlib
import io
import shutil
import sys
import tempfile
import types
import unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))  # -I leaves the script's folder off sys.path
import model_shots  # noqa: E402
import model_snap  # noqa: E402
import style_loop  # noqa: E402
import ui_shots  # noqa: E402


class FakeRun:
    """Records the env of each subprocess.run call; replies with no COMPLETED line."""

    def __init__(self):
        self.envs = []
        self.cmds = []

    def __call__(self, cmd, **kw):
        self.envs.append(kw.get("env"))
        self.cmds.append(cmd)
        return types.SimpleNamespace(stdout="", stderr="", returncode=1)


class ShotToolTimeScale(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.run = FakeRun()
        patcher = mock.patch("subprocess.run", self.run)
        patcher.start()
        self.addCleanup(patcher.stop)

    def godot_scale(self):
        env = self.run.envs[0]
        self.assertIsNotNone(env, "the Godot child gets no env")
        return env.get("CB_TIME_SCALE")

    def test_ui_shots_passes_time_scale(self):
        script = self.tmp / "game" / "tests" / "ui_compare_shots.gd"
        script.parent.mkdir(parents=True)
        script.write_text("", encoding="utf-8")
        (self.tmp / "game" / "project.godot").write_text("", encoding="utf-8")
        for extra, want in (([], "6"), (["--time-scale", "1"], "1")):
            self.run.envs.clear()
            with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                ui_shots.main([f"x={self.tmp}", "--script", str(script), *extra])
            self.assertEqual(self.godot_scale(), want)

    def test_model_shots_passes_time_scale(self):
        folder = self.tmp / "game" / "scenes" / "variants" / "pot-r1"
        folder.mkdir(parents=True)
        (folder / "pot-r1-a.tscn").write_text("", encoding="utf-8")
        with mock.patch.object(model_shots, "ROOT", self.tmp):
            for extra, want in (([], "6"), (["--time-scale", "1"], "1")):
                self.run.envs.clear()
                with contextlib.redirect_stdout(io.StringIO()), self.assertRaises(SystemExit):
                    model_shots.main(["pot-r1", *extra])
                self.assertEqual(self.godot_scale(), want)

    def test_model_shots_passes_view_args(self):
        folder = self.tmp / "game" / "scenes" / "variants" / "pot-r1"
        folder.mkdir(parents=True)
        (folder / "pot-r1-a.tscn").write_text("", encoding="utf-8")
        cases = (([], []),
                 (["--iso"], ["--cam-pitch=-35.264", "--cam-yaw=45"]),
                 (["--cam-yaw", "30"], ["--cam-yaw=30"]),
                 (["--rot", "0,90,0", "--offset", "0,0.5,0"], ["--rot=0,90,0", "--offset=0,0.5,0"]))
        with mock.patch.object(model_shots, "ROOT", self.tmp):
            for extra, want in cases:
                self.run.cmds.clear()
                with contextlib.redirect_stdout(io.StringIO()), self.assertRaises(SystemExit):
                    model_shots.main(["pot-r1", *extra])
                got = [c for c in self.run.cmds[0] if c.startswith(("--cam-", "--rot=", "--offset="))]
                self.assertEqual(got, want, extra)
            for bad in (["--rot", "1,2"], ["--iso", "--cam-yaw", "10"]):
                with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
                    model_shots.main(["pot-r1", *bad])

    def test_model_snap_passes_time_scale(self):
        out = self.tmp / "snaps" / "a.png"
        with mock.patch.object(model_snap, "ROOT", self.tmp), mock.patch.object(model_snap, "JOBS", self.tmp / "jobs.json"):
            for extra, want in (([], "6"), (["--time-scale", "1"], "1")):
                self.run.envs.clear()
                with self.assertRaises(SystemExit):
                    model_snap.main(["scenes/props/hive.tscn", "--out", str(out), *extra])
                self.assertEqual(self.godot_scale(), want)

    def test_style_loop_shot_run_passes_time_scale(self):
        @contextlib.contextmanager
        def step(name):
            yield types.SimpleNamespace(ok=False)

        self.addCleanup(setattr, style_loop, "TIME_SCALE", style_loop.TIME_SCALE)
        with mock.patch.object(style_loop.g, "live", types.SimpleNamespace(step=step)):
            for extra, want in (([], "6"), (["--time-scale", "1"], "1")):
                self.run.envs.clear()
                with self.assertRaises(SystemExit):  # a bad slug exits right after the arguments are read
                    style_loop.main(["Bad Slug", *extra])
                with self.assertRaises(style_loop.LoopError):
                    style_loop.render(self.tmp, self.tmp / "shots")
                self.assertEqual(self.godot_scale(), want)


if __name__ == "__main__":
    unittest.main()
