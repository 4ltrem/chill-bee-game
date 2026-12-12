#!/usr/bin/env python3
"""Install the portable workspace into a repo for one agent tool.

    python -I install.py --target claude-code|kilo|codex|generic [--dest DIR] [--extras] [--force] [--no-verify]
    python -I install.py --regenerate [--dest DIR]      rebuild the agent files from roles/ (after a role changes)

Copies core/ to DIR (default: the current folder), installs floor/git-hooks/pre-commit as .githooks/pre-commit and
points git at it, sets `agent_tool` in _tools/project.json, then GENERATES the adapter's files from core: agent
files from roles/*.md, skills from .agents/skills/, hook configs that call _tools/hook_shim.py. Nothing in an
adapter is hand-copied per role, so the targets cannot drift apart. --extras (claude-code only) adds the usage
logging, plan budget gate and status line from adapters/claude-code/extras/. Existing files are kept unless
--force (project.json and the memory folder are never overwritten). Ends by running verify.py for the target.
Standard library only.
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
CORE, FLOOR, ADAPTERS = HERE / "core", HERE / "floor", HERE / "adapters"
TARGETS = ("claude-code", "kilo", "codex", "generic")
KEEP = ("_tools/project.json", "_meta/memory/")   # owner data: never overwritten
CLAUDE_TOOLS = {"read": "Read", "search": "Grep, Glob", "write": "Write", "edit": "Edit", "shell": "Bash",
                "web-search": "WebSearch", "web-fetch": "WebFetch", "image-read": ""}
KILO_PERMS = {"write": "edit", "edit": "edit", "shell": "bash", "web-fetch": "webfetch", "web-search": "websearch"}
GITIGNORE = ["_meta/usage/", "_meta/sessions/*/session.jsonl", "_meta/sessions/*/subagents/",
             "_meta/sessions/*/manifest.json", "_meta/sessions/runs/", "reports/_runs/",
             ".claude/settings.local.json", "__pycache__/", ".agent-install.json"]


def front(text):
    """(frontmatter dict, body) of a Markdown file with --- frontmatter."""
    m = re.match(r"---\n(.*?)\n---\n?(.*)", text, re.S)
    if not m:
        return {}, text
    fm = {}
    for line in m.group(1).splitlines():
        if ":" in line:
            k, v = line.split(":", 1)
            fm[k.strip()] = v.strip()
    return fm, m.group(2).strip() + "\n"


def roles(dest):
    out = []
    for p in sorted((dest / "roles").glob("*.md")):
        fm, body = front(p.read_text(encoding="utf-8"))
        caps = [c.strip() for c in fm.get("capabilities", "").split(",") if c.strip()]
        out.append((fm.get("name", p.stem), fm.get("description", ""), caps, fm.get("tier", "standard"), body))
    return out


def copy_tree(src, dest, force, log):
    for p in sorted(src.rglob("*")):
        if p.is_dir() or "__pycache__" in p.parts:
            continue
        rel = p.relative_to(src).as_posix()
        target = dest / rel
        keep = any(rel == k or rel.startswith(k) for k in KEEP)
        if target.exists() and (keep or not force):
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(p, target)
        log.append(rel)


def write(path, text, log, dest):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8", newline="\n")
    log.append(path.relative_to(dest).as_posix())


def model_for(dest, tool, tier):
    try:
        cfg = json.loads((dest / "_tools" / "project.json").read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return ""
    return (cfg.get("models", {}).get(tool, {}) or {}).get(tier, "")


# ---------------------------------------------------------------------------------------------- adapter generators
def claude_code(dest, extras, log):
    shutil.copy2(ADAPTERS / "claude-code" / "CLAUDE.md.in", dest / "CLAUDE.md")   # .in: not a doc until installed
    log.append("CLAUDE.md")
    settings = json.loads((ADAPTERS / "claude-code" / "settings.json").read_text(encoding="utf-8"))
    if extras:
        add = json.loads((ADAPTERS / "claude-code" / "settings.extras.json").read_text(encoding="utf-8"))
        settings["statusLine"] = add["statusLine"]
        for event, groups in add["hooks"].items():
            settings["hooks"].setdefault(event, []).extend(groups)
        for p in sorted((ADAPTERS / "claude-code" / "extras").rglob("*")):
            if p.is_file() and "__pycache__" not in p.parts:
                rel = p.relative_to(ADAPTERS / "claude-code" / "extras")
                target = dest / "_tools" / rel
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(p, target)
                log.append(f"_tools/{rel.as_posix()}")
    write(dest / ".claude" / "settings.json", json.dumps(settings, indent=2) + "\n", log, dest)
    local = dest / ".claude" / "settings.local.json"
    data = {}
    if local.is_file():
        try:
            data = json.loads(local.read_text(encoding="utf-8"))
        except ValueError:
            data = {}
    data["autoMemoryDirectory"] = (dest / "_meta" / "memory").resolve().as_posix()
    write(local, json.dumps(data, indent=2) + "\n", log, dest)
    for name, desc, caps, tier, body in roles(dest):
        tools = ", ".join(t for t in (CLAUDE_TOOLS.get(c, "") for c in caps) if t)
        model = model_for(dest, "claude-code", tier)
        text = (f"---\nname: {name}\ndescription: {desc}\ntools: {tools}\n" + (f"model: {model}\n" if model else "")
                + f"---\n\n<!-- generated by install.py from roles/{name}.md; edit the role, then install.py --regenerate -->\n\n{body}")
        write(dest / ".claude" / "agents" / f"{name}.md", text, log, dest)
    for skill in sorted((dest / ".agents" / "skills").iterdir()):
        if skill.is_dir():
            target = dest / ".claude" / "skills" / skill.name
            if target.exists():
                shutil.rmtree(target)
            shutil.copytree(skill, target)
            log.append(f".claude/skills/{skill.name}/")


def kilo(dest, extras, log):
    write(dest / ".kilo" / "plugin" / "guard.ts", (ADAPTERS / "kilo" / "plugin" / "guard.ts").read_text(encoding="utf-8"),
          log, dest)
    if not (dest / "kilo.jsonc").exists():
        write(dest / "kilo.jsonc", (ADAPTERS / "kilo" / "kilo.jsonc").read_text(encoding="utf-8"), log, dest)
    for name, desc, caps, tier, body in roles(dest):
        perms = {p: ("allow" if any(KILO_PERMS.get(c) == p for c in caps) else "deny")
                 for p in ("edit", "bash", "webfetch", "websearch")}
        model = model_for(dest, "kilo", tier)
        lines = [f"description: {desc}", "mode: subagent"] + ([f"model: {model}"] if model else []) \
            + ["permission:"] + [f"  {k}: {v}" for k, v in perms.items()]
        text = ("---\n" + "\n".join(lines) + "\n---\n\n"
                f"<!-- generated by install.py from roles/{name}.md; edit the role, then install.py --regenerate -->\n\n{body}")
        write(dest / ".kilo" / "agents" / f"{name}.md", text, log, dest)


def toml_str(s):
    return '"""\n' + s.replace("\\", "\\\\").replace('"""', '\\"\\"\\"') + '"""'


def codex(dest, extras, log):
    write(dest / ".codex" / "hooks.json", (ADAPTERS / "codex" / "hooks.json").read_text(encoding="utf-8"), log, dest)
    for name, desc, caps, tier, body in roles(dest):
        model = model_for(dest, "codex", tier)
        text = (f"# generated by install.py from roles/{name}.md; edit the role, then install.py --regenerate\n"
                f"name = {json.dumps(name)}\ndescription = {json.dumps(desc)}\n" + (f"model = {json.dumps(model)}\n" if model else "")
                + f"developer_instructions = {toml_str(body)}\n")
        write(dest / ".codex" / "agents" / f"{name}.toml", text, log, dest)


def generic(dest, extras, log):
    pass


GENERATORS = {"claude-code": claude_code, "kilo": kilo, "codex": codex, "generic": generic}


# ---------------------------------------------------------------------------------------------- install
def set_agent_tool(dest, target):
    p = dest / "_tools" / "project.json"
    cfg = json.loads(p.read_text(encoding="utf-8"))
    if cfg.get("agent_tool") != target:
        cfg["agent_tool"] = target
        p.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8", newline="\n")


def gitignore(dest, log):
    p = dest / ".gitignore"
    have = p.read_text(encoding="utf-8").splitlines() if p.is_file() else []
    add = [g for g in GITIGNORE if g not in have]
    if add:
        p.write_text("\n".join(have + add).strip() + "\n", encoding="utf-8", newline="\n")
        log.append(".gitignore")


def hook(dest, log):
    target = dest / ".githooks" / "pre-commit"
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(FLOOR / "git-hooks" / "pre-commit", target)
    shutil.copy2(FLOOR / "ci.example.yml", dest / ".githooks" / "ci.example.yml")
    try:
        os.chmod(target, 0o755)
    except OSError:
        pass
    log += [".githooks/pre-commit", ".githooks/ci.example.yml"]
    if not (dest / ".git").exists():
        subprocess.run(["git", "init", "-q"], cwd=dest, check=False)   # a new project: the floor needs a repo
    if (dest / ".git").exists():
        subprocess.run(["git", "config", "core.hooksPath", ".githooks"], cwd=dest, check=False)


def install(target, dest, extras=False, force=False):
    log = []
    copy_tree(CORE, dest, force, log)
    hook(dest, log)
    gitignore(dest, log)
    set_agent_tool(dest, target)
    GENERATORS[target](dest, extras, log)
    (dest / ".agent-install.json").write_text(json.dumps({"target": target, "extras": extras}) + "\n", encoding="utf-8")
    return log


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--target", choices=TARGETS)
    ap.add_argument("--dest", default=".")
    ap.add_argument("--extras", action="store_true", help="claude-code only: usage logging, budget gate, status line")
    ap.add_argument("--force", action="store_true", help="overwrite existing files (never project.json or memory)")
    ap.add_argument("--regenerate", action="store_true", help="rebuild the installed target's agent files from roles/")
    ap.add_argument("--no-verify", action="store_true")
    a = ap.parse_args(argv)
    dest = Path(a.dest).resolve()
    if a.regenerate:
        info = json.loads((dest / ".agent-install.json").read_text(encoding="utf-8"))
        log = []
        GENERATORS[info["target"]](dest, info.get("extras", False), log)
        print(f"regenerated {len(log)} file(s) for {info['target']}")
        return 0
    if not a.target:
        ap.error("--target is required")
    if a.extras and a.target != "claude-code":
        ap.error("--extras is for claude-code only (the usage data is Claude plan data)")
    dest.mkdir(parents=True, exist_ok=True)
    log = install(a.target, dest, a.extras, a.force)
    print(f"installed {len(log)} file(s) for {a.target} into {dest}")
    if a.no_verify:
        return 0
    return subprocess.run([sys.executable, "-I", str(HERE / "verify.py"), "--target", a.target, "--dest", str(dest)]).returncode


if __name__ == "__main__":
    sys.exit(main())
