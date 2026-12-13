#!/usr/bin/env python3
"""The goal-run lock: one place for its path, its stale age and the refusal the runners share.

goal_agent.py writes `_meta/usage/goal-run.lock` for a build run and removes it at the end. While it is live
(younger than 12 hours) the run owns game/: guard_shell.py rule 6 blocks the main session's edits, checkpoint.py
refuses, and godot_run.py, mutate.py, build.py and ui_shots.py call refuse_if_live(). The run's own children set
CHILLBEE_HEADLESS=1 and are not bound. Standard library only.
"""
import os
import sys
import time

LOCK = "_meta/usage/goal-run.lock"
STALE = 12 * 3600


def lock_live(root):
    """True when root's lock file exists and is younger than STALE."""
    path = os.path.join(str(root), LOCK)
    try:
        return time.time() - os.path.getmtime(path) < STALE
    except OSError:
        return False


def refuse_if_live(tool, root):
    """Print a refusal and exit 1 when a goal run owns game/, unless this is one of the run's own children."""
    if os.environ.get("CHILLBEE_HEADLESS") == "1" or not lock_live(root):
        return
    print(f"{tool}: a goal run owns game/ ({LOCK} is live): one long run at a time, so this refuses. "
          "Runs between goal-run stops are not blocked, because the run has exited and the lock is gone.")
    sys.exit(1)
