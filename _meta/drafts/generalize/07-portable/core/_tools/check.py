#!/usr/bin/env python3
"""One entry point for every guard rule: check(action) -> {"decision": "allow"|"deny", "rule", "reason"}.

    python -I _tools/check.py --action '{"kind": "shell", "command": "python -c 1"}'   one action, prints JSON
    python -I _tools/check.py --staged                                                  the floor: every staged file

Ported from the original workspace's PreToolUse hook. Every agent tool reaches the same rules:
  - tools with pre-action hooks (Claude Code, Codex, Cursor) through hook_shim.py, which turns their hook JSON
    into an action and the decision back into their format;
  - Kilo Code through its plugin (adapters/kilo), which calls hook_shim.py --tool kilo;
  - any agent at all through the floor: the git pre-commit hook runs `check.py --staged`.

An action is a dict: kind = shell | write | edit | publish | commit, plus command / path / agent / asset, and for
commit: status (A/M/D), old_lines, new_lines. Every domain name comes from project.json ("guard" block).

The rules (a reason always names the rule and the right way, so the caller rewrites the call and moves on):
  1. no-inline-code: no `python -c`, `node -e`, code piped or heredoc'd into an interpreter (each such call needs
     the owner's approval; 04-learnings B1). Floor: added lines of committed scripts and CI files.
  2. edit-lines-only: no `sed -i`, no redirect/tee/Set-Content onto an existing file, no whole-file write over an
     existing file (except guard.whole_write_ok). Floor: a commit that replaces most of a long file.
  3. repo-only (shell): no leading `cd` into the repo, no absolute path into it.
  4. outside-write: no write outside the repo (except guard.outside_write_ok). Not visible to the floor.
  5. one-votes-page: a file under guard.votes_paths is never published as a separate page.
  6. run-owns-paths: while guard.run_lock is fresh, guard.run_owned paths change only through the run
     (04-learnings B4). Floor: same check on staged paths (the lock is local, so CI cannot see it).
  7. runner-only: guard.runner_scripts run only in the runner role's shell (04-learnings B1, L21).
  8. link-delete: no recursive delete of a folder holding a junction or symlink (04-learnings E2, L45).

Fails open: an action it cannot read is allowed, and the floor's own errors never block a commit (they print).
Standard library only.
"""
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import project  # noqa: E402

REPO = str(project.ROOT)
INTERP = r"(?:python3?|py|node|ruby|perl|bash|sh)(?:\.exe)?"
FLAGS = r"(?:\s+-[A-Za-z]+)*"
INLINE = (re.compile(rf"\b(?:python3?|py|node|ruby|perl)(?:\.exe)?{FLAGS}\s+-[ce]\b"),
          re.compile(rf"\b{INTERP}{FLAGS}(?:\s+-)?\s*<<"),
          re.compile(rf"\|\s*{INTERP}{FLAGS}(?:\s+-)?\s*(?:$|[;&|)])", re.M))


def g(key, default, cfg):
    return project.get(f"guard.{key}", default, cfg)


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


def inline_code(text):
    return any(rx.search(text) for rx in INLINE)


# ------------------------------------------------------------------------------------------------ tool-time rules
def shell(cmd, repo):
    if inline_code(cmd):
        return ("no-inline-code", "inline interpreter code needs the owner's approval on every call. "
                "Put the code in a script and run it by path (python -I _tools/<name>.py), or use the search tool.")
    if re.search(r"\b(?:sed|perl)\b[^|;&\n]*\s-[A-Za-z]*i", cmd):
        return "edit-lines-only", "no in-place sed/perl. Edit only the lines that change."
    targets = re.findall(r"(?<![0-9&<])>>?\s*([^\s|;&<>()]+)", cmd)
    targets += re.findall(r"\btee\s+(?:-a\s+)?([^\s|;&<>()]+)", cmd)
    for m in re.finditer(r"\b(?:Set-Content|Add-Content|Out-File)\b([^|;\n]*)", cmd, re.I):
        targets += re.findall(r"[^\s,]+", m.group(1))
    for t in targets:
        if not t.startswith(("&", "$", "-")) and existing_file(t, repo):
            return ("edit-lines-only", f"this rewrites {t.strip(chr(34) + chr(39))}. Edit only the lines that "
                    "change (a generated file: run its own script).")
    m = re.match(r"\s*(?:cd|Set-Location|pushd)\s+(\"[^\"]*\"|'[^']*'|[^\s;&|]+)", cmd, re.I)
    if m and inside(m.group(1), repo) is not None:
        return "repo-only", "drop the cd prefix; the cwd is already the repo. Use repo-relative paths."
    low = cmd.replace("\\", "/").lower()
    r = norm(repo).rstrip("/")
    if r in low or (len(r) > 2 and r[1] == ":" and ("/" + r[0] + r[2:]) in low):
        return "repo-only", "use a repo-relative path; absolute paths into the repo trip permission checks."
    return None


def write(kind, path, repo, cfg, env):
    rel = inside(path, repo)
    if rel is None:
        if any(ok in norm(path) for ok in g("outside_write_ok", [], cfg)):
            return None
        drafts = project.get("paths.drafts", "_meta/drafts", cfg)
        return ("outside-write", f"write inside the repo. Work a later session needs goes in {drafts}/<version>/ "
                "(linked from the handoff); throwaway output in "
                f"{project.get('paths.throwaway', 'reports/_runs', cfg)}/.")
    if kind == "write" and rel and os.path.isfile(os.path.join(repo, rel)) \
            and not rel.startswith(tuple(g("whole_write_ok", [], cfg))):
        return "edit-lines-only", f"{rel} exists. Edit only the needed lines; a whole-file write is for new files."
    return run_owned(rel, repo, cfg, env)


def run_owned(rel, repo, cfg, env):
    owned = tuple(g("run_owned", [], cfg))
    lock = os.path.join(repo, g("run_lock", "_meta/usage/goal-run.lock", cfg))
    if owned and rel.startswith(owned) and env.get(g("headless_env", "AGENT_HEADLESS", cfg)) != "1" \
            and os.path.isfile(lock) and time.time() - os.path.getmtime(lock) < 3600 * g("lock_stale_hours", 12, cfg):
        return ("run-owns-paths", f"a build run is live ({os.path.relpath(lock, repo)}), so {rel} changes only "
                "through it. Make this edit in a separate worktree and merge it after the run.")
    return None


def publish(path, asset, cfg):
    p = norm(path or "")
    if not asset and any(v.lower() in p for v in g("votes_paths", [], cfg)):
        page = project.get("paths.votes_page", "reports/votes/votes.html", cfg)
        return ("one-votes-page", f"add a section to the one votes page ({page}) with "
                "`python -I _tools/compare_page.py add ...` and serve it with `python -I _tools/votes_server.py`; "
                "never a separate page.")
    return None


def runner_only(cmd, agent, cfg):
    scripts = g("runner_scripts", [], cfg)
    if not scripts:
        return None
    # the interpreter must start a word after whitespace: the original matched ".py _tools/x.py" in a file list
    rx = re.compile(r"(?:^|\s)(?:python3?|py)(?:\.exe)?\s[^|;&\n]*?_tools[/\\](" +
                    "|".join(re.escape(s) for s in scripts) + r")\.py\b", re.I)
    role = g("runner_role", "script-runner", cfg)
    for seg in re.split(r"[;&|\n]+", cmd):
        m = rx.search(seg)
        if m and agent != role:
            return ("runner-only", f"{m.group(1)}.py runs in the {role} role's shell, not this one (L21). "
                    f"Dispatch the {role} with the exact command and act on its reply.")
    return None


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


def link_delete(cmd, repo):
    """Rule 8: a recursive delete can follow a junction and empty its target (04-learnings E2, L45)."""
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
                rel = [os.path.relpath(x, repo).replace("\\", "/") for x in links]
                return ("link-delete", f"{tok} holds a junction or symlink ({', '.join(rel[:5])}). A recursive "
                        "delete can follow it and empty the folder it points to (L45). Remove each link alone "
                        "first, then retry.")
    return None


# ------------------------------------------------------------------------------------------------ floor rules
def commit(action, repo, cfg, env):
    """A staged file, as the pre-commit hook sees it."""
    rel = (action.get("path") or "").replace("\\", "/")
    status, old, new = action.get("status", "M"), action.get("old_lines") or [], action.get("new_lines") or []
    hit = run_owned(rel, repo, cfg, env)
    if hit:
        return hit
    suffixes = tuple(g("commit_inline_code_files", [], cfg))
    if rel.endswith(suffixes) or os.path.basename(rel) in suffixes:
        added = set(new) - set(old)
        if any(inline_code(line) for line in added):
            return ("no-inline-code", f"{rel} adds inline interpreter code. Put it in a script and call the script "
                    "by path.")
    if status == "M" and len(old) >= g("commit_rewrite_min_lines", 20, cfg) \
            and not rel.startswith(tuple(g("whole_write_ok", [], cfg))) \
            and not rel.startswith(tuple(project.get("docs.generated", [], cfg))):
        kept = len(set(old) & set(new))
        if 1 - kept / len(set(old) or {""}) >= g("commit_rewrite_share", 0.9, cfg):
            return ("edit-lines-only", f"{rel}: this commit replaces {round(100 * (1 - kept / len(set(old))))}% of "
                    "its lines. Edit only the lines that change; if the rewrite is intended, list the path in "
                    "project.json docs.generated or guard.whole_write_ok.")
    return None


# ------------------------------------------------------------------------------------------------ the one entry point
def check(action, repo=None, cfg=None, env=None):
    """The decision for one action. Never raises: an unreadable action is allowed."""
    repo = repo or REPO
    cfg = project.load() if cfg is None else cfg
    env = os.environ if env is None else env
    try:
        kind = action.get("kind")
        hit = None
        if kind == "shell":
            cmd = action.get("command") or ""
            hit = shell(cmd, repo) or runner_only(cmd, action.get("agent"), cfg) or link_delete(cmd, repo)
        elif kind in ("write", "edit"):
            hit = write(kind, action.get("path") or "", repo, cfg, env)
        elif kind == "publish":
            hit = publish(action.get("path"), action.get("asset"), cfg)
        elif kind == "commit":
            hit = commit(action, repo, cfg, env)
    except Exception as e:  # fail open, but say so
        return {"decision": "allow", "rule": "", "reason": f"check.py could not read the action: {e}"}
    if hit:
        return {"decision": "deny", "rule": hit[0], "reason": f"{hit[0]}: {hit[1]}"}
    return {"decision": "allow", "rule": "", "reason": ""}


def git(*args, repo):
    return subprocess.run(["git", *args], cwd=repo, capture_output=True, text=True, encoding="utf-8",
                          errors="replace").stdout


def staged_actions(repo):
    """One commit action per staged file (added, modified; deletions carry no content to check)."""
    out = []
    for line in git("diff", "--cached", "--name-status", "--no-renames", repo=repo).splitlines():
        parts = line.split("\t")
        if len(parts) < 2 or parts[0][:1] not in "AM":
            continue
        status, rel = parts[0][:1], parts[1]
        new = git("show", f":{rel}", repo=repo).splitlines()
        old = git("show", f"HEAD:{rel}", repo=repo).splitlines() if status == "M" else []
        out.append({"kind": "commit", "path": rel, "status": status, "old_lines": old, "new_lines": new})
    return out


def main(argv):
    if "--action" in argv:
        action = json.loads(argv[argv.index("--action") + 1])
        res = check(action)
        print(json.dumps(res))
        return 1 if res["decision"] == "deny" else 0
    if "--staged" in argv:
        try:
            denied = [r for r in (check(a) for a in staged_actions(REPO)) if r["decision"] == "deny"]
        except Exception as e:  # the floor's own failure never blocks a commit
            print(f"check.py --staged: skipped ({e})", file=sys.stderr)
            return 0
        for r in denied:
            print(f"check: {r['reason']}", file=sys.stderr)
        return 1 if denied else 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
