# Build contract for 07-portable (session 3)

Internal brief for the porting agents. Not part of the package. Read this whole file before writing anything.

## Package layout

`_meta/drafts/generalize/07-portable/` is laid out like a repo root:

```
core/        copied to the target repo root for every tool (AGENTS.md, _tools/, .agents/skills/, roles/, _templates/, _meta/...)
floor/       git-hooks/pre-commit, ci.example.yml
adapters/claude-code/   files only Claude Code reads (.claude/..., CLAUDE.md, hook shim, transcript parsers)
adapters/kilo/          files only Kilo reads
adapters/generic/       README only
install.py, verify.py, SETUP.md   (owned by the main session)
```

An adapter holds **no logic** beyond translating a tool's input format into the core's neutral call. Anything two adapters would need goes in core.

## Hard rules for every ported file

1. **Copy, then change only what has to change.** Start from the original in `_tools/` (or `.claude/...`); keep its structure, names, docstring shape and comments. Keep comments that explain a guard's or rule's reason, and re-cite them as `(04-learnings §<theme>, L<n>)` using `_meta/drafts/generalize/04-learnings.md`.
2. **No domain strings.** No game, Godot, bee, Chill Bee, GDD, persona names (Rex, Doris, Bob, Patricia, Quinn, William, Clara, Vera, Ruth, Martin, Gerard, Terry, Connie, Andrew, Milo), course names, machine paths, URLs to artifacts, dates of this project's events, `CHILLBEE_*`. Everything project-specific is read from `_tools/project.json` through `project.py` (below). Role ids are neutral: `script-runner`, `doc-auditor`, `critic`, `maker`, `researcher`, `hiring-manager`, optional `compliance-critic`, `qa-verifier`.
3. **No personal data**: no names, emails, machine paths, time zones of the owner.
4. **Standard library only** (Pillow allowed only where the original used it, and the script must say so and fail with a clear message if it's missing).
5. **Hooks never break a session.** Keep fail-open where the original had it; where it didn't, say so in the docstring.
6. **Tool-neutral wording** in messages: "the structured question tool if there is one, else numbered options"; "start a fresh session" not "/clear"; "the script-runner role" not "Rex"; "dispatch a subagent" not "Agent tool".
7. Env var for headless loop agents: `AGENT_HEADLESS=1` (was `CHILLBEE_HEADLESS`). Env var naming the role a process runs as: `AGENT_ROLE` (set by `agent_runner` for loop agents; the Claude shim maps hook `agent_type` to it).
8. **Do not edit `core/_tools/project.json`, `project.py`, `check.py`** (main session owns them). If you need config keys, write them as a JSON fragment to `07-portable/_keys/<your-group>.json` with a one-line comment per key in a sibling `.md`; the main session merges them. Read config only via `project.get("a.b.c", default)`.
9. Write only under your assigned folders. Run scripts with `python -I <path>`; never `python -c` or heredoc code. Don't touch anything outside `_meta/drafts/generalize/`.
10. Every ported script gets tests in `core/_tools/test_<group>.py` (unittest, stdlib, each test makes its own temp workspace with `tempfile.mkdtemp()` and a minimal `_tools/project.json`; no network, no real agent calls, total runtime under 60 s). Run them with `python -I core/_tools/test_<group>.py` from `07-portable/` and make them pass before you report.

## project.py (exists; main session owns it)

```python
import project
project.ROOT              # Path of the repo root (parent of _tools/)
project.load()            # dict: defaults deep-merged with _tools/project.json (cached)
project.get("paths.memory", "_meta/memory")   # dotted lookup with default
project.path("paths.handoff")                 # ROOT / value
project.headless()        # True if AGENT_HEADLESS=1
```

Scripts sit in `_tools/` next to `project.py`; import with `sys.path.insert(0, str(Path(__file__).resolve().parent))`. Tests that build a temp workspace set the env var `PROJECT_ROOT=<tmp>` — `project.py` honours it and reloads (call `project.reset()` in setUp).

## Neutral agent runner (group "loops" builds it; others consume it)

`core/_tools/agent_runner.py`:

```python
run(agent, prompt, tools=None, max_turns=None, cwd=None, timeout=None) -> (reply_text, usage)
# usage: {tokens, turns, seconds, subtype, model, session_id, start, end, cmd}; unknown values are None (loops must tolerate None)
class AgentError(Exception); class Transient(AgentError)
```

Driven by `project.json` `agent_runner` (`command` template with `{agent}`, `{tools}`, `{model}`, `{prompt_file}`; `prompt_via` stdin|arg|file; `persona_mode` flag|prefix; `result_format` claude-stream-json|json|plain; `transient_regex`; `env`). Result parsers for each `result_format` live in core (they parse a CLI's stdout, which is plain data, not harness state). `generate.py` keeps a `run_agent` name that delegates to `agent_runner.run` so the test seam `g.run_agent = fake` stays.

## check.py (exists; main session owns it)

`check(action) -> {"decision": "allow"|"deny"|"warn", "rule": str, "reason": str}`. Action kinds: `shell` {command}, `write` {path, exists?}, `edit` {path}, `publish` {path}, `spawn` {agent}. Plus `--staged` for the floor. Other scripts do not re-implement guard rules.
