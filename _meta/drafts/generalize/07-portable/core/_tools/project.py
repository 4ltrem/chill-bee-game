#!/usr/bin/env python3
"""Project settings: every name a script needs that belongs to this project, read from `_tools/project.json`.

    import project
    project.get("paths.memory", "_meta/memory")
    project.path("paths.handoff")      # absolute Path under the repo root

DEFAULTS below are the package's starting values; `project.json` overrides any key (deep merge).
The repo root is the parent of `_tools/`, or `$PROJECT_ROOT` when set (tests use that).
Standard library only.
"""
import copy
import json
import os
from pathlib import Path

DEFAULTS = {
    "project": {"name": "", "summary": "", "source_of_truth": "SPEC.md", "owner": "the owner",
                "main_branch": "main", "timezone": "UTC"},
    "paths": {
        "memory": "_meta/memory",
        "memory_index": "_meta/memory/MEMORY.md",
        "handoff": "_meta/memory/session-handoff.md",
        "drafts": "_meta/drafts",
        "sessions": "_meta/sessions",
        "learnings": "_meta/learnings",
        "usage": "_meta/usage",
        "runlog_csv": "_meta/agent-runs.csv",
        "runlog_md": "_meta/agent-runs.md",
        "throwaway": "_runs",
        "roles": "roles",
        "skills": ".agents/skills",
        "templates": "_templates",
        "reports": "reports",
    },
    "guard": {
        "whole_file_ok": ["_meta/memory/"],
        "outside_repo_ok": ["/.claude/plans/"],
        "rewrite": {"min_lines": 20, "max_removed_share": 0.8, "skip": ["_meta/memory/"],
                    "override_env": "ALLOW_REWRITE"},
        "run_lock": {"path": "_meta/usage/run.lock", "protects": [], "stale_hours": 12},
        "restricted_scripts": {"scripts": [], "allowed_roles": ["script-runner"]},
        "no_publish": [],
        "secrets": {"enabled": False, "read": [".env", ".env.*", "*.pem", "*.key"],
                    "key_pattern": r"(?:sk|pk|rk|ghp|gho|xox[abp])[-_][A-Za-z0-9_\-]{16,}"},
    },
    "context": {"window": 200000, "warn_at": [50, 75]},
    "models": {"cheap": {}, "standard": {}, "strong": {}},
    "checks": {"pre_commit": [["python", "-I", "_tools/check.py", "--staged"],
                              ["python", "-I", "_tools/links.py"]],
               "ci": [["python", "-I", "_tools/py_tests.py"]]},
    "commit": {"attribution": ""},
}

_cache = None


def root():
    env = os.environ.get("PROJECT_ROOT")
    return Path(env).resolve() if env else Path(__file__).resolve().parent.parent


ROOT = root()


def _merge(base, over):
    for k, v in over.items():
        if isinstance(v, dict) and isinstance(base.get(k), dict):
            _merge(base[k], v)
        else:
            base[k] = v
    return base


def reset():
    """Forget the cached settings and re-read the root (tests call this after setting PROJECT_ROOT)."""
    global _cache, ROOT
    _cache, ROOT = None, root()


def load():
    global _cache
    if _cache is None:
        data = copy.deepcopy(DEFAULTS)
        f = root() / "_tools" / "project.json"
        if f.is_file():
            raw = json.loads(f.read_text(encoding="utf-8"))
            raw = {k: v for k, v in raw.items() if not k.startswith("//")}
            _merge(data, raw)
        _cache = data
    return _cache


def get(key, default=None):
    node = load()
    for part in key.split("."):
        if not isinstance(node, dict) or part not in node:
            return default
        node = node[part]
    return node


def path(key, default=None):
    v = get(key, default)
    return root() / v if v is not None else None


def headless():
    return os.environ.get("AGENT_HEADLESS") == "1"


if __name__ == "__main__":
    print(json.dumps(load(), indent=1))
