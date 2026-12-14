#!/usr/bin/env python3
"""Check that the critic still catches known errors: run it once on each known-bad fixture. Costs real tokens.

    python -I _tools/critic_check.py

The critic is the last automated check in the generate loop, so nothing downstream measures it (04-learnings A: a
check that never failed proves nothing). Each fixture is a draft with errors the critic must find. The script shows
the critic the draft exactly as generate.py does in round 1, then checks that the verdict is FAIL and that every
expected error appears in a blocking (non-minor) finding row, the critic's or the check script's (which runs before
the critic in a real run). Run it before and after any change to the critic's model or rules. Exit code 0 means
every fixture was caught. Each call is logged when the run log is present. Standard library only.

Fixtures come from project.json `critic_check.fixtures`, a list of
  {"name": "bad-draft", "draft": "_tools/fixtures/bad-draft.md", "request": "what the draft was asked to be",
   "expect": {"false claim about X": "regex one blocking row must match", "...": "..."}}
With none configured the script says so and exits 2. The critic's full reply is kept next to each fixture as
`<fixture>.last-verdict.md` (overwritten each run): when it misses something, that is the evidence of why.
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import generate as g  # noqa: E402
import project  # noqa: E402

FIXTURES = project.get("critic_check.fixtures", [])


def check(fixture):
    """Run the critic on one fixture; return (passed, report lines, usage)."""
    draft = (g.ROOT / fixture["draft"]).read_text(encoding="utf-8").strip()
    prompt = (f"Draft loop, round 1.\n\nRequest:\n{fixture['request']}\n\nThe full draft of "
              f"`{fixture['draft']}`:\n\n~~~~markdown\n{draft}\n~~~~\n\n"
              + (f"{q}\n\n" if (q := g.source_cache.for_draft(draft, g.ROOT)) else "") +
              f"Reply with only your `### Critic, round 1` block.")
    reply, usage = g.run_agent(g.CRITIC, prompt)
    g.keep_transcript(usage, g.ROOT / g.RUNS / f"{g.datetime.date.today()}-critic-check", f"critic-{fixture['name']}")
    saved = g.ROOT / fixture["draft"].replace(".md", ".last-verdict.md")
    saved.write_text(f"<!-- critic_check.py, {g.datetime.date.today()}; overwritten each run -->\n\n{reply}\n",
                     encoding="utf-8", newline="\n")
    block = g.critic_block(reply, 1)
    if block is None:
        return False, ["no verdict block in the critic's reply"], usage
    rows = g.fail_rows(block)
    report = [f"verdict: {g.verdict_of(block)} ({len(rows)} blocking finding(s))"]
    passed = g.verdict_of(block) == "FAIL"
    source = g.ROOT / project.get("project.source_of_truth", "SPEC.md")
    checker = g.check_module()
    if checker is not None and source.is_file():  # in a run the script goes first, so its rows count as caught too
        _, script = checker.check(draft, source.read_text(encoding="utf-8"))
        rows += g.fail_rows(script)
        report.append(f"script check: {len(g.fail_rows(script))} blocking row(s)")
    for error, pattern in fixture["expect"].items():
        found = any(re.search(pattern, r, re.I) for r in rows)
        report.append(f"{'caught ' if found else 'MISSED '} {error}")
        passed = passed and found
    return passed, report, usage


def main():
    if not FIXTURES:
        print("critic_check: no fixtures; add `critic_check.fixtures` to _tools/project.json (see this file's docstring)")
        sys.exit(2)
    results = []
    for fixture in FIXTURES:
        print(f"{fixture['name']}: critic checking...", flush=True)
        try:
            passed, report, usage = check(fixture)
        except g.AgentError as e:
            sys.exit(f"{fixture['name']}: {e}")
        g.log_runs(f"critic check {fixture['name']}", [(g.CRITIC, 1, usage)])
        print("\n".join(f"  {line}" for line in report))
        print(f"  full verdict: {fixture['draft'].replace('.md', '.last-verdict.md')}")
        tokens = usage.get("tokens")
        print(f"  {'PASS' if passed else 'FAIL'} ({f'{tokens:,} tokens' if tokens is not None else 'tokens unknown'})")
        results.append(passed)
    sys.exit(0 if all(results) else 1)


if __name__ == "__main__":
    main()
