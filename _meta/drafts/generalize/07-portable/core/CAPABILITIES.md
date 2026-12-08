# Capabilities: what each agent tool can do, and how each rule holds in it

The workspace is written once (`AGENTS.md`, `.agents/skills/`, `roles/`, `_tools/`) and `install.py --target <tool>` generates each tool's own files from it. This page says which tool can do what, so you know what an adapter adds and what falls back to the commit-time floor. Researched 2026-12-08 from each tool's docs (sources at the end); Claude Code from its own settings in the original workspace. Cells marked *unverified* were not confirmed in docs.

## Needs by tool

| Need | Claude Code | Kilo Code | Codex CLI | Cursor (*unverified*) | Generic |
|---|---|---|---|---|---|
| Always-loaded instructions | `CLAUDE.md` = `@AGENTS.md` (generated) | `AGENTS.md`, native | `AGENTS.md`, native (32 KiB cap) | `AGENTS.md` reported; `.cursor/rules/` | `AGENTS.md` if the tool reads it |
| Memory loaded each turn | `autoMemoryDirectory` → `_meta/memory/` (generated in `.claude/settings.local.json`) | none: `AGENTS.md` says read `MEMORY.md` first | a memories feature exists, location *unverified*: `AGENTS.md` line | *unverified*: `AGENTS.md` line | `AGENTS.md` line |
| Skills | `.claude/skills/` (generated copy of `.agents/skills/`) | `.agents/skills/`, native | `.agents/skills/`, native | `.agents/skills/`, native | read on demand |
| Subagents | `.claude/agents/*.md` (generated from `roles/`) | `.kilo/agents/*.md` (generated; permission map from capabilities) | `.codex/agents/*.toml` (generated) | `.cursor/agents/*.md` (no generator yet) | paste a role |
| Pre-action guard | `PreToolUse` → `hook_shim.py --tool claude-code` → `check.py` | plugin `.kilo/plugin/guard.ts` (`tool.execute.before`) → `hook_shim.py --tool kilo`; plus `kilo.jsonc` deny rules | `.codex/hooks.json` `PreToolUse` → `hook_shim.py --tool codex` (trusted projects; approve with `/hooks`) | `hooks.json` `preToolUse`/`beforeShellExecution`; shim supports `--tool cursor`, no installer target yet | none: floor only |
| Post-action / prompt hook | `PostToolUse`, `UserPromptSubmit` → context warning | plugin `tool.execute.after` exists; not wired | `PostToolUse`, `UserPromptSubmit` → context warning | `postToolUse` | none |
| Context-use reading | transcript `message.usage` (`transcripts.py`) | none documented | event log `turn.completed` usage (*shape unverified*) | none known | none |
| Status line | `statusLine` (extras) | none documented | *unverified* | *unverified* | none |
| Structured questions | AskUserQuestion | none documented → numbered options | *unverified* → numbered options | *unverified* | numbered options |
| Headless run (`runner.py`) | `claude -p --agent ROLE --output-format stream-json` | `kilo run --agent ROLE --format json --auto` | `codex exec --json -` (role text prepended) | `cursor-agent -p` (no backend yet) | `manual`: prompt saved for a human |
| Usage and plan budget | extras: `runlog`, `statusline`, `budget_guard`, `log_subagent`, `log_session`, `run_cost`, `export_session`, `session_digest`, live pane | none | none | none | none |

## How each rule is enforced

| Rule (`check.py`) | Claude Code | Kilo Code | Codex CLI | Generic | Floor (any tool, at commit) |
|---|---|---|---|---|---|
| 1 no-inline-code | hook | plugin + deny rule | hook | — | committed scripts and CI files |
| 2 edit-lines-only | hook | plugin (+ `sed -i` deny) | hook (apply_patch Add over an existing file) | — | a commit replacing ≥90% of a ≥20-line file |
| 3 repo-only (`cd`, absolute paths) | hook | plugin | hook | — | not visible |
| 4 outside-write | hook | plugin | hook | — | not visible |
| 5 one-votes-page | hook (Artifact publish) | no publish tool | no publish tool | — | not visible |
| 6 run-owns-paths | hook | plugin | hook | — | yes (local lock; CI cannot see it) |
| 7 runner-only | hook (`agent_type`) | plugin sees no agent identity: every caller is refused, use the script-runner subagent's own shell | no agent identity in hook input: same | — | not visible |
| 8 link-delete | hook | plugin | hook | — | not visible |
| context warning 50/75% | yes | **gap**: no context reading | yes (*shape unverified*) | **gap** | — |

## Known gaps

- **Generic and any tool without hooks:** rules 3, 4, 5, 7, 8 are not caught at all; rules 1 and 2 only at commit time, and only in the forms a diff shows. The agent relies on `AGENTS.md` and the seed memories, which say the same rules.
- **Kilo Code:** no context reading, so no 50/75% warning; no structured question tool; no status line; no memory folder. The plugin and `kilo run` backend follow the docs but were not run end to end in this package's tests (no Kilo CLI on the build machine).
- **Codex CLI:** project hooks load only in trusted projects and must be approved with `/hooks`; `exec` has no per-call agent flag, so `runner.py` prepends the role text. Not run end to end here.
- **Cursor:** its docs now redirect to another vendor's site, so nothing was verified; `hook_shim.py --tool cursor` exists, but `install.py` has no Cursor target yet.
- **Rule 7 outside Claude Code:** no tool but Claude Code passes the calling agent's identity to a hook, so runner-only scripts are refused for everyone there unless `guard.runner_scripts` is left empty.

## Sources (fetched 2026-12-08)

kilo.ai/docs/getting-started/migrating · kilo.ai/docs/customize/skills · kilo.ai/docs/customize/custom-subagents · kilo.ai/docs/automate/extending/plugins · kilo.ai/docs/code-with-ai/platforms/cli-reference · kilo.ai/articles/claude-code-to-kilo-code-migration-guide · learn.chatgpt.com/docs/hooks · learn.chatgpt.com/docs/build-skills · learn.chatgpt.com/docs/agent-configuration/agents-md.md · learn.chatgpt.com/docs/agent-configuration/subagents.md · learn.chatgpt.com/docs/non-interactive-mode.md (the last five redirect from developers.openai.com/codex) · docs.grok.com/build/agents-window/hooks (redirect target of cursor.com/docs/hooks).
