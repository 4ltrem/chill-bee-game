#!/usr/bin/env python3
"""Run the Godot test suites and print a short summary instead of the raw log.

    python -I _tools/godot_run.py [SUITE ...] [--root game] [--refresh] [--json FILE] [--markdown] [--timeout S]
                                  [--only T1,T2] [--time-scale X] [--skip-x1] [--set KEY=VALUE ...]
                                  [--shards N] [--changed [REF]] [--fixed-fps N]

--only, --time-scale and --skip-x1 set CB_ONLY, CB_TIME_SCALE and CB_SKIP_X1=1 for the Godot run (run_tests.gd
reads them), so no shell `VAR=value` prefix is needed: Claude Code cannot allow-list such prefixes cleanly. An
env var already set in the caller's environment still works when its flag is not given. --time-scale goes to every
suite and shot run (snapshot excepted: it stays at its recorded speed). Windowed suites run with --disable-vsync and
--max-fps 0; --fixed-fps N (or a suite's "fixed_fps" key) adds Godot's --fixed-fps N.
plan-fast-tests: unit prints its 10 slowest tests and a SLOW line for each over SLOW_TEST_MS (X1 tests excepted); a
full unit run writes reports/_runs/test-times.json. --shards N splits the unit suite over N Godot processes (balanced
by test-times.json, each with its own APPDATA/LOCALAPPDATA user folder) and merges their logs into one unit.log.
--changed [REF] (default HEAD) runs only the unit tests goal_agent.change_impact maps to the files changed since REF
(untracked included); a CORE_FILES change, or no mapped test, runs the full suite. G3: run_tests.gd's FIXED_FPS_TESTS
run as one extra shard at --fixed-fps 60 under --shards; an --only/--changed pick made only of them gets --fixed-fps
60 (a mix runs without it and prints a NOTE). --set KEY=VALUE goes after
`--`; run_tests.gd (unit) lays it over the reset config for the whole run and prints "Config overrides (--set)";
the windowed suites ignore it for now.

Suites: unit (run_tests.gd, headless), start (a headless start, errors only), play (play_loop.gd),
measure (r4_measure.gd), snapshot (snapshot_pop.gd), ui (ui_bounds_pixels.gd), touch (touch_windowed.gd);
the windowed ones open a 720x1280 window. `all` runs every test suite; no suite means `unit start`.
`start` always runs first when asked for; if a script fails to parse there, the other suites are SKIPPED (L53).
Shot runs (by name only, not in `all`; PASS = exit 0 + COMPLETED): lid (lid_shots.gd, the hive lid's close shot every
10% plus per-node penetration, into ROOT/../game/reports/votes/lid-close/<YYYY-MM-DD>/x<scale>/); style (style_shots.gd, into game/reports/style/_rex/<date>/x<scale>/); fixture (make_recording_fixture.gd, rewrites
tests/fixtures/recording_fill_and_back.json; PASS = exit 0 + its "wrote" line).

    python -I _tools/godot_run.py check [--refresh] FILE.gd ...

`check` parses each script with Godot's --check-only (no game start, a few seconds each) and prints `CHECK PASS
<file>` or `CHECK FAIL <file>` with its error lines; exit 1 when any fails (trace-analysis item 1, 0.3.5 run: Quinn's
tests never parsed). goal_agent.py runs it on a step's changed scripts before the tests check; agents may run it.

Why: agents used to read Godot's raw output, hundreds of lines a run, much of it engine noise (the
headless dummy renderer's `mesh_get_surface_count` errors). Each raw log now goes to
game/reports/_runs/<stamp>/<suite>.log and the agent sees only: the result, the counts, each FAIL line,
each MEASURE line, and how many noise lines were dropped. `--refresh` first rebuilds Godot's import
and class cache (needed after a new `class_name` or in a fresh checkout or worktree).

Every suite prints `PASS  ...` / `FAIL  ...` lines, a `---- N passed|checks, M failed` total, optional
`MEASURE ...` lines and, for windowed suites, `COMPLETED`. Exit code 0 only when every suite passed.
Standard library only.
"""
import argparse
import concurrent.futures
import datetime
import json
import os
import re
import subprocess
import sys
import threading
import time
from pathlib import Path

TOOLS =os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(TOOLS)
sys.path.insert(0, TOOLS)  # -I leaves the script's folder off sys.path
from godot_path import GODOT  # noqa: E402
import live  # noqa: E402
import test_registry  # noqa: E402
WINDOW =["--resolution", "720x1280", "--position", "0,0"]

SUITES = {
    "unit": {"script": "res://tests/run_tests.gd", "headless": True, "sets": True},   # reads --set (test_base.gd)
    "start": {"script": None, "headless": True},
    "play": {"script": "res://tests/play_loop.gd", "headless": False},
    "measure": {"script": "res://tests/r4_measure.gd", "headless": False},
    "snapshot": {"script": "res://tests/snapshot_pop.gd", "headless": False},
    "ui": {"script": "res://tests/ui_bounds_pixels.gd", "headless": False},
    "touch": {"script": "res://tests/touch_windowed.gd", "headless": False},
    # a suite may set "fixed_fps": 60 (adds Godot's --fixed-fps 60: each frame is 1/60 s of game time, no wall wait);
    # plan-fast-tests Q2/Q4 decide which suites use it, none does yet
    # shot runs: no pass/fail total; PASS = exit 0 + COMPLETED. --out is relative to the checkout root (the folder above game/)
    # {scale} = x<CB_TIME_SCALE> (x1, x6), so runs at two speeds land in two folders for shot_diff.py (plan-fast-tests Q4)
    "lid": {"script": "res://tests/lid_shots.gd", "headless": False, "shots": True, "args": ["--out=game/reports/votes/lid-close/{date}/{scale}"]},
    "style": {"script": "res://tests/style_shots.gd", "headless": False, "shots": True, "args": ["--out=res://reports/style/_rex/{date}/{scale}/"]},
    # fixture runs: rewrite a test fixture by driving the game; PASS = exit 0 + the `done` line
    "fixture": {"script": "res://tests/make_recording_fixture.gd", "headless": True, "shots": True, "done": "wrote "},
}
ALL = [s for s in SUITES if not SUITES[s].get("shots")]   # `all` = the test suites; shot runs are asked for by name

# Engine noise: printed by Godot 4.2.1's headless dummy renderer when meshes are freed (0.1 report).
NOISE = [re.compile(p) for p in (
    r'Parameter "m" is null',
    r"mesh_get_surface_count",
    r"^\s*at: mesh_get_surface_count",
    r"^\s*at: \w+ \(servers/rendering/dummy",
    r"^WARNING: MusicPlayer: res://assets/audio/music/main_theme\.ogg not found",   # 0.3.4 item 6: "no error, one warning"
)]
# Exit-leak race (designer 12/3, _runs/20261203-163009): about 1 start in 3, the looping bee hum and meadow bed are still
# held by the audio thread when --quit-after ends the run, even with every player stopped in _exit_tree. The two
# generic lines count as noise only when `start` (always --verbose) names at least one leak and every one is audio.
EXIT_LEAK = re.compile(r"ObjectDB instances leaked at exit|Resources still in use at exit")
LEAK_NAMED = re.compile(r"^\s*(Leaked instance:|Resource still in use:)")
AUDIO_LEAK = re.compile(r"res://assets/audio/|Leaked instance: (AudioStreamPlaybackOggVorbis|OggPacketSequencePlayback):")


def audio_only_exit_leak(text):
    """Pure: the run's named leaks exist and are all audio streams or their playbacks."""
    named = [l for l in text.splitlines() if LEAK_NAMED.match(l)]
    return bool(named) and all(AUDIO_LEAK.search(l) for l in named)


TOTAL = re.compile(r"^---- (\d+) (passed|checks), (\d+) failed")
# L41: a flat 900 s cut the grown unit suite (218 tests, ~4.5 s each at x6) at 198 passed, twice. The unit timeout now
# follows the test count, within a floor and a hard cap; other suites keep 900 s. `--timeout S` overrides both.
SUITE_TIMEOUT, UNIT_BASE_S, UNIT_PER_TEST_S, UNIT_CAP_S = 900, 300, 6, 1800
ERROR = re.compile(r"^(ERROR|SCRIPT ERROR|WARNING|USER ERROR|USER WARNING|Parse Error)\b")
# L53: 0.3.1 C4's duplicate `at_second_stop()` left main.gd unparsable and every suite still ran into its timeout (30 min
# for one round). `start` (a few seconds) now runs first; a script that fails to parse there skips the other suites.
PARSE_BROKEN = re.compile(r"Parse Error|Failed to load script")
# plan-fast-tests criteria 2-4: per-test times, shards, diff-picked tests
SLOW_TEST_MS = 5000   # a unit test over this prints a SLOW line (X1 tests excepted)
SLOWEST_N = 10
TIME_LINE = re.compile(r"^TIME\s+(\S+)\s+(\d+)\s*ms")
RESULT_LINE = re.compile(r"^(PASS|FAIL|TIME)\s+(\S+)")
TIMES_FILE = "test-times.json"   # in reports/_runs/: {test: ms}, from the newest full unit run
SHARD0_FILES = ("test_dev.gd", "test_replay.gd", "test_journal.gd")   # user://dev_config, the replay file, journal.csv writes
SHARED_FILE = re.compile(r"journal\.csv|JOURNAL_CSV")   # test_journal.gd rewrites it: its readers stay in shard 0
FUNC_LINE = re.compile(r"^(?:static\s+)?func\s+(\w+)")
FIXED_FPS = 60   # G3: run_tests.gd's FIXED_FPS_TESTS (per-frame samplers) run under --fixed-fps 60
NO_TIME_SCALE = ("snapshot",)   # snapshot_pop.gd stays at its recorded speed (plan-fast-tests, out of scope)


def start_first(suites):
    """Pure: the suites in run order, `start` moved to the front when asked for (L53)."""
    return (["start"] + [s for s in suites if s != "start"]) if "start" in suites else list(suites)


def parse_broken(result):
    """Pure: the `start` result shows a script that does not parse (L53)."""
    return result["suite"] == "start" and any(PARSE_BROKEN.search(e) for e in result["errors"])


def skipped(suite):
    """The summary of a suite not run because a script does not parse (L53)."""
    return {"suite": suite, "status": "SKIPPED", "exit": None, "total": None,
            "fails": ["FAIL  not run: a script does not parse (see the start suite's errors)"], "measures": [],
            "errors": [], "noise_dropped": 0, "completed": False, "log": "-"}


VERBOSE = False   # --verbose: add Godot's --verbose to every suite's command


def command(suite, root, sets=(), fixed_fps=None, scale=1.0):
    """`sets`: --set KEY=VALUE config overrides, passed as user args after `--`, as ui_shots.py passes them to
    ui_compare_shots.gd; the suite script applies them (obstacles item 7). `fixed_fps` (--fixed-fps N), else the
    suite's "fixed_fps" key, adds Godot's --fixed-fps. Windowed suites run uncapped (criterion 9), snapshot excepted."""
    spec = SUITES[suite]
    cmd = [GODOT]
    if spec["headless"]:
        cmd.append("--headless")
    cmd += ["--path", root]
    if VERBOSE or suite == "start":
        cmd.append("--verbose")   # names what leaks at exit; `start` always, so EXIT_LEAK can tell an audio-only leak
    fps = fixed_fps or spec.get("fixed_fps")
    if fps:
        cmd += ["--fixed-fps", str(fps)]
    if spec["script"]:
        if not spec["headless"]:
            cmd += WINDOW
            if suite not in NO_TIME_SCALE:
                cmd += ["--disable-vsync", "--max-fps", "0"]
        cmd += ["-s", spec["script"]]
        if spec.get("args") or sets:
            today = time.strftime("%Y-%m-%d")   # dated shot folders, never a moving "now" (naming review)
            cmd += ["--"] + [x.replace("{date}", today).replace("{scale}", f"x{scale:g}")
                             for x in spec.get("args", [])] + list(sets)
    else:
        cmd += ["--quit-after", "300"]
    return cmd


def deaf_to_sets(suites, sets):
    """Pure: the suites that would drop --set without a word (obstacles item 7's tail: only run_tests.gd applies
    config overrides; start, the windowed suites and the shot runs don't)."""
    return [s for s in suites if sets and not SUITES[s].get("sets")]


def summarise(suite, text, code):
    """Pure: turn one suite's raw output into a summary dict (tested in test_generate.py)."""
    fails, measures, errors, noise, times = [], [], [], 0, {}
    total = None
    completed = False
    audio_leak = suite == "start" and audio_only_exit_leak(text)
    for line in text.splitlines():
        if any(p.search(line) for p in NOISE) or (audio_leak and EXIT_LEAK.search(line)):
            noise += 1
            continue
        s = line.rstrip()
        tm = TIME_LINE.match(s)
        if tm:
            times[tm.group(1)] = int(tm.group(2))
        elif s.startswith("FAIL"):
            fails.append(s[:240])
        elif s.startswith("MEASURE"):
            measures.append(s[:300])
        elif s.startswith(SUITES[suite].get("done", "COMPLETED")):
            completed = True
        elif ERROR.match(s.strip()):
            errors.append(s.strip()[:240])
        m = TOTAL.match(s)
        if m:
            n, kind, failed = int(m.group(1)), m.group(2), int(m.group(3))
            total = {"passed": n if kind == "passed" else n - failed, "failed": failed, "checks": n if kind == "checks" else n + failed}
    if suite == "start":
        ok = code == 0 or (code == 1 and not errors)   # 4.2.1 exits 1 even for an empty project (0.1 report)
        status = "PASS" if ok and not errors else "FAIL"
    elif SUITES[suite].get("shots"):
        status = "PASS" if code == 0 and completed else ("TIMEOUT" if code is None else "FAIL")
    else:
        ok = code == 0 and not fails and total is not None and total["failed"] == 0
        if not SUITES[suite]["headless"]:
            ok = ok and completed
        status = "PASS" if ok else ("TIMEOUT" if code is None else "FAIL")
    return {"suite": suite, "status": status, "exit": code, "total": total, "fails": fails,
            "measures": measures, "errors": errors[:20], "noise_dropped": noise, "completed": completed, "times": times}


def slow_lines(times, x1=(), limit=SLOWEST_N, slow_ms=None):
    """Pure: the report lines for per-test times: the `limit` slowest, then a SLOW line for each test over
    SLOW_TEST_MS (X1 tests are listed but never warn: they run at x1 on purpose)."""
    slow_ms = SLOW_TEST_MS if slow_ms is None else slow_ms
    if not times:
        return []
    top = sorted(times.items(), key=lambda kv: (-kv[1], kv[0]))
    lines = [f"{min(limit, len(top))} slowest: " + ", ".join(f"{t} {ms / 1000:.1f}s" for t, ms in top[:limit])]
    lines += [f"SLOW  {t}  {ms / 1000:.1f} s (over {slow_ms / 1000:.0f} s)" for t, ms in top if ms > slow_ms and t not in x1]
    return lines


def x1_tests(text):
    """Pure: the names in run_tests.gd's X1_TESTS list (comments stripped)."""
    m = re.search(r"^const\s+X1_TESTS[^=]*=\s*\[", text, re.M)
    names = []
    for line in (text[m.end():].splitlines() if m else []):
        code = line.split("#", 1)[0]
        end = code.find("]")
        names += re.findall(r'"(t_\w+)"', code if end < 0 else code[:end])
        if end >= 0:
            break
    return names


def func_bodies(text):
    """Pure: {function: its text} of one GDScript file's top-level functions."""
    out, cur = {}, None
    for line in text.splitlines():
        m = FUNC_LINE.match(line)
        if m:
            cur = m.group(1)
            out[cur] = []
        elif line and not line[0].isspace() and not line.startswith("#"):
            cur = None
        if cur:
            out[cur].append(line)
    return {k: "\n".join(v) for k, v in out.items()}


def shard_pins(texts, x1=()):
    """Pure: the tests that must run in shard 0, from {file name: text} of the unit chain: the X1 tests, every test in
    SHARD0_FILES (shared user:// files) and every test reading journal.csv, directly or through helpers (S1 (b))."""
    bodies, pins = {}, set(x1)
    for name, text in texts.items():
        for fn, body in func_bodies(text).items():
            bodies[fn] = body
            if name in SHARD0_FILES and fn.startswith("t_"):
                pins.add(fn)
    readers = {fn for fn, b in bodies.items() if SHARED_FILE.search(b)}
    grew = True
    while grew:   # a function calling a reader reads it too
        grew = False
        pat = re.compile(r"\b(?:" + "|".join(map(re.escape, sorted(readers))) + r")\s*\(") if readers else None
        for fn, b in bodies.items():
            if pat and fn not in readers and pat.search(b):
                readers.add(fn)
                grew = True
    return pins | {fn for fn in readers if fn.startswith("t_")}


def split_shards(names, n, times=None, pins=frozenset()):
    """Pure: `names` in `n` lists. Pinned tests go to shard 0; the rest go greedily, longest first, to the least loaded
    shard by `times` ({test: ms}; a test with no time counts as the mean), or round robin when there are no times.
    Each list keeps the registered order."""
    n = max(1, int(n))
    order = {t: i for i, t in enumerate(names)}
    pinned = [t for t in names if t in pins]
    rest = [t for t in names if t not in pins]
    shards = [list(pinned)] + [[] for _ in range(n - 1)]
    if not times:
        for i, t in enumerate(rest):
            shards[(i + 1) % n].append(t)
    else:
        known = [times[t] for t in names if t in times]
        mean = sum(known) / len(known) if known else 1
        cost = lambda t: times.get(t, mean)
        load = [sum(cost(t) for t in pinned)] + [0] * (n - 1)
        for t in sorted(rest, key=lambda t: (-cost(t), order[t])):
            i = min(range(n), key=lambda k: (load[k], k))
            shards[i].append(t)
            load[i] += cost(t)
    return [sorted(s, key=order.get) for s in shards]


def plan_shards(names, n, times=None, pins=frozenset(), fixed=()):
    """Pure (G3): the shards and each one's --fixed-fps (None = none). FIXED_FPS_TESTS names leave the `n` balanced
    shards and run as one extra shard at --fixed-fps FIXED_FPS (own APPDATA like the others); no list changes nothing."""
    fixed = set(fixed)
    extra = [t for t in names if t in fixed]
    shards = [s for s in split_shards([t for t in names if t not in fixed], n, times, pins) if s]
    return shards + ([extra] if extra else []), [None] * len(shards) + ([FIXED_FPS] if extra else [])


def only_fixed_fps(picks, fixed):
    """Pure (G3): (fps, note) for an --only/--changed run. Every pick in FIXED_FPS_TESTS → FIXED_FPS; a mix → None and
    one note (still correct: those tests set their own time scale, they only run slower); else (None, None)."""
    hit = [t for t in picks if t in set(fixed)]
    if not picks or not hit:
        return None, None
    if len(hit) == len(picks):
        return FIXED_FPS, None
    return None, (f"NOTE: {len(hit)} of {len(picks)} picked tests are in FIXED_FPS_TESTS ({', '.join(hit)}); running "
                  f"without --fixed-fps {FIXED_FPS} (correct, slower). Run them alone, or with --shards, for speed.")


def shard_env(env, shard, home):
    """Pure: one shard's env: its CB_ONLY list and its own user data folder (Windows `user://` and the cache dir live
    under APPDATA/LOCALAPPDATA; XDG_* on Linux), so dev_config and the recorder cache never clash."""
    return {**(env or {}), "CB_ONLY": ",".join(shard), "APPDATA": home, "LOCALAPPDATA": home,
            "XDG_DATA_HOME": home, "XDG_CACHE_HOME": home}


def merge_shards(runs, header="", skipped=frozenset()):
    """Pure: one unit.log text from the shards' runs [(names, text, exit code)]: every PASS/FAIL/TIME (and UNKNOWN)
    line, then one summary in run_tests.gd's form. No shard's `CB_ONLY: running` line is kept (checkpoint.py and
    goal_agent read that as a partial run). A test a shard never reported is written `FAIL  <name>  TIMEOUT` (or NOT
    RUN), so PASS/FAIL counters still see it (L41). `skipped`: names the run skips on purpose (CB_SKIP_X1)."""
    out = [header] if header else []
    passed = failed = ran = expected = 0
    for i, (names, text, code) in enumerate(runs):
        seen = set()
        for line in text.splitlines():
            s = line.rstrip()
            m = RESULT_LINE.match(s)
            if s.startswith("UNKNOWN "):
                out.append(s)
            elif m:
                out.append(s)
                if m.group(1) != "TIME" and m.group(2) not in seen:
                    seen.add(m.group(2))
                    passed, failed = passed + (m.group(1) == "PASS"), failed + (m.group(1) == "FAIL")
        want = [t for t in names if t not in skipped]
        ran += len(seen)
        expected += len(want)
        why = "TIMEOUT" if code is None else f"NOT RUN (shard {i} exit {code})"
        for t in want:
            if t not in seen:
                out.append(f"FAIL  {t}  {why}")
                failed += 1
    out += [f"---- {passed} passed, {failed} failed", f"RAN {ran} of {expected}"]
    return "\n".join(out) + "\n"


def changed_files(diff_out, untracked_out, prefixes):
    """Pure: {path: untracked} from `git diff --name-only REF` and `git ls-files --others` output, kept to the paths a
    test can depend on (goal_agent.IMPACT_PATHS; no reports, .uid or .import), as change_impact takes them."""
    out = {}
    for text, new in ((diff_out, False), (untracked_out, True)):
        for p in text.splitlines():
            p = p.strip().strip('"')
            if p and p.startswith(tuple(prefixes)) and not p.startswith("game/reports/") \
                    and not p.endswith((".uid", ".import")):
                out[p] = new
    return out


def pick_tests(changes, impact, core):
    """Pure: (test names, "") to run for `changes`, or (None, reason) for the full suite: a CORE_FILES change, or no
    mapped test (change_impact counts only a core file's changed names, so this rule lives here: criterion 4)."""
    hit = sorted(set(changes) & set(core))
    if hit:
        return None, "core file changed: " + ", ".join(hit)
    tests = sorted((impact or {}).get("tests", {}))
    if not tests:
        return None, "no test maps to the changed files" if changes else "no changed files"
    return tests, ""


def changed_picks(ref):
    """(test names or None for the full suite, reason, {windowed suite: reason}) for the files changed since `ref`."""
    import goal_agent   # no import-time side effects (stdout reconfigure, name tables); slow, so only here
    git = lambda *a: subprocess.run(["git", *a], cwd=REPO, capture_output=True, text=True, encoding="utf-8")
    diff = git("diff", "--name-only", ref)
    if diff.returncode:
        raise SystemExit(f"godot_run: git diff {ref} failed: {diff.stderr.strip()}")
    new = git("ls-files", "--others", "--exclude-standard")
    changes = changed_files(diff.stdout, new.stdout, goal_agent.IMPACT_PATHS)
    impact = goal_agent.change_impact(changes) if changes else None
    names, why = pick_tests(changes, impact, goal_agent.CORE_FILES)
    return names, why, (impact or {}).get("suites", {})


def unique_dir(base):
    """`base`, or `base-2`, `base-3` ... when it exists (two runs in one second; S1 (b))."""
    path, k = base, 2
    while os.path.exists(path):
        path, k = f"{base}-{k}", k + 1
    return path


def read_times(root):
    try:
        with open(os.path.join(root, "reports", "_runs", TIMES_FILE), encoding="utf-8") as fh:
            data = json.load(fh)
        return {k: int(v) for k, v in data.items()} if isinstance(data, dict) else {}
    except (OSError, ValueError, TypeError):
        return {}


def write_times(root, times):
    """Lay a full run's per-test times over test-times.json (tests the run skipped keep their last time)."""
    path = os.path.join(root, "reports", "_runs", TIMES_FILE)
    merged = {**read_times(root), **times}
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(dict(sorted(merged.items())), fh, indent=1)


def progress(msg):
    print("godot_run: " + msg, file=sys.stderr, flush=True)


def stream(cmd, timeout, env, step=None):
    """Run cmd, reading its output line by line so the live view can count PASS/FAIL lines as they come (L5);
    return (text, exit code), the code None on a timeout (the process is killed)."""
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8",
                            errors="replace", env=env)
    timed = []
    timer = threading.Timer(timeout, lambda: (timed.append(1), proc.kill()))
    timer.start()
    lines, passed, failed = [], 0, 0
    try:
        for line in proc.stdout:
            lines.append(line)
            s = line.strip()
            if s.startswith(("PASS", "FAIL")) and step:
                passed, failed = passed + s.startswith("PASS"), failed + s.startswith("FAIL")
                name = (s.split()[1:2] or [""])[0]
                step.note(f"{passed} passed" + (f", {failed} failed" if failed else "") + f" · {name}"[:70])
        proc.wait()
    finally:
        timer.cancel()
    return "".join(lines), (None if timed else proc.returncode)


def child_env(suite, env, base=None):
    """Pure: the env one suite's Godot gets: `env` over `base` (os.environ); None keeps os.environ unchanged. A suite in
    NO_TIME_SCALE (snapshot) never gets CB_TIME_SCALE, from the flag or the caller's env."""
    base = os.environ if base is None else base
    if suite in NO_TIME_SCALE and "CB_TIME_SCALE" in {**base, **(env or {})}:
        return {k: v for k, v in {**base, **(env or {})}.items() if k != "CB_TIME_SCALE"}
    return {**base, **env} if env else None


def run_suite(suite, root, logdir, timeout, env=None, log_name=None, sets=(), fixed_fps=None):
    """Run one suite; `env` is merged over os.environ, `log_name` names the log (default: the suite)."""
    full_env = child_env(suite, env)
    cmd = command(suite, root, sets, fixed_fps, float((full_env or os.environ).get("CB_TIME_SCALE") or 1))
    progress(f"{suite} ...")
    started = time.time()
    with live.step(suite + ("" if not log_name or log_name == suite else f" ({log_name})")) as step:
        text, code = stream(cmd, timeout, full_env, step)
        result = summarise(suite, text, code)
        t = result.get("total")
        step.result = result["status"] + (f" ({t['passed']} passed, {t['failed']} failed)" if t else "")
        step.ok = result["status"] == "PASS"
    log = os.path.join(logdir, (log_name or suite) + ".log")
    with open(log, "w", encoding="utf-8") as fh:
        fh.write(" ".join(cmd) + "\n\n" + text)
    secs = int(time.time() - started)
    progress(f"{suite} done in {secs // 60}m{secs % 60:02d}s ({result['status']})")
    result["log"] = os.path.relpath(log, REPO).replace(os.sep, "/")
    return result


def run_sharded(root, logdir, n, env=None, sets=(), timeout=None, fixed_fps=None):
    """criterion 3: the unit suite (or its CB_ONLY list) in `n` Godot processes at once, each with its own user data
    folder; writes shard-<i>.log and one merged unit.log; returns the merged summary."""
    runner = os.path.join(root, "tests", "run_tests.gd")
    full = {**os.environ, **(env or {})}
    only = [t.strip() for t in full.get("CB_ONLY", "").split(",") if t.strip()]
    names = only or test_registry.registered_tests(Path(runner))
    texts = {p.name: p.read_text(encoding="utf-8", errors="replace")
             for p in test_registry.chain_files(Path(runner), Path(root))}
    x1 = x1_tests(texts.get("run_tests.gd", ""))
    shards, fps = plan_shards(names, n, read_times(root), shard_pins(texts, x1), test_registry.fixed_fps_tests(Path(runner)))
    progress(f"unit: {len(names)} tests in {len(shards)} shards ({', '.join(str(len(s)) for s in shards)})"
             + (f", the last at --fixed-fps {fps[-1]}" if fps and fps[-1] else ""))
    started = time.time()

    def one(i):
        home = os.path.join(logdir, f"shard-{i}", "appdata")
        os.makedirs(home, exist_ok=True)
        e = shard_env(env, shards[i], home)
        return run_suite("unit", root, logdir, suite_timeout("unit", root, timeout, e), env=e, log_name=f"shard-{i}",
                         sets=sets, fixed_fps=fps[i] or fixed_fps)
    with concurrent.futures.ThreadPoolExecutor(max_workers=len(shards)) as pool:
        parts = list(pool.map(one, range(len(shards))))
    runs = []
    for i, r in enumerate(parts):
        with open(os.path.join(logdir, f"shard-{i}.log"), encoding="utf-8", errors="replace") as fh:
            runs.append((shards[i], fh.read(), r["exit"]))
    skip = set(x1) if full.get("CB_SKIP_X1") == "1" else set()
    header = f"SHARDS {len(shards)}: merged from " + ", ".join(f"shard-{i}.log" for i in range(len(shards)))
    if only:   # a partial run stays partial for checkpoint.py:33 and goal_agent's newest_unit_log
        header += f"\nCB_ONLY: running {len(names)} test(s) in {len(shards)} shards"
    text = merge_shards(runs, header, skip)
    codes = [r["exit"] for r in parts]
    code = None if None in codes else (0 if all(c == 0 for c in codes) else 1)
    log = os.path.join(logdir, "unit.log")
    with open(log, "w", encoding="utf-8") as fh:
        fh.write(text)
    result = summarise("unit", text, code)
    result["errors"] = [e for r in parts for e in r["errors"]][:20]
    result["noise_dropped"] = sum(r["noise_dropped"] for r in parts)
    result["shards"] = [{"log": r["log"], "status": r["status"], "tests": len(shards[i])} for i, r in enumerate(parts)]
    result["log"] = os.path.relpath(log, REPO).replace(os.sep, "/")
    secs = int(time.time() - started)
    progress(f"unit: {len(shards)} shards done in {secs // 60}m{secs % 60:02d}s wall ({result['status']})")
    return result


def refresh(root, timeout):
    subprocess.run([GODOT, "--headless", "--editor", "--path", root, "--quit-after", "1500"],
                   capture_output=True, timeout=timeout)


CHECK_TIMEOUT = 120
CHECK_ERROR = re.compile(r"Parse Error|SCRIPT ERROR|Failed to load script|Failed parse script")


def check_command(path, root):
    """Pure: the --check-only command for one script; `path` is absolute, repo-relative (game/...) or game-relative."""
    p = Path(path)
    p = p if p.is_absolute() else (Path(root).parent / p if p.parts[:1] == (Path(root).name,) else Path(root) / p)
    rel = os.path.relpath(p, root).replace(os.sep, "/")
    return [GODOT, "--headless", "--path", root, "--check-only", "-s", f"res://{rel}"]


def check_failed(code, text):
    """Pure: a check fails on a non-zero exit or any parse/script error line (the exit code alone is not trusted)."""
    return bool(code) or bool(CHECK_ERROR.search(text or ""))


def check_files(files, root, timeout=CHECK_TIMEOUT):
    """Parse each .gd file; print one CHECK line per file (with up to 6 error lines on a FAIL). 0 when all pass."""
    bad = 0
    for f in files:
        if not f.endswith(".gd"):
            print(f"CHECK SKIP {f} (not a .gd script)")
            continue
        try:
            r = subprocess.run(check_command(f, root), capture_output=True, text=True, encoding="utf-8",
                               errors="replace", timeout=timeout)
            code, text = r.returncode, (r.stdout or "") + (r.stderr or "")
        except subprocess.TimeoutExpired:
            code, text = 1, f"SCRIPT ERROR: --check-only timed out after {timeout} s"
        if check_failed(code, text):
            bad += 1
            errs = [l.strip() for l in text.splitlines() if CHECK_ERROR.search(l) or re.search(r"\bat: |\.gd:\d+", l)]
            print(f"CHECK FAIL {f}" + "".join(f"\n    {l}" for l in (errs or [f"exit {code}"])[:6]))
        else:
            print(f"CHECK PASS {f}")
    print(f"check: {len(files) - bad} of {len(files)} ok")
    return 1 if bad else 0


def render(results, markdown=False, x1=()):
    """`x1`: the X1 test names (listed among the slowest, never a SLOW warning)."""
    lines = []
    if markdown:
        lines += ["| Suite | Result | Passed | Failed | Log |", "|---|---|---|---|---|"]
        for r in results:
            t = r["total"] or {}
            lines.append(f"| {r['suite']} | {r['status']} | {t.get('passed', '-')} | {t.get('failed', '-')} | `{r['log']}` |")
        for r in results:
            for m in r["measures"]:
                lines.append(f"- {r['suite']}: {m}")
            for f in r["fails"]:
                lines.append(f"- {r['suite']}: {f}")
        return "\n".join(lines)
    for r in results:
        t = r["total"]
        counts = f"{t['passed']} passed, {t['failed']} failed" if t else "no total line"
        exit_note = f"godot exit {r['exit']}"
        if r["suite"] == "start":   # errors-only suite: no total line by design; 4.2.1 exits 1 on a clean start
            counts = f"{len(r['errors'])} errors"
            exit_note += " (1 is normal here)" if r["exit"] == 1 else ""
        lines.append(f"{r['status']:7} {r['suite']:9} {counts}  ({exit_note}, {r['noise_dropped']} noise lines dropped)  {r['log']}")
        for f in r["fails"][:15]:
            lines.append("    " + f)
        if len(r["fails"]) > 15:
            lines.append(f"    ... {len(r['fails']) - 15} more FAIL lines in the log")
        for e in r["errors"][:5]:
            lines.append("    " + e)
        for m in r["measures"]:
            lines.append("    " + m)
        for sh in r.get("shards", []):
            lines.append(f"    shard {sh['status']} {sh['tests']} tests  {sh['log']}")
        lines += ["    " + s for s in slow_lines(r.get("times"), x1)]
    return "\n".join(lines)


def unit_test_count(root, env=None):
    """The unit tests a run will start: the CB_ONLY list when one is set, else every `func t_` in tests/test_*.gd."""
    only = ({**os.environ, **(env or {})}).get("CB_ONLY", "")
    if only.strip():
        return len([t for t in only.split(",") if t.strip()])
    tests = os.path.join(root, "tests")
    n = 0
    for name in (os.listdir(tests) if os.path.isdir(tests) else []):
        if name.startswith("test_") and name.endswith(".gd"):
            with open(os.path.join(tests, name), encoding="utf-8", errors="replace") as fh:
                n += len(re.findall(r"^func t_", fh.read(), re.M))
    return n


def suite_timeout(suite, root, given=None, env=None):
    """Seconds one suite may run: `given` (--timeout) when set; for unit, UNIT_BASE_S + UNIT_PER_TEST_S per test,
    at least SUITE_TIMEOUT and at most UNIT_CAP_S; else SUITE_TIMEOUT."""
    if given:
        return given
    if suite != "unit":
        return SUITE_TIMEOUT
    return min(UNIT_CAP_S, max(SUITE_TIMEOUT, UNIT_BASE_S + UNIT_PER_TEST_S * unit_test_count(root, env)))


def suite_env(args):
    """Pure: the CB_* env the CLI flags ask for (None when no flag is given; os.environ then applies as before)."""
    env = {}
    if args.only:
        env["CB_ONLY"] = args.only
    if args.time_scale:
        env["CB_TIME_SCALE"] = str(args.time_scale)
    if args.skip_x1:
        env["CB_SKIP_X1"] = "1"
    return env or None


def main(argv=None):
    if hasattr(sys.stdout, "reconfigure"):   # 0.2 T8.1: French/em-dash test output crashed the cp1252 console print
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("suites", nargs="*")
    ap.add_argument("--root", default=os.path.join(REPO, "game"))
    ap.add_argument("--refresh", action="store_true", help="rebuild the import and class cache first")
    ap.add_argument("--json", help="also write the summary as JSON to this file")
    ap.add_argument("--markdown", action="store_true", help="print a Markdown table for reports")
    ap.add_argument("--timeout", type=int, help="seconds per suite (default: 900; unit follows its test count, "
                                                 "capped at 1800, L41)")
    ap.add_argument("--only", help="comma list of test names to run alone (sets CB_ONLY)")
    ap.add_argument("--time-scale", help="Engine.time_scale for every suite and shot run except snapshot, e.g. 6 "
                                         "(sets CB_TIME_SCALE)")
    ap.add_argument("--shards", type=int, default=1, help="run the unit suite in N Godot processes at once, balanced "
                                                          "by test-times.json, one merged unit.log")
    ap.add_argument("--changed", nargs="?", const="HEAD", metavar="REF",
                    help="run only the unit tests change_impact maps to the files changed since REF (default HEAD)")
    ap.add_argument("--fixed-fps", type=int, metavar="N", help="add Godot's --fixed-fps N to every suite's command")
    ap.add_argument("--skip-x1", action="store_true", help="skip the real-time X1_TESTS (sets CB_SKIP_X1=1)")
    ap.add_argument("--set", action="append", default=[], metavar="KEY=VALUE",
                    help="a config override for the run (e.g. shop_layout=0), passed after `--` as ui_shots.py does; repeatable")
    ap.add_argument("--verbose", action="store_true", help="add Godot's --verbose (names what leaks at exit)")
    args = ap.parse_args(argv)
    if args.suites[:1] == ["check"]:   # trace-analysis item 1: parse only, no suite
        if not args.suites[1:]:
            ap.error("check takes one or more .gd files")
        root = os.path.abspath(args.root)
        if args.refresh:
            refresh(root, args.timeout or SUITE_TIMEOUT)
        return check_files(args.suites[1:], root)
    global VERBOSE
    VERBOSE = args.verbose
    if any("=" not in s or s.startswith("=") for s in args.set):
        ap.error("--set takes KEY=VALUE")
    env = suite_env(args)
    suites = args.suites or (["unit"] if args.set else ["unit", "start"])
    if suites == ["all"]:
        suites = ALL
    bad = [s for s in suites if s not in SUITES]
    if bad:
        ap.error(f"unknown suite(s) {bad}; choose from {ALL} or all")
    deaf = deaf_to_sets(suites, args.set)
    if deaf:
        ap.error(f"--set is not read by {deaf} (only unit applies it); run those without --set")
    if (args.shards > 1 or args.changed) and "unit" not in suites:
        ap.error("--shards and --changed apply to the unit suite; add `unit`")
    if args.changed and args.only:
        ap.error("--changed picks the tests itself; drop --only")
    if args.changed:
        picks, why, touched = changed_picks(args.changed)
        if picks is None:
            print(f"CHANGED runs the full suite: {why}", flush=True)
        else:
            print(f"CHANGED picks {len(picks)} tests: {', '.join(picks)}", flush=True)
            env = {**(env or {}), "CB_ONLY": ",".join(picks)}
        if touched:
            print("CHANGED also reaches the windowed suite(s): " + ", ".join(sorted(touched)), flush=True)
    root = os.path.abspath(args.root)
    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    logdir = unique_dir(os.path.join(root, "reports", "_runs", stamp))
    os.makedirs(logdir, exist_ok=True)
    if args.refresh:   # always alone, before any shard starts
        refresh(root, args.timeout or SUITE_TIMEOUT)
    runner = os.path.join(root, "tests", "run_tests.gd")
    x1 = x1_tests(Path(runner).read_text(encoding="utf-8", errors="replace")) if os.path.isfile(runner) else []
    picked = [t.strip() for t in ({**os.environ, **(env or {})}).get("CB_ONLY", "").split(",") if t.strip()]
    unit_fps, note = (None, None) if args.shards > 1 else only_fixed_fps(picked, test_registry.fixed_fps_tests(Path(runner)))
    if note and args.fixed_fps is None:
        print(note, flush=True)
    results = []
    for s in start_first(suites):   # L53: start first; an unparsable script skips the rest
        if results and parse_broken(results[0]):
            results.append(skipped(s))
            continue
        if s == "unit" and args.shards > 1:
            results.append(run_sharded(root, logdir, args.shards, env, args.set, args.timeout, args.fixed_fps))
        else:
            results.append(run_suite(s, root, logdir, suite_timeout(s, root, args.timeout, env), env=env, sets=args.set,
                                     fixed_fps=args.fixed_fps or (unit_fps if s == "unit" else None)))
        partial = ({**os.environ, **(env or {})}).get("CB_ONLY", "").strip()
        if s == "unit" and not partial and results[-1].get("times"):   # a full run: the shard balance's input
            write_times(root, results[-1]["times"])
    print(render(results, args.markdown, x1))
    if args.json:
        with open(args.json, "w", encoding="utf-8") as fh:
            json.dump(results, fh, indent=2)
    return 0 if all(r["status"] == "PASS" for r in results) else 1


if __name__ == "__main__":
    sys.exit(main())
