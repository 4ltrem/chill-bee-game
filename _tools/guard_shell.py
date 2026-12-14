#!/usr/bin/env python3
"""PreToolUse hook: turns five of the designer's standing rules into refusals, so they hold without memory.

    hook on Bash|PowerShell|Write|Edit|Artifact in .claude/settings.json (reads the hook JSON on stdin)

Each refusal names the rule and the right way to do it, so the caller rewrites the call and moves on.
  1. no-inline-python: no `python -c`, `node -e`, or code piped or heredoc'd into an interpreter.
     Run a repo script by path (`python -I _tools/<name>.py`) or use grep/Read.
  2. edit-lines-only (team.md rule 5): no `sed -i`, no `>`/`>>`/`tee`/`Set-Content`/`Out-File` onto an
     existing repo file, and no Write over an existing file (except `_meta/memory/`, whose files are
     replaced whole by design). Use Edit on the lines that change. One exception (designer, 2026-12-09):
     `>>` may append to a `blackboard.md` (e.g. `cat >> game/reports/goal/0.3.6/blackboard.md <<'EOF'`),
     since blackboards only grow; `>` onto one is still refused.
  3. repo-only (Bash part): no leading `cd` into the repo and no absolute path that points inside it;
     the cwd is already the repo, and absolute paths trip the permission check.
  4. drafts-folder: no Write/Edit outside the repo (temp, scratchpad) except Claude Code's plan files.
     Work a later session needs goes in `_meta/drafts/<version>/`; throwaway output in `game/reports/_runs/`.
  5. one Design Votes page: since 2026-12-04 it is local (`game/reports/votes/design-votes.html`, sections added
     with `compare_page.py add`, served by `votes_server.py`), so a `game/reports/votes/` or `variants/` page is
     never published as an artifact; the old online artifact is read-only history.
  6. goal-run-owns-game: while `_meta/usage/goal-run.lock` exists (goal_agent writes it for a build run and
     removes it at the end), the main session may not Write or Edit in game/scripts, scenes, materials, tests or
     specs: every change goes through the run and its record (2026-11-08, approved C; the main session fixed a
     line of Quinn's test mid-run and the commit credited the goal agent). Such an edit goes in a worktree
     (`.claude/worktrees/`, whose paths are not under game/), merged after the run. The run's own headless agents
     (CHILLBEE_HEADLESS=1) are not bound. A lock older than 12 hours is stale and ignored.
  7. rex-runs-scripts (L21, queue #6): the Godot test, build, mutation and shot scripts (`godot_run.py`,
     `build.py`, `mutate.py`, `ui_shots.py`, `model_shots.py`, `model_snap.py`) run only in Rex's shell (the hook input's
     `agent_type` is `script-runner`). The main session and the other agents dispatch Rex; the loop
     scripts start them as subprocesses, which no hook sees.
     One exception (obstacles item 19, option A): Quinn (`qa-build-engineer`) may run `godot_run.py ... --only ...`
     probes while the main session's allow file `_meta/usage/quinn-probes.allow` is fresh. The main session writes it with
     `python -I _tools/guard_shell.py --allow-quinn-probes 60` (minutes) when the brief allows probes. Full-suite
     runs (`all`, or no `--only`) and the other scripts stay Rex-only.
  8. link-delete (L45): no recursive delete (`git worktree remove`, `rm -r`, `Remove-Item -Recurse`, `rmdir /s`)
     of a folder that holds a junction or symlink: the delete can follow it and empty the target (a worktree's
     Godot junction emptied the repo's Godot folder, 2026-11-21). Remove the link alone first (`cmd //c rmdir LINK`).
  9. designer-only-approval (plan-workflow-fixes, criterion 7): no main-session Edit/Write that adds `status: approved`
     to `game/specs/*.md`. `python -I _tools/approve_spec.py <spec> --designer-said "<quote>"` does it; the quote is the
     designer's own AskUserQuestion answer, never a /goal line (the 0.4 spec was self-approved under a /goal).
Fails open: a hook input it can't read allows the call. Standard library only.
"""
import json
import os
import re
import sys
import time

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DESIGN_VOTES = "https://claude.ai/artifact/17i3YsGsf9zD7NowGxtDSa"   # the old online page: read-only history
LOCAL_PAGE = "game/reports/votes/design-votes.html"                    # served by votes_server.py
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # -I leaves the script's folder off sys.path
from run_lock import LOCK, STALE  # noqa: E402
RUN_OWNS = ("game/scripts/", "game/scenes/", "game/materials/", "game/tests/", "game/specs/")
APPEND_OK = re.compile(r"(^|/)blackboard\.md$")   # `>>` may append to a run blackboard (designer, 2026-12-09)
INTERP = r"(?:python3?|py|node|ruby|perl|bash|sh)(?:\.exe)?"
FLAGS = r"(?:\s+-[A-Za-z]+)*"


def norm(path):
    """Lower-case, forward slashes, Git Bash /c/ drive form turned into c:/."""
    p = path.strip().strip("\"'").replace("\\", "/").lower()
    m = re.match(r"^/([a-z])/(.*)", p)
    return f"{m.group(1)}:/{m.group(2)}" if m else p


def inside(path, repo):
    """Repo-relative path if `path` (absolute or relative to the repo) lies in the repo, else None."""
    p, r = norm(path), norm(repo).rstrip("/")
    if not re.match(r"^([a-z]:)?/", p) and not p.startswith("~"):
        p = r + "/" + p
    p = os.path.normpath(p).replace("\\", "/").lower()
    if p == r:
        return ""
    return p[len(r) + 1:] if p.startswith(r + "/") else None


def existing_file(token, repo):
    rel = inside(token, repo)
    return rel is not None and rel != "" and os.path.isfile(os.path.join(repo, rel))


def shell(cmd, repo):
    if re.search(rf"\b(?:python3?|py|node|ruby|perl)(?:\.exe)?{FLAGS}\s+-[ce]\b", cmd) \
            or re.search(rf"\b{INTERP}{FLAGS}(?:\s+-)?\s*<<", cmd) \
            or re.search(rf"\|\s*{INTERP}{FLAGS}(?:\s+-)?\s*(?:$|[;&|)])", cmd, re.M):
        return ("no-inline-python: inline code makes the designer approve every call. "
                "Run a repo script by path (python -I _tools/<name>.py) or use grep/Read.")
    if re.search(r"\b(?:sed|perl)\b[^|;&\n]*\s-[A-Za-z]*i", cmd):
        return "edit-lines-only: no in-place sed/perl. Use the Edit tool on the lines that change."
    targets = [t for op, t in re.findall(r"(?<![0-9&<])(>>?)\s*([^\s|;&<>()]+)", cmd)
               if not (op == ">>" and APPEND_OK.search(norm(t)))]   # blackboards are append-only logs
    targets += re.findall(r"\btee\s+(?:-a\s+)?([^\s|;&<>()]+)", cmd)
    for m in re.finditer(r"\b(?:Set-Content|Add-Content|Out-File)\b([^|;\n]*)", cmd, re.I):
        targets += re.findall(r"[^\s,]+", m.group(1))
    for t in targets:
        if not t.startswith(("&", "$", "-")) and existing_file(t, repo):
            return (f"edit-lines-only: this rewrites {t.strip(chr(34) + chr(39))}. "
                    "Use the Edit tool on the lines that change (generated files: their own script).")
    m = re.match(r"\s*(?:cd|Set-Location|pushd)\s+(\"[^\"]*\"|'[^']*'|[^\s;&|]+)", cmd, re.I)
    if m and inside(m.group(1), repo) is not None:
        return "repo-only: drop the cd prefix; the cwd is already the repo. Use repo-relative paths."
    low = cmd.replace("\\", "/").lower()
    r = norm(repo).rstrip("/")
    if r in low or ("/" + r[0] + r[2:]) in low:
        return ("repo-only: use a repo-relative path; absolute paths into the repo count as "
                "outside it for the permission check.")
    return None


APPROVED = re.compile(r"^\s*status:\s*approved\b", re.M)


def write(tool, path, repo, inp=None):
    rel = inside(path, repo)
    inp = inp or {}
    if rel and re.match(r"game/specs/[^/]+\.md$", rel) and APPROVED.search(inp.get("new_string") or inp.get("content") or "") \
            and not APPROVED.search(inp.get("old_string") or ""):
        return ("designer-only-approval: the designer approves a spec, not this session. Run `python -I "
                "_tools/approve_spec.py <spec> --designer-said \"<quote>\"`; the quote comes from the designer's own "
                "AskUserQuestion answer, never from a /goal line.")
    if rel is None:
        if "/.claude/plans/" in norm(path):
            return None
        return ("drafts-folder: write inside the repo. Work a later session needs goes in "
                "_meta/drafts/<version>/ (linked from the handoff); throwaway output in game/reports/_runs/.")
    if tool == "Write" and rel and os.path.isfile(os.path.join(repo, rel)) and not rel.startswith("_meta/memory/"):
        return f"edit-lines-only: {rel} exists. Change it with Edit on the needed lines; Write is for new files."
    lock = os.path.join(repo, LOCK)
    if rel.startswith(RUN_OWNS) and os.environ.get("CHILLBEE_HEADLESS") != "1" and os.path.isfile(lock) \
            and time.time() - os.path.getmtime(lock) < STALE:
        return (f"goal-run-owns-game: a goal run is live ({LOCK}), so the main folder's {rel} changes only through "
                "it. Make this edit in a worktree (EnterWorktree, under .claude/worktrees/), commit it there, and "
                "merge it after the run; remove the worktree once merged.")
    return None


def artifact(inp):
    action = inp.get("action") or "publish"
    path = norm(inp.get("file_path") or "")
    if action == "publish" and re.search(r"game/reports/(votes|variants)/", path) and not inp.get("asset"):
        return ("one Design Votes page, local since 2026-12-04: add a section with `python -I _tools/compare_page.py add "
                f"{LOCAL_PAGE} {LOCAL_PAGE} ...` and serve it with `python -I _tools/votes_server.py` (background, "
                f"http://127.0.0.1:8765/); never a separate artifact, and nothing is published ({DESIGN_VOTES} is "
                "read-only history).")
    return None


REX_SCRIPTS = re.compile(r"\b(?:python3?|py)(?:\.exe)?\b[^|;&\n]*?_tools[/\\]"
                         r"(godot_run|build|mutate|ui_shots|model_shots|model_snap)\.py\b", re.I)


PROBES = "_meta/usage/quinn-probes.allow"


def probes_allowed(repo):
    """True while the main session's allow file holds an `until` (epoch seconds) still in the future."""
    try:
        with open(os.path.join(repo, PROBES), encoding="utf-8") as fh:
            return float(json.load(fh)["until"]) > time.time()
    except (OSError, ValueError, KeyError, TypeError):
        return False


def quinn_probe(seg, agent, repo):
    """A Quinn `godot_run.py` run of named tests only (`--only`, no `all` suite) while probes are allowed."""
    m = REX_SCRIPTS.search(seg)
    if agent != "qa-build-engineer" or not m or m.group(1).lower() != "godot_run":
        return False
    args = seg[m.end():]
    return bool(re.search(r"(?:^|\s)--only(?:[=\s])", args)) and not re.search(r"(?:^|\s)all(?:\s|$)", args) \
        and probes_allowed(repo)


def rex_only(cmd, agent, repo=REPO):
    for seg in re.split(r"[;&|\n]+", cmd):
        m = REX_SCRIPTS.search(seg)
        if not m or agent == "script-runner" or quinn_probe(seg, agent, repo):
            continue
        return (f"rex-runs-scripts: {m.group(1)}.py runs in Rex's shell, not this one (L21). Dispatch Rex "
                "(Agent tool, subagent_type script-runner) with the exact command and the fast flags "
                "(test-speed-fixes), and act on his reply.")
    return None


# L45: `git worktree remove --force` on m02-play followed its Godot junction and emptied the repo's own Godot folder.
TREE_DELETE = re.compile(r"\bgit\b.*\bworktree\s+remove\b|\brm\s+-\w*r|\bRemove-Item\b.*-Recurse|\brmdir\s+/s\b|"
                         r"\brd\s+/s\b|shutil\.rmtree", re.I)
REPARSE = 0x400   # FILE_ATTRIBUTE_REPARSE_POINT: a junction or a symlink on Windows


def is_link(entry):
    try:
        if entry.is_symlink():
            return True
        return bool(getattr(entry.stat(follow_symlinks=False), "st_file_attributes", 0) & REPARSE)
    except OSError:
        return False


def links_inside(folder, limit=20):
    """Junctions and symlinks under `folder`, never descending into one."""
    found, stack = [], [folder]
    while stack and len(found) < limit:
        try:
            entries = list(os.scandir(stack.pop()))
        except OSError:
            continue
        for e in entries:
            if is_link(e):
                found.append(e.path)
            elif e.is_dir(follow_symlinks=False) and e.name != ".git":
                stack.append(e.path)
    return found


def link_delete(cmd, repo=REPO):
    """Rule 8: refuse deleting a folder that holds a junction or symlink, since a recursive delete can follow it."""
    for seg in re.split(r"[;&|\n]+", cmd):
        if not TREE_DELETE.search(seg):
            continue
        for tok in re.findall(r"\"[^\"]+\"|'[^']+'|\S+", seg):
            tok = tok.strip("\"'")
            if tok.startswith(("-", "/")) and not os.path.isabs(tok):
                continue
            path = tok if os.path.isabs(tok) else os.path.join(repo, tok)
            if not os.path.isdir(path) or os.path.normcase(os.path.abspath(path)) == os.path.normcase(repo):
                continue
            links = ([path] if os.path.islink(path) else []) or links_inside(path)
            if links:
                rel = [os.path.relpath(l, repo).replace("\\", "/") for l in links]
                return ("link-delete (L45): " + tok + " holds a junction or symlink (" + ", ".join(rel[:5]) +
                        "). A recursive delete can follow it and empty the folder it points to (it emptied the "
                        "repo's Godot folder on 2026-11-21). Remove each link alone first, which leaves its target: "
                        + "; ".join(f'cmd //c rmdir "{r}"' for r in rel[:5]) + ". Then retry the delete.")
    return None


def decide(tool, inp, repo=REPO, agent=None):
    """The refusal reason for this call, or None to let it through. agent: the hook input's agent_type."""
    if tool in ("Bash", "PowerShell"):
        cmd = inp.get("command") or ""
        return shell(cmd, repo) or rex_only(cmd, agent, repo) or link_delete(cmd, repo)
    if tool in ("Write", "Edit"):
        return write(tool, inp.get("file_path") or "", repo, inp)
    if tool == "Artifact":
        return artifact(inp)
    return None


def allow_probes(minutes, repo=REPO):
    """The main session's step: write the allow file, fresh for `minutes`."""
    path = os.path.join(repo, PROBES)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump({"until": time.time() + 60 * minutes}, fh)
    return path


def main():
    if sys.argv[1:2] == ["--allow-quinn-probes"]:
        minutes = int(sys.argv[2]) if len(sys.argv) > 2 else 60
        allow_probes(minutes)
        print(f"guard_shell: Quinn may run godot_run.py --only probes for {minutes} minutes ({PROBES})")
        return 0
    try:
        event = json.load(sys.stdin)
        reason = decide(event.get("tool_name", ""), event.get("tool_input") or {}, agent=event.get("agent_type"))
    except Exception:
        return 0
    if reason:
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny",
                                                 "permissionDecisionReason": reason}}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
