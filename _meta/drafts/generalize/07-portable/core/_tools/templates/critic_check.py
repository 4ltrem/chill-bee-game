#!/usr/bin/env python3
"""TEMPLATE: prove the critic still catches what it should: run it on known-bad fixtures, exit 0 only if every
planted error is caught.

    python -I _tools/templates/critic_check.py           (starts a real agent through runner.py: costs tokens)

Why: a critic that drifts to PASS everything looks healthy in every run (04-learnings, theme A). Kept from the
original: one fixture per file under _tools/fixtures/, each with a list of planted errors the verdict must name.
Emptied: the fixtures (they were domain content). Add FIXTURES once your critic has real checks.
Standard library only.
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import generate as g  # noqa: E402

FIXTURES = {}   # {"fixtures/bad-intro.md": ["regex the verdict must match for planted error 1", ...]}


def check(fixture, expected):
    text = (g.ROOT / "_tools" / fixture).read_text(encoding="utf-8")
    reply, usage = g.run_agent(g.CRITIC, f"Judge this draft.\n\n{text}", tools="read,search")
    missed = [e for e in expected if not re.search(e, reply, re.I)]
    ok = reply.lstrip().upper().startswith("VERDICT: FAIL") and not missed
    return ok, missed, usage.get("tokens", 0)


def main():
    if not FIXTURES:
        print("critic_check: template not filled (FIXTURES empty); nothing run")
        return 0
    bad = 0
    for fixture, expected in FIXTURES.items():
        ok, missed, tokens = check(fixture, expected)
        print(f"{'ok  ' if ok else 'FAIL'} {fixture} ({tokens:,} tokens)" + (f": missed {missed}" if missed else ""))
        bad += not ok
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
