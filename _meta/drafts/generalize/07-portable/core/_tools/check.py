#!/usr/bin/env python3
"""One entry point for every guard rule: check(action) -> allow / deny / warn + reason.

The owner's standing rules hold without memory because a check refuses the call and names the right way to
do it, so the caller rewrites the call and moves on. Three channels call the same rules:

  pre-action  an agent tool's hook, through its adapter shim (adapters/claude-code/.claude/hooks/claude_shim.py)
              or the agent itself:  python -I _tools/check.py shell "<command>"   |   write <path>   |   edit <path>
              python -I _tools/check.py --json < action.json      (prints the decision as JSON)
  floor       the git pre-commit hook:  python -I _tools/check.py --staged   (rules a staged diff can show)
  CI          the same --staged run against the branch's diff (--range BASE..HEAD)

Exit code: 0 allow or warn, 2 deny (--staged: 1 when any staged file is refused).

Rules (numbers kept from the original guard so the learnings still match):
  1. no-inline-code: no `python -c`, `node -e`, or code piped or heredoc'd into an interpreter. Inline code
     makes the owner approve every call, and it was the correction that kept coming back (04-learnings §D).
     Run a repo script by path (`python -I _tools/<name>.py`) or use the search tool.        [pre-action only]
  2. edit-lines-only: no `sed -i`/`perl -i`, no `>`/`>>`/`tee`/`Set-Content`/`Out-File` onto an existing
     file, no whole-file write over an existing file (except `guard.whole_file_ok`, e.g. memory files that are
     replaced whole by design). Floor form: a staged file that lost more than `guard.rewrite.max_removed_share`
     of its old lines (files of `guard.rewrite.min_lines`+ lines) is refused; `ALLOW_REWRITE=1` lets a real
     rewrite through.                                                                       [pre-action + floor]
  3. repo-relative: no leading `cd` into the repo and no absolute path pointing inside it; the cwd is
     already the repo, and absolute paths trip permission checks.                            [pre-action only]
  4. repo-only writes: no write outside the repo (temp, scratch dirs) except `guard.outside_repo_ok`. Work a
     later session needs goes in the drafts folder; throwaway output in `paths.throwaway`.   [pre-action only]
  5. no-publish: never publish a file under `guard.no_publish` (e.g. the one local vote page) as a separate
     hosted page (04-learnings §G).                                                          [pre-action only]
  6. run-owns-paths: while `guard.run_lock.path` is fresh, nothing but the run's own headless agents
     (AGENT_HEADLESS=1) changes `guard.run_lock.protects`; a mid-run hand fix got credited to the run
     (04-learnings §B). Make the edit in a separate worktree and merge after the run.        [pre-action + floor]
  7. restricted-scripts: scripts in `guard.restricted_scripts.scripts` run only as one of `allowed_roles`
     (AGENT_ROLE, or the agent type the shim passes). Scripts run by the wrong agent cost the main session's
     context (04-learnings §C, L21).                                                         [pre-action only]
  8. link-delete: no recursive delete of a folder that holds a junction or symlink: the delete can follow the
     link and empty its target (04-learnings §E, L45). Remove the link alone first.          [pre-action only]
  9. secrets (when `guard.secrets.enabled`): no reading secret files through the shell, no writing a
     key-shaped string; floor form: staged secret files or added key-shaped lines.           [pre-action + floor]

Fails open: an action it can't read is allowed (a guard must never break a session). Standard library only.
"""
import fnmatch
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import project  # noqa: E402

INTERP = r"(?:python3?|py|node|ruby|perl|bash|sh)(?:\.exe)?"
FLAGS = r"(?:\s+-[A-Za-z]+)*"


def allow():
    return {"decision": "allow", "rule": "", "reason": ""}


def deny(rule, reason):
    return {"decision": "deny", "rule": rule, "reason": f"{rule}: {reason}"}


def repo():
    return str(project.root())


def norm(path):
    """Lower-case, forward slashes, Git Bash /c/ drive form turned into c:/."""
    p = path.strip().strip("\"'").replace("\\", "/").lower()
    m = re.match(r"^/([a-z])/(.*)", p)
    return f"{m.group(1)}:/{m.group(2)}" if m else p


def inside(path, base):
    """Repo-relative path if `path` (absolute or relative to the repo) lies in the repo, else None."""
    p, r = norm(path), norm(base).rstrip("/")
    if not re.match(r"^([a-z]:)?/", p) and not p.startswith("~"):
        p = r + "/" + p
    p = os.path.normpath(p).replace("\\", "/").lower()
    if p == r:
        return ""
    return p[len(r) + 1:] if p.startswith(r + "/") else None


def existing_file(token, base):
    rel = inside(token, base)
    return rel is not None and rel != "" and os.path.isfile(os.path.join(base, rel))


def starts(rel, prefixes):
    return any(rel.startswith(p.lower()) for p in prefixes)


# ---------- rule 1-3: shell text ----------

def rule_shell(cmd, base):
    if re.search(rf"\b(?:python3?|py|node|ruby|perl)(?:\.exe)?{FLAGS}\s+-[ce]\b", cmd) \
            or re.search(rf"\b{INTERP}{FLAGS}(?:\s+-)?\s*<<", cmd) \
            or re.search(rf"\|\s*{INTERP}{FLAGS}(?:\s+-)?\s*(?:$|[;&|)])", cmd, re.M):
        return deny("no-inline-code", "inline code makes the owner approve every call. "
                    "Run a repo script by path (python -I _tools/<name>.py) or use the search tool.")
    if re.search(r"\b(?:sed|perl)\b[^|;&\n]*\s-[A-Za-z]*i", cmd):
        return deny("edit-lines-only", "no in-place sed/perl. Edit the lines that change with a line edit.")
    targets = re.findall(r"(?<![0-9&<])>>?\s*([^\s|;&<>()]+)", cmd)
    targets += re.findall(r"\btee\s+(?:-a\s+)?([^\s|;&<>()]+)", cmd)
    for m in re.finditer(r"\b(?:Set-Content|Add-Content|Out-File)\b([^|;\n]*)", cmd, re.I):
        targets += re.findall(r"[^\s,]+", m.group(1))
    for t in targets:
        if not t.startswith(("&", "$", "-")) and existing_file(t, base):
            return deny("edit-lines-only", f"this rewrites {t.strip(chr(34) + chr(39))}. "
                        "Edit the lines that change (generated files: their own script).")
    m = re.match(r"\s*(?:cd|Set-Location|pushd)\s+(\"[^\"]*\"|'[^']*'|[^\s;&|]+)", cmd, re.I)
    if m and inside(m.group(1), base) is not None:
        return deny("repo-relative", "drop the cd prefix; the cwd is already the repo. Use repo-relative paths.")
    low = cmd.replace("\\", "/").lower()
    r = norm(base).rstrip("/")
    if r in low or (len(r) > 2 and r[1] == ":" and ("/" + r[0] + r[2:]) in low):
        return deny("repo-relative", "use a repo-relative path; absolute paths into the repo trip the "
                    "permission check.")
    return None


# ---------- rule 7: restricted scripts ----------

def rule_restricted(cmd, role):
    cfg = project.get("guard.restricted_scripts", {}) or {}
    scripts = cfg.get("scripts") or []
    if not scripts:
        return None
    role = role or os.environ.get("AGENT_ROLE")
    allowed = cfg.get("allowed_roles") or []
    names = "|".join(re.escape(s) for s in scripts)
    pat = re.compile(rf"\b(?:python3?|py)(?:\.exe)?\b[^|;&\n]*?_tools[/\\]({names})\.py\b", re.I)
    for seg in re.split(r"[;&|\n]+", cmd):
        m = pat.search(seg)
        if m and role not in allowed:
            return deny("restricted-scripts", f"{m.group(1)}.py runs only as {' or '.join(allowed)}, not here. "
                        "Dispatch that role with the exact command and act on its reply.")
    return None


# ---------- rule 8: link delete ----------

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


def rule_link_delete(cmd, base):
    for seg in re.split(r"[;&|\n]+", cmd):
        if not TREE_DELETE.search(seg):
            continue
        for tok in re.findall(r"\"[^\"]+\"|'[^']+'|\S+", seg):
            tok = tok.strip("\"'")
            if tok.startswith(("-", "/")) and not os.path.isabs(tok):
                continue
            p = tok if os.path.isabs(tok) else os.path.join(base, tok)
            if not os.path.isdir(p) or os.path.normcase(os.path.abspath(p)) == os.path.normcase(base):
                continue
            links = ([p] if os.path.islink(p) else []) or links_inside(p)
            if links:
                rel = [os.path.relpath(x, base).replace("\\", "/") for x in links]
                return deny("link-delete", f"{tok} holds a junction or symlink ({', '.join(rel[:5])}). A recursive "
                            "delete can follow it and empty the folder it points to. Remove each link alone "
                            "first (that leaves its target), then retry the delete.")
    return None


# ---------- rule 9: secrets ----------

def secrets_on():
    return bool(project.get("guard.secrets.enabled", False))


def is_secret_path(rel):
    name = rel.replace("\\", "/").split("/")[-1]
    return any(fnmatch.fnmatch(name, g) for g in project.get("guard.secrets.read", []) or [])


def rule_secret_shell(cmd):
    if not secrets_on():
        return None
    for tok in re.findall(r"[^\s|;&<>()\"']+", cmd):
        if is_secret_path(tok) and re.search(r"\b(?:cat|type|less|more|head|tail|Get-Content|grep|sed|awk)\b", cmd):
            return deny("secrets", f"{tok} holds credentials; read the name of the setting from the docs, not "
                        "the file. Ask the owner if a value is needed.")
    return None


def rule_secret_text(text):
    if not secrets_on() or not text:
        return None
    if re.search(project.get("guard.secrets.key_pattern"), text):
        return deny("secrets", "this writes a key-shaped string. Read keys from the environment; never commit them.")
    return None


# ---------- rules 2, 4, 6 for writes ----------

def lock_fresh():
    cfg = project.get("guard.run_lock", {}) or {}
    lock = project.root() / (cfg.get("path") or "_meta/usage/run.lock")
    stale = float(cfg.get("stale_hours", 12)) * 3600
    return lock.is_file() and time.time() - lock.stat().st_mtime < stale


def rule_run_lock(rel):
    protects = project.get("guard.run_lock.protects", []) or []
    if protects and starts(rel, protects) and not project.headless() and lock_fresh():
        return deny("run-owns-paths", f"a build run is live ({project.get('guard.run_lock.path')}), so {rel} changes "
                    "only through it. Make this edit in a separate worktree, commit it there, and merge it after "
                    "the run.")
    return None


def rule_write(kind, path, base, exists=None, content=None):
    rel = inside(path, base)
    if rel is None:
        if any(p.lower() in norm(path) for p in project.get("guard.outside_repo_ok", []) or []):
            return None
        return deny("repo-only", "write inside the repo. Work a later session needs goes in "
                    f"{project.get('paths.drafts')}/<version>/ (linked from the handoff); throwaway output in "
                    f"{project.get('paths.throwaway')}/.")
    if exists is None:
        exists = bool(rel) and os.path.isfile(os.path.join(base, rel))
    if kind == "write" and rel and exists and not starts(rel, project.get("guard.whole_file_ok", []) or []):
        return deny("edit-lines-only", f"{rel} exists. Change it with a line edit on the needed lines; a whole-file "
                    "write is for new files.")
    return rule_run_lock(rel) or rule_secret_text(content)


def rule_publish(path):
    rel = norm(path)
    for p in project.get("guard.no_publish", []) or []:
        if p.lower() in rel:
            return deny("no-publish", f"{path} is the project's one local page; add a section to it with its own "
                        "script instead of publishing a separate page.")
    return None


# ---------- the one entry point ----------

def check(action):
    """Decision for one action dict: {kind: shell|write|edit|publish|spawn, command|path|content|agent|role}."""
    try:
        base = repo()
        kind = (action.get("kind") or "").lower()
        role = action.get("role")
        if kind == "shell":
            cmd = action.get("command") or ""
            r = rule_shell(cmd, base) or rule_restricted(cmd, role) or rule_link_delete(cmd, base) \
                or rule_secret_shell(cmd)
        elif kind in ("write", "edit"):
            r = rule_write(kind, action.get("path") or "", base, action.get("exists"), action.get("content"))
        elif kind == "publish":
            r = rule_publish(action.get("path") or "")
        else:
            r = None
        return r or allow()
    except Exception as e:  # a guard must never break a session
        return {"decision": "allow", "rule": "", "reason": f"check.py failed open: {e}"}


# ---------- floor: the staged diff ----------

def git(*args):
    return subprocess.run(["git", *args], cwd=repo(), capture_output=True, text=True,
                          encoding="utf-8", errors="replace").stdout


def staged_files(rng=None):
    out = git("diff", "--name-status", rng) if rng else git("diff", "--cached", "--name-status")
    rows = []
    for line in out.splitlines():
        parts = line.split("\t")
        if len(parts) >= 2:
            rows.append((parts[0][0], parts[-1]))
    return rows


def numstat(rel, rng=None):
    out = git("diff", "--numstat", rng, "--", rel) if rng else git("diff", "--cached", "--numstat", "--", rel)
    for line in out.splitlines():
        a, d, _ = (line.split("\t") + ["", ""])[:3]
        if a.isdigit() and d.isdigit():
            return int(a), int(d)
    return 0, 0


def old_lines(rel, rng=None):
    ref = (rng.split("..")[0] if rng else "HEAD") + ":" + rel
    return len(git("show", ref).splitlines())


def added_text(rel, rng=None):
    out = git("diff", rng, "--", rel) if rng else git("diff", "--cached", "--", rel)
    return "\n".join(line[1:] for line in out.splitlines() if line.startswith("+") and not line.startswith("+++"))


def staged(rng=None):
    """Findings for the staged diff (or a commit range): list of deny dicts with the file in `path`."""
    cfg = project.get("guard.rewrite", {}) or {}
    skip = cfg.get("skip", []) or []
    override = os.environ.get(cfg.get("override_env") or "ALLOW_REWRITE") == "1"
    found = []
    for status, rel in staged_files(rng):
        low = rel.lower()
        if status == "M" and not override and not starts(low, skip):
            before = old_lines(rel, rng)
            _, removed = numstat(rel, rng)
            if before >= int(cfg.get("min_lines", 20)) and removed / max(before, 1) > float(cfg.get("max_removed_share", .8)):
                found.append(dict(deny("edit-lines-only", f"{rel}: {removed} of {before} old lines replaced, a whole-file "
                                       "rewrite. Change only the needed lines, or set ALLOW_REWRITE=1 for a real "
                                       "rewrite."), path=rel))
        if status in "AMR":
            r = rule_run_lock(low)
            if r:
                found.append(dict(r, path=rel))
            if secrets_on():
                if is_secret_path(rel):
                    found.append(dict(deny("secrets", f"{rel} is a secret file; keep it untracked (.gitignore)."), path=rel))
                elif rule_secret_text(added_text(rel, rng)):
                    found.append(dict(deny("secrets", f"{rel} adds a key-shaped string."), path=rel))
    return found


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    if argv[0] == "--staged":
        rng = argv[argv.index("--range") + 1] if "--range" in argv else None
        found = staged(rng)
        for f in found:
            print(f"DENY {f['reason']}")
        if not found:
            print("check --staged: ok")
        return 1 if found else 0
    if argv[0] == "--json":
        try:
            action = json.loads(sys.stdin.read() or "{}")
        except ValueError:
            action = {}
        res = check(action)
        print(json.dumps(res))
        return 2 if res["decision"] == "deny" else 0
    kind, rest = argv[0], argv[1:]
    action = {"kind": kind}
    if kind == "shell":
        action["command"] = " ".join(rest)
    elif kind == "spawn":
        action["agent"] = rest[0] if rest else ""
    else:
        action["path"] = rest[0] if rest else ""
    res = check(action)
    print(res["decision"] + (f" {res['reason']}" if res["reason"] else ""))
    return 2 if res["decision"] == "deny" else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
