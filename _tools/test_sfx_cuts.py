#!/usr/bin/env python3
"""Tests for sfx_cuts.py, the SFX clip analysis and audition-cut tool (plan-sfx-cuts.md, criteria 2, 3, 5, 6, 7, task T2).

    python -I _tools/test_sfx_cuts.py

With ffmpeg off the PATH, point FFMPEG at it (Bash):
    env FFMPEG="$LOCALAPPDATA/Microsoft/WinGet/Packages/Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe/ffmpeg-9.1-full_build/bin/ffmpeg.exe" python -I _tools/test_sfx_cuts.py

Fixtures are built with wave + math in a throwaway folder, at 44,100 Hz on purpose (a rate filter that assumes 22,050 Hz
fails): a mono click file (zeros to 0.50 s, 5 ms 1 kHz bursts at 0.50, 0.90 and 1.40 s, zeros to 2.00 s), a pure
silence file, and a stereo 441 Hz sine loop cut off mid-cycle so its wrap jumps. Cases that need ffmpeg skip with
"ffmpeg not found: winget install ffmpeg" when it can't be resolved; the missing-ffmpeg case (criterion 7) always runs.
Standard library only.
"""
import json
import math
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
import wave
from array import array
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))  # -I leaves the script's folder off sys.path
SCRIPT = TOOLS / "sfx_cuts.py"
try:
    import sfx_cuts  # noqa: E402
    IMPORT_ERROR = None
except Exception as exc:  # T1 may not exist yet; the tests then fail with this reason instead of the file not loading
    sfx_cuts = None
    IMPORT_ERROR = f"{type(exc).__name__}: {exc}"

RATE = 44100
CLICKS = (0.50, 0.90, 1.40)
CLICK_S = 0.005
FILE_S = 2.00
LOOP_FRAMES = 44125  # 441 Hz = 100 samples a cycle; 44,125 ends a quarter cycle in, near the crest
TOL = 0.020
DUR_TOL = 0.030
SKIP_MSG = "ffmpeg not found: winget install ffmpeg"


def find_ffmpeg():
    env = os.environ.get("FFMPEG")
    if env and Path(env).is_file():
        return env
    return shutil.which("ffmpeg")


FFMPEG = find_ffmpeg()
needs_ffmpeg = unittest.skipUnless(FFMPEG, SKIP_MSG)


def write_wav(path, channels, frames):
    """frames: list of per-frame tuples of floats in -1..1, written as 16-bit PCM."""
    data = array("h", (int(round(max(-1.0, min(1.0, v)) * 32767)) for f in frames for v in f))
    if sys.byteorder != "little":
        data.byteswap()
    with wave.open(str(path), "wb") as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data.tobytes())


def click_frames():
    out = [0.0] * int(round(FILE_S * RATE))
    n = int(round(CLICK_S * RATE))
    for t in CLICKS:
        s = int(round(t * RATE))
        for i in range(n):
            out[s + i] = 0.5 * math.sin(2 * math.pi * 1000 * i / RATE)
    return [(v,) for v in out]


def loop_channels():
    ch0 = [0.8 * math.sin(2 * math.pi * 441 * i / RATE) for i in range(LOOP_FRAMES)]
    ch1 = [0.6 * math.sin(2 * math.pi * 441 * i / RATE) for i in range(LOOP_FRAMES)]
    return ch0, ch1


def quantized(v):
    return int(round(v * 32767)) / 32767


def run_cli(*args, env=None):
    return subprocess.run([sys.executable, "-I", str(SCRIPT), *map(str, args)], capture_output=True, text=True,
                          env=env, timeout=300)


def find_entry(analysis, stem):
    """The analysis.json entry for the file with this stem, whatever the container (list, dict, {"files": ...})."""
    if isinstance(analysis, dict) and isinstance(analysis.get("files"), (list, dict)):
        analysis = analysis["files"]
    items = list(analysis.items()) if isinstance(analysis, dict) else [(None, e) for e in analysis]
    for key, entry in items:
        names = [key] + ([entry.get(k) for k in ("file", "path", "source", "name", "stem")] if isinstance(entry, dict)
                         else [])
        if any(isinstance(n, str) and stem in n for n in names):
            return entry
    if len(items) == 1:
        return items[0][1]
    raise AssertionError(f"no analysis entry for {stem}: keys {[k for k, _ in items]}")


class Base(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = Path(tempfile.mkdtemp(prefix="sfx_cuts_test_"))
        cls.clicks = cls.tmp / "clicks.wav"
        cls.silent = cls.tmp / "silent.wav"
        cls.loop = cls.tmp / "loop.wav"
        write_wav(cls.clicks, 1, click_frames())
        write_wav(cls.silent, 1, [(0.0,)] * int(round(FILE_S * RATE)))
        cls.ch0, cls.ch1 = loop_channels()
        write_wav(cls.loop, 2, list(zip(cls.ch0, cls.ch1)))

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.tmp, ignore_errors=True)

    def setUp(self):
        if sfx_cuts is None:
            self.fail(f"_tools/sfx_cuts.py not importable: {IMPORT_ERROR}")

    def env_with_ffmpeg(self):
        env = dict(os.environ)
        env["FFMPEG"] = FFMPEG
        return env

    def analyze_clicks(self):
        samples, rate, _ = sfx_cuts.decode(str(self.clicks))
        env = sfx_cuts.envelope(samples, rate)
        peak = max(abs(v) for v in samples)
        peak_db = 20 * math.log10(peak) if peak > 0 else -120.0
        return samples, rate, env, peak_db


@needs_ffmpeg
class Analysis(Base):
    """Criterion 3: onsets and silences on the synthetic click file."""

    def test_decode_is_mono_22050(self):
        samples, rate, channels = sfx_cuts.decode(str(self.clicks))
        self.assertEqual((rate, channels), (22050, 1))
        self.assertAlmostEqual(len(samples) / rate, FILE_S, delta=TOL)

    def test_envelope_floor(self):
        _, _, env, _ = self.analyze_clicks()
        self.assertAlmostEqual(len(env) * 0.010, FILE_S, delta=0.011)
        self.assertGreaterEqual(min(env), -120.0 - 1e-6)
        self.assertAlmostEqual(min(env), -120.0, delta=1e-6, msg="a frame of pure zeros floors at -120 dBFS")

    def test_onsets_at_clicks(self):
        _, _, env, _ = self.analyze_clicks()
        found = sfx_cuts.onsets(env)
        self.assertEqual(len(found), len(CLICKS), f"onsets {found}")
        for got, want in zip(sorted(found), CLICKS):
            self.assertAlmostEqual(got, want, delta=TOL)

    def test_no_onset_in_silence(self):
        _, _, env, _ = self.analyze_clicks()
        for t in sfx_cuts.onsets(env):
            self.assertTrue(any(abs(t - c) <= TOL for c in CLICKS), f"onset {t} s falls in silence")
        samples, rate, _ = sfx_cuts.decode(str(self.silent))
        self.assertEqual(sfx_cuts.onsets(sfx_cuts.envelope(samples, rate)), [])

    def test_head_and_tail_silence(self):
        _, _, env, peak_db = self.analyze_clicks()
        head, tail, _gaps = sfx_cuts.silences(env, peak_db)
        self.assertAlmostEqual(head, CLICKS[0], delta=TOL)
        self.assertAlmostEqual(tail, FILE_S - (CLICKS[-1] + CLICK_S), delta=TOL)  # 0.595


@needs_ffmpeg
class Seam(Base):
    """Criterion 1's seam figures: the wrap's jump is flagged and the suggested end is a zero crossing on channel 0."""

    def test_seam_flags_jump(self):
        s = sfx_cuts.seam(str(self.loop))
        for key in ("jump_db", "step", "suggested_end", "suggested_end_sample"):
            self.assertIn(key, s)
        self.assertEqual(len(s["step"]), 2, "one step per channel")
        # the file ends near the crest (0.8 on ch0, 0.6 on ch1) and starts at 0
        self.assertGreater(abs(s["step"][0]), 0.5)
        self.assertGreater(abs(s["step"][1]), 0.35)

    def test_suggested_end_is_zero_crossing(self):
        s = sfx_cuts.seam(str(self.loop))
        end = int(s["suggested_end_sample"])
        self.assertTrue(0 < end <= LOOP_FRAMES, f"suggested end {end}")
        self.assertNotEqual(end, LOOP_FRAMES - 1, "suggested end left at the last sample")
        ch0 = [quantized(v) for v in self.ch0]
        near = [ch0[i] for i in (end - 1, end) if 0 <= i < LOOP_FRAMES]
        sign_change = 0 < end < LOOP_FRAMES and (ch0[end - 1] <= 0 <= ch0[end] or ch0[end - 1] >= 0 >= ch0[end])
        self.assertTrue(sign_change or any(abs(v) < 0.05 for v in near),
                        f"sample {end} is not a zero crossing on channel 0: {near}")
        self.assertAlmostEqual(s["suggested_end"], end / RATE, delta=0.001)


@needs_ffmpeg
class Analyze(Base):
    """Criterion 2: analysis.json, one <stem>.svg and one report.md row per input."""

    def test_outputs_per_file(self):
        out = self.tmp / "analysis"
        r = run_cli("analyze", self.clicks, self.loop, "--loop", self.loop, "--out", out, env=self.env_with_ffmpeg())
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertTrue((out / "analysis.json").is_file())
        analysis = json.loads((out / "analysis.json").read_text(encoding="utf-8"))
        report = (out / "report.md").read_text(encoding="utf-8")
        rows = [ln for ln in report.splitlines() if ln.startswith("|")]
        for path in (self.clicks, self.loop):
            self.assertTrue((out / f"{path.stem}.svg").is_file(), f"{path.stem}.svg missing")
            self.assertTrue(any(path.stem in ln for ln in rows), f"no report.md row for {path.stem}")
            find_entry(analysis, path.stem)


@needs_ffmpeg
class Render(Base):
    """Criteria 4-6: rendered durations, onset:N resolution, a missing onset stops with nothing written."""

    def write_recipes(self, name, cuts):
        path = self.tmp / f"{name}.json"
        path.write_text(json.dumps({name: {"source": str(self.clicks), "loop": False, "cuts": cuts}}), encoding="utf-8")
        return path

    def test_render_durations(self):
        cuts = [
            {"letter": "A", "desc": "plain", "start": 0.2, "length": 1.2},
            {"letter": "B", "desc": "tempo", "start": 0.2, "length": 1.2, "tempo": 1.5},
            {"letter": "C", "desc": "rate", "start": 0.2, "length": 1.2, "rate": 0.7},
            {"letter": "D", "desc": "loop", "start": 0.2, "length": 0.5, "loop_times": 3},
            {"letter": "E", "desc": "layers", "start": 0.2, "length": 0.5, "rate": 0.8, "loop_times": 2,
             "layers": [{"start": 0.8, "rate": 1.1, "gain_db": -3}, {"start": 1.2, "rate": 0.9}]},
        ]
        expected = {"A": 1.2, "B": 1.2 / 1.5, "C": 1.2 / 0.7, "D": 0.5 * 3, "E": 0.5 / 0.8 * 2}
        recipes = self.write_recipes("durations", cuts)
        out = self.tmp / "render"
        r = run_cli("render", recipes, "--out", out, env=self.env_with_ffmpeg())
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        folder = out / "durations"
        self.assertTrue((folder / "notes.json").is_file(), "notes.json missing")
        for letter, want in expected.items():
            files = sorted(folder.glob(f"{letter}_*.ogg"))
            self.assertEqual(len(files), 1, f"{letter}: {files}")
            self.assertTrue((folder / f"{files[0].stem}.svg").is_file(), f"{files[0].stem}.svg missing")
            samples, rate, _ = sfx_cuts.decode(str(files[0]))
            self.assertAlmostEqual(len(samples) / rate, want, delta=DUR_TOL, msg=f"{files[0].name}")

    def test_onset_resolves_zero_based(self):
        out = self.tmp / "analysis_r"
        r = run_cli("analyze", self.clicks, "--out", out, env=self.env_with_ffmpeg())
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        entry = find_entry(json.loads((out / "analysis.json").read_text(encoding="utf-8")), self.clicks.stem)
        moment = {"source": str(self.clicks), "loop": False,
                  "cuts": [{"letter": "A", "desc": "second", "start": "onset:1", "length": 0.1}]}
        cuts = sfx_cuts.resolve_recipe(moment, entry)
        self.assertEqual(len(cuts), 1)
        self.assertAlmostEqual(float(cuts[0]["start"]), CLICKS[1] - 0.010, delta=TOL)  # 0.89
        bad = {"source": str(self.clicks), "loop": False,
               "cuts": [{"letter": "A", "desc": "none", "start": "onset:9", "length": 0.1}]}
        with self.assertRaises(SystemExit) as cm:
            sfx_cuts.resolve_recipe(bad, entry)
        self.assertNotIn(cm.exception.code, (0, None))

    def test_lowpass_dulls_the_click(self):
        """A 200 Hz low-pass takes the 1 kHz click down by at least 10 dB against the same cut unfiltered."""
        recipes = self.write_recipes("lowpass", [
            {"letter": "A", "desc": "plain", "start": 0.4, "length": 0.2},
            {"letter": "B", "desc": "dull", "start": 0.4, "length": 0.2, "lowpass": 200},
        ])
        out = self.tmp / "render_lp"
        r = run_cli("render", recipes, "--out", out, env=self.env_with_ffmpeg())
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        peaks = {}
        for letter in "AB":
            f = sorted((out / "lowpass").glob(f"{letter}_*.ogg"))[0]
            samples, _, _ = sfx_cuts.decode(str(f))
            peaks[letter] = 20 * math.log10(max(abs(v) for v in samples))
        self.assertGreaterEqual(peaks["A"] - peaks["B"], 10.0, peaks)

    def test_missing_onset_renders_nothing(self):
        recipes = self.write_recipes("missing", [
            {"letter": "A", "desc": "fine", "start": 0.2, "length": 0.3},
            {"letter": "B", "desc": "none", "start": "onset:9", "length": 0.1},
        ])
        out = self.tmp / "render_missing"
        r = run_cli("render", recipes, "--out", out, env=self.env_with_ffmpeg())
        self.assertNotEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertTrue((r.stdout + r.stderr).strip(), "no error message")
        written = [p for p in out.rglob("*") if p.is_file()] if out.exists() else []
        self.assertEqual(written, [], f"files written: {written}")


class MissingFfmpeg(Base):
    """Criterion 7: no ffmpeg on FFMPEG or PATH -> one line naming the install, exit 2."""

    def test_both_commands_exit_2(self):
        empty = self.tmp / "empty_path"
        empty.mkdir(exist_ok=True)
        env = dict(os.environ)
        env["FFMPEG"] = str(self.tmp / "no_such_ffmpeg.exe")
        env["FFPROBE"] = str(self.tmp / "no_such_ffprobe.exe")
        env["PATH"] = str(empty)
        recipes = self.tmp / "nf.json"
        recipes.write_text(json.dumps({"nf": {"source": str(self.clicks), "loop": False, "cuts": [
            {"letter": "A", "desc": "plain", "start": 0.0, "length": 0.5}]}}), encoding="utf-8")
        for args in (("analyze", self.clicks, "--out", self.tmp / "nf_a"),
                     ("render", recipes, "--out", self.tmp / "nf_r")):
            r = run_cli(*args, env=env)
            self.assertEqual(r.returncode, 2, f"{args[0]}: {r.stdout + r.stderr}")
            self.assertIn("winget install ffmpeg", r.stdout + r.stderr, args[0])


if __name__ == "__main__":
    unittest.main(verbosity=2)
