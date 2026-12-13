#!/usr/bin/env python3
"""Capture the standard UI moments of the game in one or more worktrees, for side-by-side comparison.

    python -I _tools/ui_shots.py LABEL=WORKTREE [LABEL=WORKTREE ...] [--script game/tests/ui_compare_shots.gd] [--set KEY=VALUE ...]
                                 [--collect DIR] [--timeout 600] [--time-scale 6]

--time-scale X (default 6) is passed to Godot as CB_TIME_SCALE; 1 runs at real speed.

Each WORKTREE is a checkout's root (the folder holding game/). The moment list lives in one place, the
MOMENTS list of game/tests/ui_compare_shots.gd. This tool copies that script (from this repository unless
--script names another) into each worktree, so every version is shot at the same moments. It runs Godot windowed at
720x1280 with `-- LABEL`, then tiles the shots with contact_sheet.py. Shots and shots.json land in
WORKTREE/game/reports/builds/LABEL/ui/ for a version label, or WORKTREE/game/reports/LABEL/ when LABEL holds a slash
(a vote option: votes/<vote-id>/<option>). --collect DIR also copies each label's folder to DIR/LABEL/.

The welcome overlay is off unless `--set show_welcome=true` is given (L54: no moment presses Play).

Designer rule (2026-11-06): the same moments are captured by this script, not by an agent. An agent (Bob) is
only called when a new screen, phase or menu enters the game, to add its entry to MOMENTS.
Standard library only (contact_sheet.py needs Pillow and is run without -I).
"""
import argparse
import json
import os
import shutil
import subprocess
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(TOOLS)
sys.path.insert(0, TOOLS)
from godot_run import GODOT  # noqa: E402
import run_lock  # noqa: E402

REL_SCRIPT = os.path.join("game", "tests", "ui_compare_shots.gd")
# L54: since 0.3 the shipped config opens on the welcome overlay, which nothing in MOMENTS presses, so every shot
# showed the welcome or went missing (0.3.1 C7). Off by default; `--set show_welcome=true` keeps it (a welcome shot).
DEFAULT_SETS = ["show_welcome=false"]


def with_defaults(sets):
    """Pure: the --set list with DEFAULT_SETS added for every key the caller did not set."""
    given = {s.split("=", 1)[0] for s in sets}
    return [d for d in DEFAULT_SETS if d.split("=", 1)[0] not in given] + list(sets)


def out_rel(label):
    """Where LABEL's shots go under game/reports/ (naming review, 2026-11-21): a version label (0.2.1) is that build's
    `builds/0.2.1/ui`; a label with a slash is the path itself (`votes/shop-layout/sheet`). ui_compare_shots.gd
    applies the same rule."""
    return label if "/" in label else f"builds/{label}/ui"


def shoot(label, tree, script, timeout, sets=(), time_scale=6.0, resolution="720x1280"):
    game = os.path.join(tree, "game")
    if not os.path.isfile(os.path.join(game, "project.godot")):
        return f"{label}: no game/project.godot under {tree}"
    dest = os.path.join(tree, REL_SCRIPT)
    if os.path.abspath(dest) != os.path.abspath(script):
        shutil.copyfile(script, dest)
    out = os.path.join(game, "reports", *out_rel(label).split("/"))
    os.makedirs(out, exist_ok=True)
    cmd = [GODOT, "--path", game, "--resolution", resolution, "--position", "0,0",
           "-s", "res://tests/ui_compare_shots.gd", "--", label, *sets]
    print(f"ui_shots: {label} ...", file=sys.stderr, flush=True)
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=timeout,
                              env={**os.environ, "CB_TIME_SCALE": f"{time_scale:g}"})
        log = proc.stdout + proc.stderr
    except subprocess.TimeoutExpired:
        return f"{label}: timed out after {timeout} s"
    with open(os.path.join(out, "ui_shots.log"), "w", encoding="utf-8") as fh:
        fh.write(" ".join(cmd) + "\n\n" + log)
    subprocess.run([sys.executable, os.path.join(TOOLS, "contact_sheet.py"), out, "--match", ".png"],
                   capture_output=True, text=True)
    pngs = sorted(f for f in os.listdir(out) if f.endswith(".png") and not f.startswith("_"))
    missing = []
    meta = os.path.join(out, "shots.json")
    if os.path.isfile(meta):
        data = json.load(open(meta, encoding="utf-8"))
        missing = [k for k, v in data.items() if isinstance(v, str) and v.startswith("missing")]
    errors = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or ln.startswith("ERROR")][:3]
    line = f"{label}: {len(pngs)} shots in {os.path.relpath(out, REPO)}"
    if missing:
        line += f"; missing: {', '.join(missing)}"
    if errors:
        line += "; first errors: " + " | ".join(errors)
    return line


def main(argv=None):
    run_lock.refuse_if_live("ui_shots", REPO)
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("targets", nargs="+", help="LABEL=WORKTREE")
    ap.add_argument("--script", default=os.path.join(REPO, REL_SCRIPT))
    ap.add_argument("--collect")
    ap.add_argument("--timeout", type=int, default=600)
    ap.add_argument("--set", action="append", default=[], metavar="KEY=VALUE",
                    help="a Design Votes option: config key=value, or Node.prop=value / Node.prop*=value (a scene mock); repeatable")
    ap.add_argument("--time-scale", type=float, default=6.0,
                    help="CB_TIME_SCALE for the shot script (default 6; 1 = real speed)")
    ap.add_argument("--resolution", default="720x1280",
                    help="window size WxH for the shot run (default 720x1280; 12/6: a wide or tall window checks the resize layout)")
    a = ap.parse_args(argv)
    if not os.path.isfile(a.script):
        sys.exit(f"ui_shots: no shot script at {a.script}")
    lines = []
    for t in a.targets:
        label, _, tree = t.partition("=")
        if not tree:
            sys.exit(f"ui_shots: expected LABEL=WORKTREE, got {t}")
        lines.append(shoot(label, os.path.abspath(tree), os.path.abspath(a.script), a.timeout, with_defaults(a.set), a.time_scale, a.resolution))
        if a.collect:
            src = os.path.join(tree, "game", "reports", *out_rel(label).split("/"))
            if os.path.isdir(src):
                shutil.copytree(src, os.path.join(a.collect, label), dirs_exist_ok=True)
    print("\n".join(lines))


if __name__ == "__main__":
    main()
