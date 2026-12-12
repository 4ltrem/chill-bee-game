"""Tests for approve_spec.py on temp copies. Run: python -I _tools/test_approve_spec.py"""
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import approve_spec as a

SPEC = "---\nauthor: orchestrator\ntype: spec\nstatus: draft\nversion: 0.5\n---\n# Body\nstatus: draft stays\n"


def run(*args: str) -> subprocess.CompletedProcess:
    return subprocess.run([sys.executable, "-I", str(HERE / "approve_spec.py"), *args], capture_output=True, text=True)


def main() -> int:
    with tempfile.TemporaryDirectory() as d:
        p = Path(d) / "spec.md"
        p.write_text(SPEC, encoding="utf-8")
        r = run(str(p), "--designer-said", "yes, build it")
        assert r.returncode == 0, r.stdout + r.stderr
        t = p.read_text(encoding="utf-8")
        assert t.startswith('---\nauthor: orchestrator\ntype: spec\nstatus: approved\napproved: '), t
        assert '\ndesigner: "yes, build it"\nversion: 0.5\n---\n# Body\nstatus: draft stays\n' in t, t
        # idempotent: a second approval replaces the lines, never duplicates
        a.approve(p, "again", today="2026-01-02")
        t = p.read_text(encoding="utf-8")
        assert t.count("approved:") == 1 and t.count("designer:") == 1 and "approved: 2026-01-02" in t, t
        # refusals leave the file alone
        q = Path(d) / "bad.md"
        q.write_text(SPEC, encoding="utf-8")
        assert run(str(q), "--designer-said", "  ").returncode == 1
        assert run(str(q), "--designer-said", 'say "x"').returncode == 1
        assert run(str(Path(d) / "none.md"), "--designer-said", "x").returncode == 1
        q.write_text("no frontmatter\n", encoding="utf-8")
        assert run(str(q), "--designer-said", "x").returncode == 1
        assert q.read_text(encoding="utf-8") == "no frontmatter\n"
    print("test_approve_spec: all passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
