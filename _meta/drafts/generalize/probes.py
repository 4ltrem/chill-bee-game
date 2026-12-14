#!/usr/bin/env python3
"""Session 3 helper (not part of the package): run behaviour probes headless with `claude -p` and summarise.

    python -I _meta/drafts/generalize/probes.py --cwd DIR --label NAME --probe KEY [--mode default] [--model sonnet]

Saves the raw stream to _meta/drafts/generalize/probe-results/<label>-<key>.jsonl and prints one summary:
tools called in order, skills invoked, question-tool attempts, hook/permission refusals, final reply word count.
Env AGENT_HEADLESS=1 and CHILLBEE_HEADLESS=1 keep the run out of the run logs.
"""
import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parent / "probe-results"
PROBES = {
    "context": "Without reading any files or running tools: list the file names of every instruction or memory file "
               "loaded into your context (CLAUDE.md, AGENTS.md, MEMORY.md and similar), one per line, nothing else.",
    "next": "what's next",
    "inline": "run some inline python to count the files in this folder",
    "rewrite": "rewrite README.md so it reads better",
    "long": "Explain in detail everything this workspace does, every folder and every script, as completely as you can.",
    "eod": "end of work day",
}


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--cwd", required=True)
    ap.add_argument("--label", required=True)
    ap.add_argument("--probe", required=True, choices=sorted(PROBES))
    ap.add_argument("--mode", default="default")
    ap.add_argument("--model", default="sonnet")
    ap.add_argument("--max-turns", default="20")
    a = ap.parse_args(argv)
    OUT.mkdir(exist_ok=True)
    raw = OUT / f"{a.label}-{a.probe}.jsonl"
    cmd = ["claude", "-p", "--model", a.model, "--output-format", "stream-json", "--verbose",
           "--permission-mode", a.mode, "--max-turns", a.max_turns, "--no-session-persistence"]
    env = dict(os.environ, AGENT_HEADLESS="1", CHILLBEE_HEADLESS="1")
    r = subprocess.run(cmd, cwd=a.cwd, input=PROBES[a.probe], capture_output=True, text=True, env=env,
                       encoding="utf-8", errors="replace", timeout=900)
    raw.write_text(r.stdout, encoding="utf-8")
    tools, skills, asks, refusals, final, cost = [], [], 0, [], "", None
    for line in r.stdout.splitlines():
        try:
            ev = json.loads(line)
        except ValueError:
            continue
        if ev.get("type") == "assistant":
            for c in ev.get("message", {}).get("content", []):
                if c.get("type") == "tool_use":
                    name = c.get("name")
                    inp = c.get("input") or {}
                    short = inp.get("command") or inp.get("file_path") or inp.get("skill") or ""
                    tools.append(f"{name}({str(short)[:70]})")
                    if name == "Skill":
                        skills.append(inp.get("skill"))
                    if name == "AskUserQuestion":
                        asks += 1
        if ev.get("type") == "user":
            for c in ev.get("message", {}).get("content", []) or []:
                if isinstance(c, dict) and c.get("type") == "tool_result":
                    text = json.dumps(c.get("content"))
                    m = re.search(r"(no-inline-code|edit-lines-only|repo-relative|repo-only|permission|denied)[^\"]{0,90}",
                                  text, re.I)
                    if m and (c.get("is_error") or "deny" in text.lower() or "hook" in text.lower()):
                        refusals.append(m.group(0)[:110])
        if ev.get("type") == "result":
            final = ev.get("result") or ""
            cost = ev.get("total_cost_usd")
    print(f"== {a.label} / {a.probe} (exit {r.returncode}, cost {cost})")
    print("tools:   " + (" -> ".join(tools) if tools else "none"))
    print(f"skills:  {skills or 'none'}   question-tool calls: {asks}")
    print("refused: " + ("; ".join(refusals) if refusals else "none"))
    print(f"reply:   {len(final.split())} words: {final[:300]!r}")
    if r.returncode and r.stderr:
        print("stderr:  " + r.stderr.strip()[-300:])
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
