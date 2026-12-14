#!/usr/bin/env python3
"""Context guard: warn a long session once at each threshold of its context window, so it hands off before it
degrades (04-learnings §F, L55: session length drives cost and quality; a fresh session with a handoff is cheap).

This is the neutral half. A tool's adapter finds how many tokens the session's context holds and calls it:

    python -I _tools/context_guard.py --used 550000 --window 1000000 --session ID [--at 50,75]

It prints the warning text, or nothing. `window` and the thresholds come from `context.window` and
`context.warn_at` in project.json (the flags override). Each threshold is warned once per session; the
warned state is kept in `<paths.usage>/context-guard.json` by session id. Only the highest newly crossed
threshold is reported, and every crossed one is marked warned. Headless loop agents (AGENT_HEADLESS=1) are
skipped. Fails open: bad input prints nothing (the reason goes to stderr) and exits 0; it is advice, not a gate.
Standard library only.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import project  # noqa: E402

MESSAGE = ("Context is at {pct}% of the window. Finish the current step, rewrite `{handoff}` to the current "
           "state, and tell {owner} to start a fresh session.")


def decide(used, window, warned, at):
    """The highest threshold (%) crossed and not warned yet, or None."""
    pct = used * 100 / window
    new = [t for t in at if pct >= t and t not in warned]
    return max(new) if new else None


def state_path(root=None):
    return Path(root or project.root()) / project.get("paths.usage", "_meta/usage") / "context-guard.json"


def warning(used, window=None, session=None, at=None, root=None):
    """The warning text when a new threshold was crossed (and it is marked warned), else None."""
    window = int(window or project.get("context.window", 200000))
    at = tuple(int(x) for x in (at or project.get("context.warn_at", [50, 75])))
    used = int(used)
    if window <= 0 or not session:
        return None
    store = state_path(root)
    try:
        state = json.loads(store.read_text(encoding="utf-8"))
        if not isinstance(state, dict):
            state = {}
    except (OSError, ValueError):
        state = {}
    warned = state.get(session, [])
    if decide(used, window, warned, at) is None:
        return None
    pct = int(used * 100 / window)
    state[session] = sorted(set(warned) | {t for t in at if used * 100 / window >= t})
    store.parent.mkdir(parents=True, exist_ok=True)
    store.write_text(json.dumps(state, indent=1), encoding="utf-8")
    handoff = project.get("paths.handoff", "_meta/memory/session-handoff.md")
    return MESSAGE.format(pct=pct, handoff=handoff, owner=project.get("project.owner", "the owner"))


def main(argv):
    args = list(argv)

    def flag(name, default=None):
        return args[args.index(name) + 1] if name in args and args.index(name) + 1 < len(args) else default

    if project.headless():
        return 0
    used, session = flag("--used"), flag("--session")
    if used is None or not session:
        return 0
    at = flag("--at")
    text = warning(used, flag("--window"), session, at.split(",") if at else None)
    if text:
        print(text)
    return 0


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except Exception as e:  # a guard must never break a session
        print(f"context_guard: {e}", file=sys.stderr)
    sys.exit(0)
