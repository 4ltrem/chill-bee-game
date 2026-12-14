#!/usr/bin/env python3
"""Generate one draft with a maker agent, check it with a critic agent, revise until it passes.

    python -I _tools/generate.py SLUG --type TYPE --request "TEXT" [--max-rounds 3] [--max-tokens N]
    python -I _tools/generate.py SLUG --revise [--request "OWNER NOTES"] [--max-rounds 3] [--max-tokens N]

Public names other loop scripts import as `generate as g` (keep them; tests replace `g.run_agent` with a fake):
  ROOT, WRITER, CRITIC, RESEARCHER, NAMES, TYPES, LOG_TABLE, RUNS, ASKS_FOR_SOURCE, BOARD_LINE,
  AgentError, Transient, TRANSIENT, run_agent, stream_agent, live, LIVE_FILE, set_live_tag, live_update,
  projects_dir, keep_transcript, append, board_start, waiting, resumed, run_dir, calls_file, finish_board,
  critic_block, verdict_of, verdict, fail_rows, cap_stop, set_front, get_front, model_of, briefs, next_brief,
  research, now_iso, log_runs, fmt, finish, main, plus the modules prose_check (also as voice_check) and
  source_cache.

Each round: the maker writes or revises `<shelf>/SLUG.md` from the source-of-truth document, the check script
(`generate.check_script`, default prose_check.py) checks the measurable rules (a FAIL goes straight back to the maker
with no critic call: 04-learnings C3), and the critic checks it. The critic sees the whole draft on its first look in
a run, then its last verdict and a diff since the draft it judged. Its prompt also carries the researcher's checked
quotes for every URL the draft cites (source_cache.py), so it does not re-fetch them. A PASS stops the loop with
`status: draft` (awaiting the owner); a FAIL after the last round saves the draft with `status: needs-review`.
Agents start through agent_runner.py (the tool is a `project.json` setting). Standard library only.

The blackboard (<shelf>/_runs/SLUG/run-N/blackboard.md, format in _templates/blackboard.md) is the run's shared
record: the request, a link to the round-1 draft (saved as round-1.md beside it), a diff against the previous round
after that, every verdict, and one Result. The script is its controller: it hands each agent only the slice it needs
in the prompt (maker: the open FAIL rows; critic: the draft or the diff, plus its previous verdict) and appends what
they return. No agent opens the blackboard, so nothing on it is re-read turn after turn (04-learnings B5).

Research: for the types in `generate.research_types` (unless --no-research) the researcher first writes a brief to
`<research_dir>/SLUG.md` (on --revise, verifying the draft's existing claims) and the maker cites only from briefs.
In later rounds, FAIL rows asking for a better source go to the researcher first, as a new brief SLUG-2.md, -3, ...

--revise starts a new run (run-2/, run-3/, ...) on the existing draft instead of a blank one. A failed run's folder
stays as history (`result: failed`); the next run takes the next number. With owner notes, the maker first edits the
draft for them; without, the critic checks the draft as it stands, and the maker is called only if it fails. The
maker edits flagged lines only.

--max-tokens (default 500,000) is checked after each FAIL: once the run has used that many, no new round starts and
the draft is saved as needs-review; the Result and the console then list the last verdict's open FAIL rows, each with
its owner, and the --revise command to resume (04-learnings C1: unbounded spend). Every agent call is appended to the
`generate.log_table` table of the run log when `runlog` is present, with both token measures when the tool reports
them: total processed and final context. With `agent_runner.transcripts` set, each call's transcript is moved out of
the tool's own folder into `<runs_dir>/<date>-<slug>-<run>/` (gitignored), so runs keep a full record. If an agent
call fails, the blackboard is marked `result: failed` and a fresh run may replace it.

Settings (project.json `generate`): roles {writer, critic, researcher} (role ids), names, types, research_types,
shelf, research_dir, runs_dir, check_script, log_table, phase, facts_check, index_cmd. Tests: python -I _tools/test_loops.py
"""
import argparse
import datetime
import difflib
import importlib
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import agent_runner  # noqa: E402
import project  # noqa: E402
import prose_check  # noqa: E402
import source_cache  # noqa: E402

voice_check = prose_check  # the old name, for scripts that still say g.voice_check
try:  # the next modules are optional: without them a loop still runs, it just logs and shows less
    import live  # noqa: E402
except Exception:
    live = None
try:
    import runlog  # noqa: E402
except Exception:
    runlog = None
try:
    from log_subagent import measure  # noqa: E402
except Exception:
    measure = None

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

ROOT = project.ROOT
AgentError, Transient, TRANSIENT = agent_runner.AgentError, agent_runner.Transient, agent_runner.TRANSIENT
WRITER = project.get("generate.roles.writer", "maker")
CRITIC = project.get("generate.roles.critic", "critic")
RESEARCHER = project.get("generate.roles.researcher", "researcher")
NAMES = {role: project.get(f"generate.names.{role}", role.replace("-", " ").title()) for role in (WRITER, CRITIC, RESEARCHER)}
TYPES = tuple(project.get("generate.types", ["doc"]))
LOG_TABLE = project.get("generate.log_table", "Generated drafts")
RUNS = Path(project.get("paths.sessions", "_meta/sessions")) / "runs"
ASKS_FOR_SOURCE = re.compile(r"\bsource|\bcite|citation|\bURL", re.I)

LIVE_FILE = getattr(live, "FILE", None)   # local (gitignored); a status line or watcher shows what runs now


def set_live_tag(tag):
    """What the running loop is on, e.g. "goal 1.2 - C5"; child scripts inherit it. Never fails a run."""
    try:
        live.set_tag(tag)
    except Exception:
        pass


def live_update(key, entry=None, path=None):
    """Add (entry) or remove (None) one running agent in the live file. Never fails a run."""
    try:
        live.update(key, entry, path)
    except Exception:
        pass


def run_agent(agent, prompt, tools=None, max_turns=None, cwd=None, timeout=None):
    """Run one agent headless with the prompt; return (reply text, usage summary). The one function loops call and
    tests replace. tools: the tool allow-list (None = agent_runner's default); max_turns: a turn cap (04-learnings C2:
    one fix round ran 36 turns and 777k tokens). Delegates to agent_runner.run."""
    return agent_runner.run(agent, prompt, tools=tools, max_turns=max_turns, cwd=cwd or ROOT, timeout=timeout)


def stream_agent(cmd, prompt, name, key):
    """Run a stream-json CLI call, return (exit code, the final `result` object or None, stderr). Kept for loops that
    build their own command; new code calls run_agent."""
    on_line = None
    if live is not None and hasattr(live, "tool_line"):
        def on_line(raw):
            msg = json.loads(raw)
            if msg.get("type") == "assistant":
                calls = live.tool_line(msg)
                if calls:
                    live.event("tool", name, calls)
                    live.note(key, calls, every=0)
    env = {**os.environ, "AGENT_HEADLESS": "1"}
    code, lines, err, _ = agent_runner.spawn(cmd, prompt, ROOT, env, None, on_line)
    return code, agent_runner.parse_claude(lines), err


def projects_dir():
    """The tool's transcript folder for this workspace (`agent_runner.transcripts`), or None when unset."""
    tpl = project.get("agent_runner.transcripts")
    if not tpl:
        return None
    folder = tpl.replace("\\", "/").rsplit("/", 1)[0]
    if folder.endswith("{cwd_slug}"):
        base = Path(os.path.expanduser(folder[:-len("{cwd_slug}")].rstrip("/")))
        name = re.sub(r"[:\\/]", "-", str(ROOT)).lower()
        found = [d for d in base.iterdir() if d.is_dir() and d.name.lower() == name] if base.is_dir() else []
        return found[0] if found else None
    d = Path(os.path.expanduser(folder))
    return d if d.is_dir() else None


def keep_transcript(usage, dest, name):
    """Move a call's transcript into dest/name.jsonl and record its final context in usage (a no-op for a tool that
    keeps none)."""
    sid, src_dir = usage.pop("session_id", None), projects_dir()
    src = src_dir / f"{sid}.jsonl" if sid and src_dir else None
    if not src or not src.is_file():
        return
    dest.mkdir(parents=True, exist_ok=True)
    n = 1   # a label can repeat in a later step of the same run: never overwrite
    while (dest / f"{name}{'' if n == 1 else f'-{n}'}.jsonl").exists():
        n += 1
    name = name if n == 1 else f"{name}-{n}"
    target = dest / f"{name}.jsonl"
    shutil.move(str(src), str(target))
    if (src_dir / sid).is_dir():  # tool results the call saved beside its transcript
        shutil.move(str(src_dir / sid), str(dest / name))
    usage["transcript"] = target.as_posix()
    if measure is not None:
        m = measure(target)
        usage["final"], usage["calls"] = m["final"], m["calls"]


def append(path, text):
    with path.open("a", encoding="utf-8", newline="\n") as f:
        f.write(text)


def _add(a, b):
    """Sum two usage values where either may be unknown (None)."""
    return None if a is None and b is None else (a or 0) + (b or 0)


# ---------------------------------------------------------------------------------------------- the blackboard format
# One format for every run board (generate.py, refine_loop.py, goal_agent.py); written down in _templates/blackboard.md.
BOARD_LINE = ("The shared record of this run. The script writes every section and hands each agent only the slice it "
              "needs; no agent reads this file. Inputs (briefs, drafts, shots) are linked; what agents and checks "
              "return (verdicts, replies, scores) is written here.")


def board_start(path, front, title, request):
    """A new board: front matter (with `result: running`), the title, the standard line and the Request."""
    path.parent.mkdir(parents=True, exist_ok=True)
    for side in (calls_file(path), path.with_name(f"{path.stem}.pass.json")):   # a restarted run starts clean
        side.unlink(missing_ok=True)
    fields = "".join(f"{k}: {v}\n" for k, v in front.items())
    path.write_text(f"---\n{fields}result: running\n---\n# {title}\n\n{BOARD_LINE}\n\n## Request\n{request}\n",
                    encoding="utf-8", newline="\n")


def waiting(board, text):
    """A stop for the owner: what the run waits on and how to resume it."""
    append(board, f"\n## Waiting for the owner\n\n{text.strip()}\n")


def resumed(board, text):
    """The run goes on after a stop (the owner's answer, if any, goes in text)."""
    set_front(board, result="running")
    append(board, f"\n## Resumed {datetime.date.today()}\n\n{text.strip()}\n")


def run_dir(parent, newest=False):
    """PARENT/run-N/, one shape for every loop's re-runs: the next free N, or with `newest` the highest existing
    one (None if there is none). `round-N/` stays the word for a round inside a run."""
    nums = sorted(int(p.name[4:]) for p in Path(parent).glob("run-*") if p.name[4:].isdigit())
    if newest:
        return Path(parent) / f"run-{nums[-1]}" if nums else None
    return Path(parent) / f"run-{(nums[-1] if nums else 0) + 1}"


def calls_file(board):
    return board.with_name(f"{board.stem}.calls.json")


def finish_board(board, calls, result, summary, run_folder=None):
    """Write the board's one Result section (replacing any earlier one) and set `result:` in its front matter.

    calls: (label, usage) pairs from this invocation. They are added to BOARD.calls.json beside the board, so the
    table covers every call of the run, across resumes. A usage value the tool did not report (None) shows as a dash
    and counts as 0 in the total. Returns the run's total tokens."""
    side = calls_file(board)
    rows = json.loads(side.read_text(encoding="utf-8")) if side.is_file() else []
    where = run_folder.relative_to(ROOT).as_posix() if run_folder and run_folder.is_dir() else None
    rows += [{"call": label, "tokens": u.get("tokens"), "final": u.get("final"), "turns": u.get("turns"),
              "seconds": u.get("seconds"), "transcripts": where} for label, u in calls]
    if rows:
        side.write_text(json.dumps(rows, indent=1, ensure_ascii=False), encoding="utf-8", newline="\n")
    total = sum(r["tokens"] or 0 for r in rows)
    kept = sorted({r["transcripts"] for r in rows if r.get("transcripts")})
    text = re.sub(r"\n## Result\b.*?(?=\n## |\Z)", "", board.read_text(encoding="utf-8"), flags=re.S).rstrip("\n")
    table = ("\n\n| Call | Total processed | Final context | Turns | Duration |\n|---|---|---|---|---|\n"
             + "".join(f"| {r['call']} | {fmt(r['tokens'])} | {fmt(r.get('final'))} | {fmt(r['turns'])} | "
                       f"{'—' if r['seconds'] is None else str(r['seconds']) + ' s'} |\n" for r in rows)
             + f"| **Total** | **{total:,}** | | | |") if rows else "\n\nNo agent calls."
    links = ("\n\nTranscripts: " + ", ".join(f"`{k}/`" for k in kept)) if kept else ""
    board.write_text(f"{text}\n\n## Result\n\n{summary.strip()}{links}{table}\n", encoding="utf-8", newline="\n")
    set_front(board, result=result)
    return total


def critic_block(reply, n):
    """The `### Critic, round n` block in the critic's reply, without code fences, or None."""
    m = re.search(rf"^### Critic, round {n}\b.*", reply, re.M | re.S)
    if not m:
        return None
    block = "\n".join(line for line in m.group(0).splitlines() if not line.strip().startswith("```"))
    return block.strip() if verdict_of(block) else None


def verdict_of(text):
    m = re.search(r"VERDICT:\s*\**\s*(PASS|FAIL)", text)
    return m.group(1) if m else None


def verdict(board, n):
    """The critic's VERDICT for round n on the blackboard, or None if it has no block."""
    text = board.read_text(encoding="utf-8")
    block = re.search(rf"^### Critic, round {n}\b(.*?)(?=^#{{2,3}} |\Z)", text, re.M | re.S)
    return verdict_of(block.group(1)) if block else None


def fail_rows(block):
    """The blocking findings rows of a critic block (table rows that are not minor notes)."""
    rows = [line for line in block.splitlines() if re.match(r"\|\s*\d+\s*\|", line)]
    return [r for r in rows if "(minor)" not in r]


def cap_stop(block, slug, use_research, max_tokens):
    """What a token-cap stop leaves open: each blocking FAIL row of the last verdict with its owner (the researcher
    for a facts row asking for a source on a researched run, as the next round would route it; else the maker), and
    the command that resumes the run. Returns markdown lines for the Result and the console."""
    rows = fail_rows(block or "")
    facts = project.get("generate.facts_check", "Facts")
    lines = [f"Open FAIL rows ({len(rows)}):"] if rows else ["Open FAIL rows: none parsed from the last verdict."]
    for r in rows:
        researcher = use_research and facts in r and ASKS_FOR_SOURCE.search(r)
        lines.append(f"- {NAMES[RESEARCHER] if researcher else NAMES[WRITER]}: {r.strip()}")
    lines.append(f"Re-run: `python -I _tools/generate.py {slug} --revise --max-tokens {max_tokens}`")
    return lines


def set_front(path, **fields):
    """Set frontmatter fields in a markdown file, adding any that are missing."""
    text = path.read_text(encoding="utf-8")
    if not text.startswith("---"):
        text = "---\n---\n" + text
    end = text.find("\n---", 3)
    front, body = text[3:end], text[end:]
    for key, value in fields.items():
        line = f"{key}: {value}"
        front, n = re.subn(rf"^{key}:.*$", line, front, flags=re.M)
        if not n:
            front = front.rstrip("\n") + "\n" + line + "\n"
    path.write_text("---" + front.rstrip("\n") + body, encoding="utf-8", newline="\n")


def get_front(path, key):
    m = re.search(rf"^{key}:\s*(\S.*)$", path.read_text(encoding="utf-8").split("\n---", 1)[0], re.M)
    return m.group(1).strip() if m else ""


def model_of(agent):
    """The model name shown in the run log: the role file's `model:` (else its `tier:`), capitalised, or "?"."""
    definition = ROOT / project.get("paths.roles", "roles") / f"{agent}.md"
    if not definition.is_file():
        return "?"
    model = get_front(definition, "model") or get_front(definition, "tier")
    return model.capitalize() or "?"


def shelf():
    return project.get("generate.shelf", "drafts")


def research_dir():
    return project.get("generate.research_dir", "research")


def briefs(slug):
    """Existing research briefs for a slug: <research_dir>/SLUG.md, then -2, -3, ..."""
    folder = ROOT / research_dir()
    found = [folder / f"{slug}.md"] + sorted(folder.glob(f"{slug}-[0-9]*.md"),
                                             key=lambda p: int(p.stem.rsplit("-", 1)[1]))
    return [p for p in found if p.is_file()]


def next_brief(slug):
    folder, n = ROOT / research_dir(), 2
    if not (folder / f"{slug}.md").exists():
        return folder / f"{slug}.md"
    while (folder / f"{slug}-{n}.md").exists():
        n += 1
    return folder / f"{slug}-{n}.md"


def research(slug, n, task, usage, run_folder):
    """Ask the researcher for a brief; return its path."""
    brief = next_brief(slug)
    rel = brief.relative_to(ROOT).as_posix()
    print(f"round {n}: {NAMES[RESEARCHER]} researching...", flush=True)
    _, u = run_agent(RESEARCHER, f"Research request. Write your brief to `{rel}` (one brief, within its "
                                 f"budget; put what does not fit under Not supported).\n\n{task}")
    keep_transcript(u, run_folder, f"{RESEARCHER}-round-{n}")
    usage.append((RESEARCHER, n, u))
    if not brief.is_file():
        raise AgentError(f"{NAMES[RESEARCHER]} did not write {rel}")
    return brief


def now_iso():
    return datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds").replace("+00:00", "Z")


def log_runs(slug, usage, table=None):
    """Add one row per agent call to the run log (default table: generate.log_table). No `runlog` module: no rows."""
    if runlog is None:
        return
    blank = lambda v: "" if v is None else v   # the tool did not report it
    for agent, n, u in usage:
        start, end = runlog.parse_ts(u.get("start")), runlog.parse_ts(u.get("end"))
        f0, w0 = runlog.usage_at(start, ROOT)
        f1, w1 = runlog.usage_at(end, ROOT, after=True)
        runlog.upsert({"start": u.get("start"), "end": u.get("end"), "table": table or LOG_TABLE,
                       "run": f"{slug}, round {n}", "agent": NAMES.get(agent, agent), "phase": project.get("generate.phase", ""),
                       "model": u.get("model") or model_of(agent), "final_context": u.get("final"),
                       "total_processed": blank(u.get("tokens")), "turns": blank(u.get("turns")),
                       "duration_s": blank(u.get("seconds")), "five_hour_before": f0, "five_hour_after": f1,
                       "seven_day_before": w0, "seven_day_after": w1}, ROOT)


def fmt(n):
    return f"{n:,}" if n else "—"


def finish(board, slug, usage, result, summary, run_folder=None):
    """Write the Result section, mark the blackboard, log the calls and rebuild the indexes (`generate.index_cmd`)."""
    total = finish_board(board, [(f"{NAMES[agent]}, round {n}", u) for agent, n, u in usage], result, summary,
                         run_folder)
    log_runs(slug, usage)
    cmd = project.get("generate.index_cmd")
    if cmd:
        folders = [shelf()] + ([research_dir()] if (ROOT / research_dir()).is_dir() else [])
        argv = [sys.executable if c == "python" else c for c in cmd]
        argv = [x for c in argv for x in (folders if c == "{folders}" else [c])]
        subprocess.run(argv, cwd=ROOT)
    return total


def check_module():
    name = project.get("generate.check_script", "prose_check")
    if not name:
        return None
    return prose_check if name == "prose_check" else importlib.import_module(name)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("slug", help="output name, e.g. launch-notes")
    types = tuple(project.get("generate.types", list(TYPES)))   # read at call time: a workspace may set its own
    ap.add_argument("--type", choices=types or None, help="required for a new draft; read from the draft with --revise")
    ap.add_argument("--request", help="what the draft is for; with --revise, revision notes")
    ap.add_argument("--revise", action="store_true", help="start a new run on the existing draft")
    ap.add_argument("--no-research", action="store_true", help="researched types only: skip the researcher")
    ap.add_argument("--max-rounds", type=int, default=int(project.get("generate.max_rounds", 3)))
    ap.add_argument("--max-tokens", type=int, default=int(project.get("generate.max_tokens", 500_000)),
                    help="no new round starts past this total")
    a = ap.parse_args(argv)
    if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", a.slug):
        sys.exit("slug must be kebab-case, e.g. launch-notes")
    maker, critic_name = NAMES[WRITER], NAMES[CRITIC]

    draft = ROOT / shelf() / f"{a.slug}.md"
    runs = ROOT / shelf() / "_runs" / a.slug
    rel_draft = draft.relative_to(ROOT).as_posix()
    if a.revise:
        if not draft.is_file():
            sys.exit(f"--revise needs an existing {rel_draft}")
        a.type = a.type or get_front(draft, "type")
        if types and a.type not in types:
            sys.exit(f"{rel_draft} has no valid type:; pass --type")
        board = run_dir(runs) / "blackboard.md"
        previous = get_front(draft, "run") or "none recorded"
        request = (f"Revision of `{rel_draft}` (previous run: `{previous}`, status was "
                   f"`{get_front(draft, 'status')}`).\n\nOwner notes: {a.request or 'none; re-check against the current rules.'}")
    else:
        if not (a.type and a.request):
            sys.exit("a new draft needs --type and --request (or use --revise)")
        if draft.exists():
            sys.exit(f"{rel_draft} already exists; use --revise to revise it")
        last = run_dir(runs, newest=True)
        if last and (last / "blackboard.md").exists() and get_front(last / "blackboard.md", "result") != "failed":
            sys.exit(f"{(last / 'blackboard.md').relative_to(ROOT).as_posix()} already exists; use --revise")
        board = run_dir(runs) / "blackboard.md"   # a failed run's folder stays as history
        request = a.request
    set_live_tag(f"generate {a.slug}")
    use_research = a.type in project.get("generate.research_types", []) and not a.no_research
    rel_board = board.relative_to(ROOT).as_posix()
    run_folder = ROOT / RUNS / f"{datetime.date.today()}-{a.slug}-{board.parent.name}"
    board.parent.mkdir(parents=True, exist_ok=True)
    board_start(board, {"slug": a.slug, "type": a.type, "started": datetime.date.today(),
                        "max_rounds": a.max_rounds, "max_tokens": a.max_tokens}, f"Blackboard: {a.slug}", request)
    facts = project.get("generate.facts_check", "Facts")

    usage, result, edited, v, n, block, judged = [], "needs-review", False, None, 0, "", None
    try:
        if use_research and not briefs(a.slug):
            task = (f"Verify the real-world claims in `{rel_draft}` (its facts section and any "
                    f"real-world statement in the text): for each, find a source whose quote supports it, "
                    f"narrowed as needed." if a.revise else
                    f"Find real-world facts for this request: {a.request}")
            append(board, f"\n## Research\n\nBrief: `{research(a.slug, 1, task, usage, run_folder).relative_to(ROOT).as_posix()}`\n")

        for n in range(1, a.max_rounds + 1):
            set_live_tag(f"generate {a.slug} · r{n}")
            rows = fail_rows(block) if n > 1 else []
            if n > 1 and use_research:
                asks = [r for r in rows if facts in r and ASKS_FOR_SOURCE.search(r)]
                if asks:
                    brief = research(a.slug, n, f"The {critic_name}'s FAIL rows below ask for better sources. For each, "
                                                "find a source whose quote supports the claim it quotes, or "
                                                "the narrower claim a source does support:\n" + "\n".join(asks), usage, run_folder)
                    append(board, f"\n## Research, round {n}\n\nBrief: `{brief.relative_to(ROOT).as_posix()}`\n")
            if n > 1:
                task = (f"Revise `{rel_draft}` to fix every FAIL row below (from the round {n - 1} "
                        f"verdict: the critic's, or the script check's). Use Edit on the flagged lines only; do not rewrite the file.\n\n"
                        + "\n".join(rows))
            elif a.revise and a.request:
                task = (f"Revise `{rel_draft}` for these owner notes. Use Edit on the lines they concern "
                        f"only; do not rewrite the file.\n\nOwner notes: {a.request}")
            elif a.revise:
                task = None  # the critic checks the draft as it stands first
            else:
                task = f"Write `{rel_draft}` for this request (type: {a.type}): {a.request}"
            if task:
                cite = ""
                if use_research:
                    paths = ", ".join(f"`{p.relative_to(ROOT).as_posix()}`" for p in briefs(a.slug))
                    cite = f"\n\nCite real-world facts only from these research briefs: {paths}."
                print(f"round {n}: {maker} writing...", flush=True)
                _, u = run_agent(WRITER, f"Draft loop, round {n}. {task}{cite}\n\nSet `type: {a.type}` and "
                                         f"`status: draft` in the frontmatter.")
                keep_transcript(u, run_folder, f"{WRITER}-round-{n}")
                usage.append((WRITER, n, u))
                edited = True
                if not draft.is_file():
                    raise AgentError(f"{maker} did not write {rel_draft}")

            text = draft.read_text(encoding="utf-8").strip()
            if n == 1:
                section = f"### Draft ({maker if task else 'unchanged from the previous run'}), round 1"
                snap = board.parent / "round-1.md"   # the draft file changes each round: keep round 1
                snap.write_text(text + "\n", encoding="utf-8", newline="\n")
                append(board, f"\n## Round 1\n\n{section}\n\nThe full draft: `{snap.relative_to(ROOT).as_posix()}` "
                              f"({len(text.splitlines())} lines). Later rounds show only the changes.\n")
            else:
                diff = "\n".join(difflib.unified_diff(previous_text.splitlines(), text.splitlines(),
                                                     f"round {n - 1}", f"round {n}", n=1, lineterm=""))
                append(board, f"\n## Round {n}\n\n### Changes ({maker}), round {n}\n\n~~~~diff\n"
                              f"{diff or '(no changes)'}\n~~~~\n")
            previous_text = text

            source, checker = ROOT / project.get("project.source_of_truth", "SPEC.md"), check_module()
            if checker is not None and source.is_file():  # the script's rules first: a FAIL costs no critic call
                v, block = checker.check(text, source.read_text(encoding="utf-8"), n=n)
                append(board, f"\n{block}\n")
                print(f"round {n}: script check {v}", flush=True)
                if v == "FAIL":
                    continue

            if judged is None:  # the critic's first look in this run: the whole draft
                shown = (f"Request:\n{request}\n\nThe full draft of `{rel_draft}`:\n\n~~~~markdown\n{text}\n~~~~")
            else:
                diff = "\n".join(difflib.unified_diff(judged[1].splitlines(), text.splitlines(),
                                                     f"round {judged[2]}", f"round {n}", n=1, lineterm=""))
                shown = (f"Your round {judged[2]} verdict:\n\n{judged[0]}\n\n{maker}'s changes since then, as a diff "
                         f"of `{rel_draft}` (read the file only for context around them):\n\n~~~~diff\n"
                         f"{diff or '(no changes)'}\n~~~~")

            quotes = source_cache.for_draft(text, ROOT)  # the researcher's checked quotes, not a re-fetch each round
            if quotes:
                shown += f"\n\n{quotes}"
            print(f"round {n}: {critic_name} checking...", flush=True)
            prompt = f"Draft loop, round {n}.\n\n{shown}\n\nReply with only your `### Critic, round {n}` block."
            reply, u = run_agent(CRITIC, prompt)
            keep_transcript(u, run_folder, f"{CRITIC}-round-{n}")
            block = critic_block(reply, n)
            if block is None:  # one retry if the block is missing or has no VERDICT line
                reply, u2 = run_agent(CRITIC, prompt + " Your last reply had no such block with a VERDICT line.")
                keep_transcript(u2, run_folder, f"{CRITIC}-round-{n}-retry")
                u = {k: _add(u.get(k), u2.get(k)) for k in ("tokens", "turns", "seconds")} | {"final": u2.get("final")}
                block = critic_block(reply, n)
            usage.append((CRITIC, n, u))
            if block is None:
                raise AgentError(f"the {critic_name} returned no verdict for round {n}")
            append(board, f"\n{block}\n")
            judged = (block, text, n)   # its verdict, the draft it judged, its round: its next diff starts here
            v = verdict_of(block)
            print(f"round {n}: {v}", flush=True)
            if v == "PASS":
                # an unedited draft that still passes keeps its status (e.g. approved)
                result = "draft" if edited else get_front(draft, "status") or "draft"
                break
            spent = sum(x.get("tokens") or 0 for *_, x in usage)
            if n < a.max_rounds and spent >= a.max_tokens:
                print(f"token cap reached ({spent:,} >= {a.max_tokens:,}); stopping", flush=True)
                break
    except (AgentError, KeyboardInterrupt) as e:
        reason = str(e) or "interrupted"
        finish(board, a.slug, usage, "failed", f"Failed in round {n}: {reason}. The draft was not "
               f"updated by the script; a fresh run may replace this blackboard.", run_folder)
        sys.exit(f"run failed: {reason}. Blackboard: {rel_board}")

    set_front(draft, author=maker.lower(), type=a.type, status=result, run=rel_board)
    spent = sum(u.get("tokens") or 0 for *_, u in usage)
    if v == "PASS":
        summary = f"PASS after {n} round(s)"
    elif n < a.max_rounds:
        open_rows = cap_stop(block, a.slug, use_research, a.max_tokens)
        summary = (f"Still FAIL after {n} round(s); stopped at the token cap ({spent:,} of {a.max_tokens:,}).\n\n"
                   + "\n".join(open_rows))
        print("\n".join(open_rows), flush=True)
    else:
        summary = f"Still FAIL after {n} round(s)"
    total = finish(board, a.slug, usage, result, f"{summary}: `{rel_draft}` saved with `status: {result}`.",
                   run_folder)
    print(f"{rel_draft}: status {result} after {n} round(s), {total:,} tokens. Blackboard: {rel_board}")


if __name__ == "__main__":
    main()
