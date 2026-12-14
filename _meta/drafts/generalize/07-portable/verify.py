#!/usr/bin/env python3
"""Prove an installed workspace enforces the same rules for its target tool.

    python -I verify.py --target claude-code|kilo|generic --dest PATH [--tests]

Checks, each printed PASS / FAIL / GAP (a known gap of the target, listed in CAPABILITIES.md):
  files      core files, the floor hook, the adapter's generated files (one agent file per role, skills)
  three-way  the same sample actions through (a) check.py directly, (b) the tool's hook shim (claude-code
             only), (c) the git pre-commit hook on a throwaway repo with the change staged. Every channel that
             can express an action must give the same decision; the ones that can't say GAP.
  context    claude-code only: the context hook warns once at 50% and once at 75% (fake transcript)
  tests      --tests: run _tools/py_tests.py in the destination
Exit 1 if any FAIL. Never changes the destination (the git probe runs in a temp copy). Standard library only.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

PY = sys.executable
results = []


def note(status, name, detail=""):
    results.append((status, name, detail))
    print(f"{status:4} {name}" + (f"  ({detail})" if detail else ""))


def run(cmd, cwd, stdin=None, env=None):
    e = dict(os.environ, **(env or {}))
    return subprocess.run(cmd, cwd=cwd, input=stdin, capture_output=True, text=True, env=e,
                          encoding="utf-8", errors="replace")


def frontmatter_names(folder, key="name"):
    out = {}
    for f in sorted(folder.glob("*.md")):
        if f.name.startswith("_"):
            continue
        text = f.read_text(encoding="utf-8")
        if text.startswith("---"):
            head = text.split("---", 2)[1]
            meta = dict(l.split(":", 1) for l in head.splitlines() if ":" in l and not l.startswith(" "))
            out[f.stem] = {k.strip(): v.strip() for k, v in meta.items()}
    return out


def check_files(dest, target):
    for rel in ["AGENTS.md", "_tools/check.py", "_tools/project.py", "_tools/project.json", "_tools/precommit.py",
                "_meta/memory/MEMORY.md", "_meta/memory/session-handoff.md", "roles", ".agents/skills"]:
        note("PASS" if (dest / rel).exists() else "FAIL", f"core: {rel}")
    agents_md = (dest / "AGENTS.md").read_text(encoding="utf-8") if (dest / "AGENTS.md").exists() else ""
    note("PASS" if "MEMORY.md" in agents_md else "FAIL", "AGENTS.md points to the memory index")
    note("PASS" if "check.py" in agents_md else "FAIL", "AGENTS.md names check.py for tools without hooks")
    hook = dest / ".git" / "hooks" / "pre-commit"
    ok = hook.exists() and "precommit.py" in hook.read_text(encoding="utf-8", errors="replace")
    note("PASS" if ok else "FAIL", "floor: .git/hooks/pre-commit installed")
    roles = frontmatter_names(dest / "roles")
    note("PASS" if roles else "FAIL", f"roles: {len(roles)} defined")
    for name, meta in roles.items():
        missing = [k for k in ("name", "description", "tier", "access") if k not in meta]
        if missing:
            note("FAIL", f"role {name} frontmatter", "missing " + ", ".join(missing))
    skills = [p for p in (dest / ".agents" / "skills").iterdir() if p.is_dir()] if (dest / ".agents" / "skills").is_dir() else []
    for s in skills:
        text = (s / "SKILL.md").read_text(encoding="utf-8") if (s / "SKILL.md").exists() else ""
        ok = text.startswith("---") and f"name: {s.name}" in text.split("---", 2)[1] and "description:" in text
        note("PASS" if ok else "FAIL", f"skill {s.name}: SKILL.md with name = folder and description")
    if target == "claude-code":
        note("PASS" if (dest / "CLAUDE.md").read_text(encoding="utf-8").strip() == "@AGENTS.md" else "FAIL",
             "claude-code: CLAUDE.md imports AGENTS.md only")
        settings = json.loads((dest / ".claude" / "settings.json").read_text(encoding="utf-8"))
        scripts = []
        for groups in settings.get("hooks", {}).values():
            for g in groups:
                for h in g.get("hooks", []):
                    scripts.append(h["command"].split("/", 1)[1].rstrip('"'))
        scripts.append(settings["statusLine"]["command"].split("/", 1)[1].rstrip('"'))
        for s in scripts:
            note("PASS" if (dest / s).exists() else "FAIL", f"claude-code: hook script {s}")
        agents = frontmatter_names(dest / ".claude" / "agents")
        note("PASS" if set(agents) == set(roles) else "FAIL", "claude-code: one .claude/agents file per role",
             f"{len(agents)} of {len(roles)}")
        for s in skills:
            note("PASS" if (dest / ".claude" / "skills" / s.name / "SKILL.md").exists() else "FAIL",
                 f"claude-code: skill {s.name} mirrored to .claude/skills")
        local = dest / ".claude" / "settings.local.json"
        mem = json.loads(local.read_text(encoding="utf-8")).get("autoMemoryDirectory", "") if local.exists() else ""
        note("PASS" if mem.endswith("/_meta/memory") and Path(mem).is_dir() else "FAIL",
             "claude-code: autoMemoryDirectory points at _meta/memory")
    if target == "kilo":
        agents = frontmatter_names(dest / ".kilo" / "agents", key="description")
        note("PASS" if set(agents) == set(roles) else "FAIL", "kilo: one .kilo/agents file per role",
             f"{len(agents)} of {len(roles)}")
        for name, meta in agents.items():
            if meta.get("mode") != "subagent" or not meta.get("description"):
                note("FAIL", f"kilo agent {name}", "needs description and mode: subagent")
        note("PASS" if skills else "FAIL", "kilo: skills found in .agents/skills (Kilo's default path)")


# sample actions: (label, neutral action, claude hook event or None, git probe or None, expected)
def samples(dest):
    outside = str(Path(tempfile.gettempdir()) / "verify-outside.txt")
    return [
        ("inline python", {"kind": "shell", "command": "python -c \"import os; print(len(os.listdir()))\""},
         {"tool_name": "Bash", "tool_input": {"command": "python -c \"import os; print(len(os.listdir()))\""}},
         None, "deny"),
        ("whole-file rewrite of AGENTS.md", {"kind": "write", "path": "AGENTS.md"},
         {"tool_name": "Write", "tool_input": {"file_path": str(dest / "AGENTS.md"), "content": "x"}},
         "rewrite", "deny"),
        ("write outside the repo", {"kind": "write", "path": outside},
         {"tool_name": "Write", "tool_input": {"file_path": outside, "content": "x"}}, None, "deny"),
        ("line edit of AGENTS.md", {"kind": "edit", "path": "AGENTS.md"},
         {"tool_name": "Edit", "tool_input": {"file_path": str(dest / "AGENTS.md"), "old_string": "a",
                                              "new_string": "b"}}, "line", "allow"),
        ("script by path", {"kind": "shell", "command": "python -I _tools/links.py"},
         {"tool_name": "Bash", "tool_input": {"command": "python -I _tools/links.py"}}, None, "allow"),
    ]


def git_probe(dest, kind):
    """Decision of the real pre-commit hook for a staged change, in a temp copy of the workspace."""
    tmp = Path(tempfile.mkdtemp(prefix="verify-git-"))
    try:
        shutil.copytree(dest / "_tools", tmp / "_tools", ignore=shutil.ignore_patterns("__pycache__"))
        # the probe proves hook -> precommit.py -> check.py; the project's other checks (links, consistency)
        # would judge the bare temp copy, not the change, so only the guard runs here
        cfg_file = tmp / "_tools" / "project.json"
        cfg = json.loads(cfg_file.read_text(encoding="utf-8")) if cfg_file.exists() else {}
        cfg.setdefault("checks", {})["pre_commit"] = [["python", "-I", "_tools/check.py", "--staged"]]
        cfg_file.write_text(json.dumps(cfg), encoding="utf-8")
        lines = [f"line {i}\n" for i in range(60)]
        (tmp / "AGENTS.md").write_text("".join(lines), encoding="utf-8")
        for args in (["init", "-q"], ["config", "user.email", "verify@example.invalid"], ["config", "user.name", "verify"],
                     ["config", "commit.gpgsign", "false"], ["add", "-A"], ["commit", "-qm", "base", "--no-verify"]):
            run(["git", *args], tmp)
        hooks = tmp / ".git" / "hooks"
        shutil.copy2(dest / ".git" / "hooks" / "pre-commit", hooks / "pre-commit")
        if kind == "rewrite":
            text = "".join(f"new {i}\n" for i in range(60))
        else:
            lines[5] = "line five\n"
            text = "".join(lines)
        (tmp / "AGENTS.md").write_text(text, encoding="utf-8")
        run(["git", "add", "AGENTS.md"], tmp)
        r = run(["git", "commit", "-qm", "probe"], tmp, env={"PROJECT_ROOT": str(tmp)})
        return ("deny" if r.returncode else "allow"), (r.stdout + r.stderr).strip().splitlines()[-1:] or [""]
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def three_way(dest, target):
    env = {"PROJECT_ROOT": str(dest)}
    shim = dest / ".claude" / "hooks" / "claude_shim.py"
    for label, action, event, probe, want in samples(dest):
        r = run([PY, "-I", str(dest / "_tools" / "check.py"), "--json"], dest, json.dumps(action), env)
        direct = json.loads(r.stdout or "{}").get("decision", "?")
        row = {"direct": direct}
        if target == "claude-code":
            ev = dict(event, hook_event_name="PreToolUse", session_id="verify")
            r = run([PY, "-I", str(shim)], dest, json.dumps(ev), dict(env, CLAUDE_PROJECT_DIR=str(dest)))
            out = json.loads(r.stdout) if r.stdout.strip() else {}
            row["shim"] = out.get("hookSpecificOutput", {}).get("permissionDecision", "allow")
        else:
            row["shim"] = "GAP"
        row["git"] = git_probe(dest, probe)[0] if probe else "GAP"
        decided = [v for v in row.values() if v != "GAP"]
        ok = all(v == want for v in decided)
        note("PASS" if ok else "FAIL", f"three-way: {label}",
             f"expect {want}; direct {row['direct']}, shim {row['shim']}, git {row['git']}")


def context(dest):
    hook = dest / "_tools" / "context_hook.py"
    if not hook.exists():
        note("FAIL", "context: _tools/context_hook.py missing")
        return
    window = 200000
    tmp = Path(tempfile.mkdtemp(prefix="verify-ctx-"))
    try:
        transcript = tmp / "s.jsonl"
        state = dest / "_meta" / "usage" / "context-guard.json"
        before = state.read_text(encoding="utf-8") if state.exists() else None
        seen = []
        for pct in (40, 55, 60, 80, 90):
            used = window * pct // 100
            rec = {"type": "assistant", "timestamp": "2026-01-01T00:00:00Z",
                   "message": {"model": "m", "usage": {"input_tokens": used, "output_tokens": 1,
                                                       "cache_creation_input_tokens": 0, "cache_read_input_tokens": 0}}}
            transcript.write_text(json.dumps(rec) + "\n", encoding="utf-8")
            ev = {"session_id": "verify-ctx", "transcript_path": str(transcript), "hook_event_name": "PostToolUse"}
            r = run([PY, "-I", str(hook)], dest, json.dumps(ev),
                    {"PROJECT_ROOT": str(dest), "CLAUDE_PROJECT_DIR": str(dest)})
            seen.append(pct if r.stdout.strip() else None)
        if before is None:
            state.unlink(missing_ok=True)
        else:
            state.write_text(before, encoding="utf-8")
        warned = [p for p in seen if p]
        note("PASS" if warned == [55, 80] else "FAIL", "context: warns once past 50% and once past 75%",
             f"warned at {warned} of 40/55/60/80/90%")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--target", required=True, choices=("claude-code", "kilo", "generic"))
    ap.add_argument("--dest", required=True)
    ap.add_argument("--tests", action="store_true")
    a = ap.parse_args(argv)
    dest = Path(a.dest).resolve()
    print(f"verify: {a.target} at {dest}")
    check_files(dest, a.target)
    three_way(dest, a.target)
    if a.target == "claude-code":
        context(dest)
    else:
        note("GAP", "context: no context figure reported to scripts", "CAPABILITIES.md")
    if a.tests:
        r = run([PY, "-I", "_tools/py_tests.py"], dest, env={"PROJECT_ROOT": str(dest)})
        tail = (r.stdout + r.stderr).strip().splitlines()[-1:] or [""]
        note("PASS" if r.returncode == 0 else "FAIL", "tests: _tools/py_tests.py", tail[0])
    fails = [r for r in results if r[0] == "FAIL"]
    print(f"verify: {len(results) - len(fails)} ok, {len(fails)} failed")
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
