#!/usr/bin/env python3
"""Warn the main session when its context window fills up: once at each threshold (default 50% and 75%).

    python -I _tools/context_guard.py --used TOKENS --key SESSION        neutral call; prints the warning or nothing
    python -I _tools/context_guard.py --tool claude-code --transcript PATH [--key SESSION]

Ported from the original workspace's PostToolUse/UserPromptSubmit hook. The decision is tool-neutral; how full
the context is comes from the caller (--used) or from transcripts.py for tools with a parser. hook_shim.py calls
`warning()` on post-action and prompt events. Window and thresholds: project.json "context". What was warned is
kept in <paths.usage>/context-guard.json by session key. Only the highest newly crossed threshold is reported;
every crossed one is marked warned. Subagents and headless runs (guard.headless_env) are skipped by the shim.
Why: session length, not model tier, drives cost (04-learnings F3). A hook must never break the session, so
any failure prints to stderr and exits 0. Standard library only.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import project  # noqa: E402
import transcripts  # noqa: E402

MESSAGE = ("Context is at {pct}% of the window. Finish the current step, rewrite `{handoff}` to the current state, "
           "and tell the owner to start a fresh session.")


def decide(used, window, warned, at):
    """The highest threshold (%) crossed and not warned yet, or None."""
    pct = used * 100 / window
    new = [t for t in at if pct >= t and t not in warned]
    return max(new) if new else None


def warning(used, key, root=None, cfg=None):
    """The warning text for this reading (and remember it), or None."""
    if used is None or not key:
        return None
    window = project.get("context.window", 200000, cfg)
    at = tuple(project.get("context.warn_at", [50, 75], cfg))
    store = Path(root or project.ROOT) / project.get("paths.usage", "_meta/usage", cfg) / "context-guard.json"
    try:
        state = json.loads(store.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        state = {}
    warned = state.get(key, [])
    hit = decide(used, window, warned, at)
    if hit is None:
        return None
    pct = int(used * 100 / window)
    state[key] = sorted(set(warned) | {t for t in at if used * 100 / window >= t})
    store.parent.mkdir(parents=True, exist_ok=True)
    store.write_text(json.dumps(state, indent=1), encoding="utf-8")
    return MESSAGE.format(pct=pct, handoff=project.get("session.handoff", "_meta/memory/session-handoff.md", cfg))


def main(argv):
    def flag(name, default=None):
        return argv[argv.index(name) + 1] if name in argv else default
    used = flag("--used")
    if used is None and flag("--transcript"):
        used = transcripts.context_used(flag("--tool", "claude-code"), flag("--transcript"))
        key = flag("--key") or Path(flag("--transcript")).stem
    else:
        key = flag("--key")
    text = warning(int(used) if used is not None else None, key)
    if text:
        print(text)
    return 0


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except Exception as e:  # a hook must never break the session
        print(f"context_guard: {e}", file=sys.stderr)
    sys.exit(0)
