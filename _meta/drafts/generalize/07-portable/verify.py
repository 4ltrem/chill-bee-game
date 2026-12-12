#!/usr/bin/env python3
"""Prove an installed workspace enforces the same rules for its agent tool. Exit 1 on any failure.

    python -I verify.py --target claude-code|kilo|codex|generic [--dest DIR]

Checks, all through the real entry points (scripts run as subprocesses from DIR):
  1. files: AGENTS.md, the memory index, check.py, the pre-commit hook, and the target's generated files (one
     agent file per role, the hook config).
  2. three ways: each sample action goes to check.py directly, through hook_shim.py with the target's hook JSON
     (where the target has hooks), and through the git pre-commit hook on a staged change in a scratch repo
     under DIR/reports/_runs/verify-git/. The decisions must agree; a way the target or the floor cannot see
     is "n/a", never a pass.
  3. context: the guard warns at 50% and 75% (neutral call), and through the shim from a sample transcript where
     the target's transcript can be read.
  4. docs: links.py and consistency.py pass on the fresh install.
Prints one table. Standard library only.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import uuid
from pathlib import Path

PY = [sys.executable, "-I"]
HOOKED = {"claude-code": "claude-code", "codex": "codex", "kilo": "kilo"}   # targets whose tool calls reach the shim


def run(cmd, cwd, stdin=None):
    p = subprocess.run(cmd, cwd=cwd, input=stdin, capture_output=True, text=True, encoding="utf-8", errors="replace")
    return p.returncode, (p.stdout or "") + (p.stderr or "")


def direct(dest, action):
    code, out = run(PY + ["_tools/check.py", "--action", json.dumps(action)], dest)
    try:
        return json.loads(out.strip().splitlines()[0])["decision"]
    except (ValueError, IndexError, KeyError):
        return f"error: {out[:80]}"


def hook_json(target, kind, value):
    """The target's own pre-action hook input for one sample action."""
    if target == "kilo":
        tool = {"shell": "bash", "write": "write", "edit": "edit"}[kind]
        args = {"command": value} if kind == "shell" else {"filePath": value}
        return {"tool": tool, "args": args}
    if target == "codex" and kind in ("write", "edit"):
        op = "Add" if kind == "write" else "Update"
        return {"hook_event_name": "PreToolUse", "tool_name": "apply_patch",
                "tool_input": {"input": f"*** Begin Patch\n*** {op} File: {value}\n+x\n*** End Patch"}}
    tool = {"shell": "Bash", "write": "Write", "edit": "Edit"}[kind]
    inp = {"command": value} if kind == "shell" else {"file_path": value}
    return {"hook_event_name": "PreToolUse", "tool_name": tool, "tool_input": inp}


def via_shim(dest, target, kind, value):
    if target not in HOOKED:
        return "n/a"
    code, out = run(PY + ["_tools/hook_shim.py", "--tool", HOOKED[target], "--event", "pre"], dest,
                    json.dumps(hook_json(target, kind, value)))
    out = out.strip()
    if not out:
        return "allow"
    try:
        data = json.loads(out.splitlines()[-1])
    except ValueError:
        return f"error: {out[:80]}"
    deny = (data.get("hookSpecificOutput", {}).get("permissionDecision") == "deny" or data.get("decision") == "deny"
            or data.get("permission") == "deny")
    return "deny" if deny else "allow"


# ---------------------------------------------------------------------------------------------- the git floor
def scratch_repo(dest):
    """A throwaway git repo under DIR/reports/_runs/verify-git/ holding a copy of the install, hook enabled."""
    repo = dest / "reports" / "_runs" / "verify-git"
    if repo.exists():
        shutil.rmtree(repo, onerror=lambda f, p, e: (os.chmod(p, 0o700), f(p)))
    ignore = shutil.ignore_patterns("reports", ".git", "__pycache__", "_usage")
    shutil.copytree(dest, repo, ignore=ignore)
    run(["git", "init", "-q"], repo)
    run(["git", "config", "user.email", "verify@example.invalid"], repo)
    run(["git", "config", "user.name", "verify"], repo)
    run(["git", "config", "core.hooksPath", ".githooks"], repo)
    long_file = repo / "_meta" / "drafts" / "long.md"
    long_file.parent.mkdir(parents=True, exist_ok=True)
    long_file.write_text("".join(f"line {i} of the original text\n" for i in range(30)), encoding="utf-8")
    run(["git", "add", "-A"], repo)
    code, out = run(["git", "commit", "-q", "-m", "baseline"], repo)
    return repo, code == 0, out


def floor_case(repo, change):
    """Stage one change, try to commit, undo it; 'deny' if the hook refused."""
    change(repo)
    run(["git", "add", "-A"], repo)
    code, out = run(["git", "commit", "-q", "-m", "case"], repo)
    if code == 0:
        run(["git", "reset", "-q", "--hard", "HEAD~1"], repo)
    else:
        run(["git", "reset", "-q", "--hard", "HEAD"], repo)
        run(["git", "clean", "-qfd"], repo)
    return "deny" if code else "allow"


def bad_script(repo):
    (repo / "_tools" / "count.sh").write_text('#!/bin/sh\npython -c "import os; print(len(os.listdir()))"\n',
                                              encoding="utf-8")


def rewrite(repo):
    (repo / "_meta" / "drafts" / "long.md").write_text("".join(f"new {i}\n" for i in range(30)), encoding="utf-8")


def line_edit(repo):
    p = repo / "_meta" / "drafts" / "long.md"
    p.write_text(p.read_text(encoding="utf-8").replace("line 3 of", "line three of"), encoding="utf-8")


# ---------------------------------------------------------------------------------------------- the checks
def files(dest, target):
    need = ["AGENTS.md", "CAPABILITIES.md", "_meta/memory/MEMORY.md", "_tools/check.py", "_tools/hook_shim.py",
            "_tools/runner.py", "_tools/project.json", ".githooks/pre-commit"]
    roles = sorted(p.stem for p in (dest / "roles").glob("*.md"))
    if target == "claude-code":
        need += ["CLAUDE.md", ".claude/settings.json", ".claude/settings.local.json", ".claude/skills/next/SKILL.md"]
        need += [f".claude/agents/{r}.md" for r in roles]
    elif target == "kilo":
        need += [".kilo/plugin/guard.ts", "kilo.jsonc"] + [f".kilo/agents/{r}.md" for r in roles]
    elif target == "codex":
        need += [".codex/hooks.json"] + [f".codex/agents/{r}.toml" for r in roles]
    missing = [n for n in need if not (dest / n).exists()]
    return not missing, f"{len(need) - len(missing)}/{len(need)} present" + (f"; missing {missing}" if missing else "")


def context(dest, target):
    cfg = json.loads((dest / "_tools" / "project.json").read_text(encoding="utf-8"))
    window = cfg.get("context", {}).get("window", 200000)
    key = "verify-" + uuid.uuid4().hex[:8]
    got = []
    for frac in (0.3, 0.51, 0.76, 0.8):
        _, out = run(PY + ["_tools/context_guard.py", "--used", str(int(window * frac)), "--key", key], dest)
        got.append("warn" if "Context is at" in out else "-")
    ok = got == ["-", "warn", "warn", "-"]
    detail = f"neutral 30/51/76/80%: {' '.join(got)}"
    if target in ("claude-code", "codex"):
        t = dest / "reports" / "_runs" / f"{key}.jsonl"
        t.parent.mkdir(parents=True, exist_ok=True)
        used = int(window * 0.6)
        line = ({"type": "assistant", "timestamp": "2026-01-01T00:00:00Z",
                 "message": {"id": "m1", "usage": {"input_tokens": used}}} if target == "claude-code"
                else {"type": "turn.completed", "usage": {"input_tokens": used}})
        t.write_text(json.dumps(line) + "\n", encoding="utf-8")
        data = {"hook_event_name": "PostToolUse", "session_id": key + "-t", "transcript_path": str(t)}
        _, out = run(PY + ["_tools/hook_shim.py", "--tool", target, "--event", "post"], dest, json.dumps(data))
        shim_ok = "additionalContext" in out
        ok = ok and shim_ok
        detail += f"; shim from transcript at 60%: {'warn' if shim_ok else 'no warning'}"
    else:
        detail += "; shim: n/a (this tool exposes no context use)"
    return ok, detail


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--target", required=True, choices=["claude-code", "kilo", "codex", "generic"])
    ap.add_argument("--dest", default=".")
    a = ap.parse_args(argv)
    dest = Path(a.dest).resolve()
    rows, failed = [], False

    ok, detail = files(dest, a.target)
    rows.append(("files", "PASS" if ok else "FAIL", detail))
    failed |= not ok

    outside = (Path(os.environ.get("TEMP") or "/tmp") / "verify-outside.txt").as_posix()
    existing = "AGENTS.md"
    cases = [
        ("inline code", "deny", {"kind": "shell", "command": 'python -c "print(1)"'}, ("shell", 'python -c "print(1)"'), bad_script),
        ("whole-file rewrite", "deny", {"kind": "write", "path": existing}, ("write", existing), rewrite),
        ("write outside repo", "deny", {"kind": "write", "path": outside}, ("write", outside), None),
        ("line edit", "allow", {"kind": "edit", "path": existing}, ("edit", existing), line_edit),
    ]
    repo, base_ok, base_out = scratch_repo(dest)
    rows.append(("floor baseline commit", "PASS" if base_ok else "FAIL",
                 "hook passes a clean install" if base_ok else base_out.strip()[-200:]))
    failed |= not base_ok
    table = []
    for name, want, action, (kind, value), change in cases:
        d = direct(dest, action)
        s = via_shim(dest, a.target, kind, value)
        f = floor_case(repo, change) if (change and base_ok) else "n/a"
        seen = [x for x in (d, s, f) if x != "n/a"]
        ok = all(x == want for x in seen)
        table.append((name, want, d, s, f, "PASS" if ok else "FAIL"))
        failed |= not ok

    ok, detail = context(dest, a.target)
    rows.append(("context guard", "PASS" if ok else "FAIL", detail))
    failed |= not ok
    for script in ("links.py", "consistency.py"):
        code, out = run(PY + [f"_tools/{script}"], dest)
        rows.append((script, "PASS" if code == 0 else "FAIL", (out.strip().splitlines() or [""])[-1][:160]))
        failed |= code != 0
    shutil.rmtree(repo, ignore_errors=True)

    print(f"verify --target {a.target} ({dest})\n")
    print("| case | expected | check.py | hook shim | git floor | result |\n|---|---|---|---|---|---|")
    for r in table:
        print("| " + " | ".join(r) + " |")
    print("\n| check | result | detail |\n|---|---|---|")
    for r in rows:
        print("| " + " | ".join(r) + " |")
    print("\nFAIL" if failed else "\nPASS")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
