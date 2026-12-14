# Capabilities: what each agent tool can do, and how each rule is enforced in it

This workspace works with any agent that reads `AGENTS.md`. Tools differ in what they can enforce *before* an action. Where a tool can't, the **floor** (git pre-commit hook + CI, both running `_tools/check.py --staged` and the checks in `project.json` `checks.pre_commit`) catches the result later. Docs checked 2026-12-09; "unconfirmed" means no official page said so.

## The tools

| Need | Claude Code | Kilo Code | Codex CLI | Cursor | Any other AGENTS.md agent |
|---|---|---|---|---|---|
| Always-loaded instructions | `CLAUDE.md` = `@AGENTS.md` | `AGENTS.md` (native) | `AGENTS.md` (native, 32 KiB cap, no imports) | `AGENTS.md` (native) | `AGENTS.md` |
| Skills | `.claude/skills/` (install mirrors `.agents/skills/`) | `.agents/skills/` (default path) | `.agents/skills/` | `.agents/skills/` | read `SKILL.md` when AGENTS.md routes to it |
| Subagents | `.claude/agents/*.md` (generated: `tools`, `model`) | `.kilo/agents/*.md` (generated: `mode: subagent`, `permission`, `model`) | `.codex/agents/*.toml` (not generated yet) | `.cursor/agents/*.md`; also reads `.claude/agents/` | roles/*.md as briefs |
| Pre-action hooks (can block) | yes: `PreToolUse` → `.claude/hooks/claude_shim.py` → `check.py` | **no shell hooks**; TypeScript plugins (`tool.execute.before`, block by throwing) exist but are not shipped (unverified) | yes: `.codex/hooks.json` `PreToolUse`, same JSON shape (not generated yet) | yes: `.cursor/hooks.json` `beforeShellExecution`/`preToolUse` (not generated yet) | no |
| Post-action hooks | `PostToolUse`, `Stop`, `SubagentStop` (logging, context guard) | plugins only | `PostToolUse`, `Stop` | `afterFileEdit`, `stop` | no |
| Status line | yes: `_tools/statusline.py` | no | built-in items only | unconfirmed | no |
| Structured question tool | yes | yes (`question`; headless behaviour unconfirmed) | Plan mode only | unconfirmed | assume no: numbered options |
| Memory | `autoMemoryDirectory` → `_meta/memory/` (install sets it) | no memory dir: AGENTS.md says read `_meta/memory/MEMORY.md` first | experimental | no | same as Kilo |
| Headless run (loops) | `claude -p` (preset `claude-code`, verified) | `kilo run --auto --format json` (preset `kilo`, unverified) | `codex exec --json -` (preset `codex`, unverified) | `cursor-agent -p` (no preset) | set `agent_runner.command` by hand |
| Context % to a script | yes (transcript; `_tools/context_hook.py`) | no | no (built-in footer only) | unconfirmed | no |
| Plan-limit % to a script | yes (status line; `_tools/budget_guard.py`) | no (`kilo stats` after the fact) | no | unconfirmed | no |

## How each rule is enforced, per tool

`check.py` rule numbers. **Hook** = refused before it runs. **Self** = the agent is told in AGENTS.md to run `python -I _tools/check.py ...` first (it can forget). **Floor** = the pre-commit hook / CI refuses the commit. **—** = nothing catches it.

| Rule | Claude Code | Kilo / generic | Floor catches |
|---|---|---|---|
| 1 no-inline-code | hook | self | — (a command leaves no diff) |
| 2 edit-lines-only | hook | self + floor | yes: a staged file with more than 80% of its old lines replaced (`ALLOW_REWRITE=1` for a real rewrite) |
| 3 repo-relative paths | hook | self | — |
| 4 repo-only writes | hook | self; the tool's own workspace sandbox if it has one | — (outside the repo is outside git) |
| 5 no-publish | hook | self | — |
| 6 run-owns-paths | hook | self + floor | yes: staged files under `guard.run_lock.protects` while the lock is fresh |
| 7 restricted-scripts | hook (`agent_type` → role) | self; loop agents carry `AGENT_ROLE` | — |
| 8 link-delete | hook | self | — (a pre-commit "many tracked files deleted" check is a possible addition) |
| 9 secrets | hook | self + floor | yes: staged secret files, added key-shaped strings |
| context warning 50/75% | hook (`context_hook.py`) | — : start a fresh session per job; the handoff carries state | — |
| plan-limit guard | hook (`budget_guard.py`) | — : watch the tool's own usage page | — |
| run log per agent | `log_subagent.py`, `log_session.py` | — : `runlog.py` rows can be added by hand | — |
| 150-word replies, ask in the question tool | AGENTS.md + memory | AGENTS.md + memory | — (behaviour, not checkable) |

## Known gaps by tool

- **Kilo**: rules 1, 3, 4, 5, 7, 8 rest on the agent calling `check.py` itself; the floor catches 2, 6, 9 at commit. No context or plan-limit guard, no status line, no memory dir. A plugin shim (`.kilo/plugin/guard.ts` calling `check.py --json` and throwing on deny) would close the pre-action gap; it isn't shipped because blocking-by-throw is shown only in an example and Kilo wasn't installed to test it.
- **Codex / Cursor**: their hooks take nearly the same JSON as Claude Code, so `claude_shim.py` should work with a matcher change, but no adapter is generated yet: install with `--target generic` and add `.codex/hooks.json` or `.cursor/hooks.json` by hand (see SETUP.md).
- **Claude Code headless** (`claude -p`, the loops): the question tool is disabled, so a skill run headless falls back to numbered options and stops (seen in the probes); questions are an interactive-session feature.
- **Generic**: same as Kilo, and subagents are just briefs the main session hands over.
