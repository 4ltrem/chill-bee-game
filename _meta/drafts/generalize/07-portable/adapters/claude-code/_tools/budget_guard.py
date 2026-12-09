#!/usr/bin/env python3
"""PreToolUse hook on the subagent and workflow tools: stop new agent launches before the plan's usage limit
is hit (04-learnings §C, C1: unbounded spend hits the hard quota mid-run; guard by each role's average cost
against the short window and the week's pace).

Reads the newest plan-usage reading the status line saved (`<paths.usage>/readings.jsonl`, written by
statusline.py) and, for a reading less than `budget.max_age_minutes` (60) old, the role being launched:
  - 5-hour usage + that role's average logged cost (average_costs(): from the run log, `budget.costs` for roles
    with no logged run) > the 5-hour cap: deny, so a cheap role still runs late in the window while an
    expensive one stops early;
  - weekly >= the week cap: deny every agent;
  - a heavy role (cost >= `budget.heavy_at`) while weekly usage is more than the slack points ahead of an even
    pace through the week: deny, so the week lasts until its reset (needs the week's reset time: the reading's
    `week_resets`, else `budget.week_reset`; with neither, the pace check is skipped);
  - 5-hour usage >= the warn level: allow, and say how close the limit is.
A denial tells the orchestrator to wait for the reset or ask the owner.
All numbers come from project.json `budget` (caps.five_hour 95, caps.warn 65, caps.week 95, caps.week_slack 10,
max_age_minutes 60, heavy_at 10, unknown_cost 25, week_reset "", costs {role: %}, role_map {agent type: role});
the environment overrides BUDGET_GUARD_CAP, BUDGET_GUARD_WARN, BUDGET_GUARD_WEEK_CAP, BUDGET_GUARD_WEEK_SLACK,
BUDGET_GUARD_WEEK_RESET still apply.

Owner override: `python -I _tools/budget_guard.py --allow-for 60` writes `<paths.usage>/override.json`, which lets
launches through for that many minutes (every check off).
Pace only: `--pace off` writes `<paths.usage>/pace.json` and turns off just the pace check (the caps stay);
`--pace on` restores the default slack, `--pace N` sets it. `--costs` prints the per-role cost table.
Fails open: no reading, a reading older than the max age, an unreadable input or any error allows the launch.
Plan data comes only from Claude Code's status line, so this guard is Claude-adapter only. Standard library only.
"""
import csv
import datetime
import json
import math
import os
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent.parent.parent / "core" / "_tools")]  # the second exists only in the package
import project  # noqa: E402

WEEK = datetime.timedelta(days=7)
# Starting per-role 5-hour cost in %, used until the run log has runs for a role; budget.costs overrides it.
COST = {"qa-verifier": 30, "maker": 20, "general-purpose": 10, "researcher": 3, "critic": 3, "doc-auditor": 2,
        "hiring-manager": 2, "compliance-critic": 5, "script-runner": 3, "Explore": 3, "web-fetch": 2,
        "workflow": 40}   # workflow = several agents


def usage_dir():
    return project.root() / project.get("paths.usage", "_meta/usage")


def cfg(key, default):
    return project.get("budget." + key, default)


def base_costs():
    costs = dict(COST)
    costs.update(cfg("costs", {}) or {})
    return costs


def role_of(agent):
    return (cfg("role_map", {}) or {}).get(agent, agent)


def average_costs(path=None):
    """Average 5-hour cost (five_hour_after - five_hour_before, rounded up) per role, from the logged runs.
    The role is the parenthesised part of the `agent` column ("Name (role)") or the whole column; a run whose
    window reset mid-run (after < before) is skipped. Roles with no logged run keep the configured cost."""
    path = path or project.path("paths.runlog_csv")
    sums = {}
    try:
        with open(path, encoding="utf-8", newline="") as fh:
            for row in csv.DictReader(fh):
                name = (row.get("agent") or "").strip()
                if not name:
                    continue
                kind = name[name.rindex("(") + 1:].rstrip(") ") if "(" in name else name
                try:
                    delta = float(row["five_hour_after"]) - float(row["five_hour_before"])
                except (KeyError, TypeError, ValueError):
                    continue
                if delta < 0:
                    continue
                total, n = sums.get(kind, (0.0, 0))
                sums[kind] = (total + delta, n + 1)
    except OSError:
        return base_costs()
    costs = base_costs()
    costs.update({k: math.ceil(t / n) for k, (t, n) in sums.items()})
    return costs


def now():
    return datetime.datetime.now(datetime.timezone.utc)


def parse_ts(text):
    return datetime.datetime.fromisoformat(text.replace("Z", "+00:00"))


def latest(path=None):
    """Newest reading with a 5-hour figure, or None."""
    path = path or usage_dir() / "readings.jsonl"
    best = None
    try:
        with open(path, encoding="utf-8") as fh:
            for line in fh:
                try:
                    r = json.loads(line)
                except ValueError:
                    continue
                if isinstance(r, dict) and r.get("five_hour") is not None:
                    best = r
    except OSError:
        return None
    return best


def week_slack(path=None, default=None):
    """The pace slack: pace.json's value (None = pace check off), else BUDGET_GUARD_WEEK_SLACK, else the config."""
    path = path or usage_dir() / "pace.json"
    default = cfg("caps", {}).get("week_slack", 10) if default is None else default
    try:
        with open(path, encoding="utf-8") as fh:
            value = json.load(fh)["slack"]
        return None if value is None else int(value)
    except (OSError, ValueError, KeyError, TypeError):
        return int(os.environ.get("BUDGET_GUARD_WEEK_SLACK", default))


def overridden(path=None):
    try:
        with open(path or usage_dir() / "override.json", encoding="utf-8") as fh:
            return parse_ts(json.load(fh)["until"]) > now()
    except (OSError, ValueError, KeyError):
        return False


def week_pace(at, reset):
    """Percent of the week elapsed at `at`, for a week ending at `reset` (any past or future reset, rolled by 7 days)."""
    while reset <= at:
        reset += WEEK
    while reset - WEEK > at:
        reset -= WEEK
    return 100.0 * (at - (reset - WEEK)) / WEEK


def decide(reading, agent, at=None, cap=95, warn=65, week_cap=95, slack=10, reset=None, costs=None,
           max_age=60, heavy_at=10, unknown=25):
    """Pure: ('deny'|'warn'|'allow', message) for one reading and the role launched.
    `costs`: per-role 5-hour cost (main passes average_costs()); the configured table when not given."""
    at = at or now()
    if not reading:
        return "allow", ""
    age = at - parse_ts(reading["ts"])
    if age > datetime.timedelta(minutes=max_age):
        return "allow", ""
    five, week = reading.get("five_hour") or 0, reading.get("seven_day") or 0
    cost = (costs or base_costs()).get(agent, unknown)
    reset_text = reading.get("week_resets") or reset
    pace = week_pace(at, parse_ts(reset_text)) if reset_text else None
    mins = int(age.total_seconds() // 60)
    tail = (f" (reading {mins} min old). Don't start it: wait for the reset, or ask {project.get('project.owner', 'the owner')} "
            f"to run `python -I _tools/budget_guard.py --allow-for 60`.")
    if five + cost > cap:
        return "deny", (f"Budget guard: 5-hour usage is {five}% and a {agent or 'agent'} run costs {cost}% on average, "
                        f"over the {cap}% cap" + tail)
    if week >= week_cap:
        return "deny", f"Budget guard: weekly usage is {week}% (cap {week_cap}%)" + tail
    if slack is not None and pace is not None and cost >= heavy_at and week > pace + slack:
        return "deny", (f"Budget guard: weekly usage is {week}% with {pace:.0f}% of the week gone, more than {slack} "
                        f"points ahead of pace, so heavy agents ({agent or 'agent'}) wait" + tail)
    if five >= warn:
        pace_text = f" ({pace:.0f}% of the week gone)" if pace is not None else ""
        return "warn", (f"Budget guard: 5-hour usage is {five}%, week {week}%{pace_text}. "
                        f"Keep this run small, or tell {project.get('project.owner', 'the owner')} before launching more agents.")
    return "allow", ""


def main(argv=None, stdin_text=None):
    argv = sys.argv[1:] if argv is None else argv
    udir = usage_dir()
    if argv[:1] == ["--allow-for"]:
        minutes = int(argv[1]) if len(argv) > 1 else 60
        udir.mkdir(parents=True, exist_ok=True)
        (udir / "override.json").write_text(
            json.dumps({"until": (now() + datetime.timedelta(minutes=minutes)).isoformat()}), encoding="utf-8")
        print(f"budget_guard: agent launches allowed for {minutes} minutes")
        return 0
    if argv[:1] == ["--pace"]:
        arg = argv[1] if len(argv) > 1 else "on"
        pace = udir / "pace.json"
        if arg == "on":
            if pace.exists():
                pace.unlink()
            print(f"budget_guard: pace check on (slack {week_slack()})")
            return 0
        udir.mkdir(parents=True, exist_ok=True)
        pace.write_text(json.dumps({"slack": None if arg == "off" else int(arg)}), encoding="utf-8")
        print(f"budget_guard: pace check {'off (caps stay on)' if arg == 'off' else f'slack {int(arg)}'}")
        return 0
    if argv[:1] == ["--costs"]:
        for kind, cost in sorted(average_costs().items(), key=lambda kv: -kv[1]):
            print(f"{kind:26} {cost}%")
        return 0
    try:
        event = json.loads(stdin_text if stdin_text is not None else sys.stdin.read() or "{}")
    except (OSError, ValueError):
        event = {}
    if overridden():
        return 0
    tool = event.get("tool_name", "")
    agent = "workflow" if tool == "Workflow" else role_of((event.get("tool_input") or {}).get("subagent_type")
                                                         or "general-purpose")
    env = os.environ.get
    caps = cfg("caps", {}) or {}
    verdict, msg = decide(latest(), agent, cap=int(env("BUDGET_GUARD_CAP", caps.get("five_hour", 95))),
                          warn=int(env("BUDGET_GUARD_WARN", caps.get("warn", 65))),
                          week_cap=int(env("BUDGET_GUARD_WEEK_CAP", caps.get("week", 95))), slack=week_slack(),
                          reset=env("BUDGET_GUARD_WEEK_RESET") or cfg("week_reset", "") or None,
                          costs=average_costs(), max_age=int(cfg("max_age_minutes", 60)),
                          heavy_at=int(cfg("heavy_at", 10)), unknown=int(cfg("unknown_cost", 25)))
    if verdict == "deny":
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny",
                                                 "permissionDecisionReason": msg},
                          "systemMessage": msg}))
    elif verdict == "warn":
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "additionalContext": msg},
                          "systemMessage": msg}))
    return 0


if __name__ == "__main__":
    try:
        main()
    except Exception as e:  # a guard must never break a session
        print(f"budget_guard: {type(e).__name__}: {e}; allowed", file=sys.stderr)
    sys.exit(0)
