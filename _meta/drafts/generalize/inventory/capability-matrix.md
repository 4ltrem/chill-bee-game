# Capability matrix: Claude Code, Kilo Code, Codex CLI, Cursor, Gemini CLI

Checked 2026-12-09 (docs fetched that day; versions mostly not visible). "unconfirmed" = not found in an official page. Source numbers [N] refer to the Sources list at the end.

**Cursor warning:** every `cursor.com/docs/*` URL fetched on 2026-12-09 answered with a 308 redirect to `docs.grok.com/build/...` (a "Grok Build / Agents Window" doc set that still uses `.cursor/` paths). I could not reach a separate Cursor-branded doc page. Cursor claims below come from those redirected pages [C1-C5] and are marked "(via docs.grok.com)". Whether that doc set is exactly Cursor's current product, or Grok Build's superset, is unconfirmed. Re-check before building a Cursor adapter.

## Matrix

| Need | Claude Code | Kilo Code | Codex CLI | Cursor (via docs.grok.com) | Gemini CLI |
|---|---|---|---|---|---|
| Always-loaded instructions | `CLAUDE.md`, `.claude/CLAUDE.md`, `~/.claude/CLAUDE.md`, `.claude/rules/*.md`; `@path` imports (incl. `@AGENTS.md`) [K1,K2] | `AGENTS.md` (then `AGENT.md`) at project root, always loaded; nested `AGENTS.md` injected on demand when files in that dir are read; `instructions` array in `kilo.jsonc` / `.kilo/kilo.jsonc` (globs ok, e.g. `".claude/rules/*.md"`, `"CLAUDE.md"`); global = `instructions` in `~/.config/kilo/kilo.jsonc`; no imports inside AGENTS.md; no conditional/path-scoped rules [L1,L2] | `AGENTS.md` / `AGENTS.override.md` in `~/.codex` then root-to-cwd walk, one file per dir, concatenated; `project_doc_fallback_filenames` in `~/.codex/config.toml` (could add `CLAUDE.md`); `project_doc_max_bytes` default 32 KiB; imports: not documented [X1] | `.cursor/rules/*.mdc` (frontmatter `description`, `globs`, `alwaysApply`; plain `.md` ignored in Agents Window); `AGENTS.md` root + nested (no frontmatter); user/team rules in UI; `@file` mention does not inline; Terminal UI also reads `.grok/rules/*.md`, `.cursor/rules`, `.claude/rules` [C2] | `GEMINI.md` with `@file.md` imports (relative/absolute) [G1]; AGENTS.md via `context.fileName` setting: unconfirmed |
| Skills (SKILL.md folders) | `.claude/skills/<n>/SKILL.md`, `~/.claude/skills/`, plugins [K3 (not re-fetched)] | project: `.kilo/skills/`, `.agents/skills/` (default), `.claude/skills/` (only with "Claude Code Compatibility" on); global: `~/.kilo/skills/`, `~/.agents/skills/`, `~/.claude/skills/` (compat); `skills.paths`, `skills.urls` in kilo.jsonc; frontmatter `name`, `description` (req), `license`, `compatibility`, `metadata` [L3] | `.agents/skills/` in cwd up to repo root, `$HOME/.agents/skills`, `/etc/codex/skills`; frontmatter `name`, `description`; optional `agents/openai.yaml` (`policy.allow_implicit_invocation`); disable via `[[skills.config]]` [X2] | `.agents/skills/`, `.cursor/skills/`, user `~/.agents/skills/`, `~/.cursor/skills/`; also loads `.claude/skills/` and `.codex/skills/`; frontmatter `name` (must match folder), `description`, `paths`, `disable-model-invocation`, `metadata` [C3] | `~/.gemini/skills/<n>/SKILL.md`, loaded via `activate_skill` [G2 search result]; project path and `.agents/skills` alias: unconfirmed |
| Subagents / custom agents | `.claude/agents/*.md`, `~/.claude/agents/`, `--agents` flag, plugins; frontmatter `name`, `description` (req), `tools`, `model` (sonnet/opus/haiku/fable/full id/inherit), `permissionMode`, `memory`, `skills`, `hooks`, `isolation` [K4] | `.kilo/agents/<slug>.md`, `~/.config/kilo/agents/`; filename = name; frontmatter `description`, `mode` (primary/subagent/all, default all), `model` (`provider/model-id`; aliases like `sonnet` invalid), `permission` (edit/bash/... allow/ask/deny), `steps`, `temperature`, `top_p`, `hidden`, `color`, `disable`; body = prompt. No `tools`, `memory`, `skills`, `hooks`, `isolation` [L4,L5] | standalone TOML: `.codex/agents/*.toml`, `~/.codex/agents/`; required `name`, `description`, `developer_instructions`; optional `model`, `model_reasoning_effort`, `skills.config`, `mcp_servers`, feature toggles (no `tools` key; `sandbox_mode`/`approval_policy` ignored, inherited); built-ins default/worker/explorer [X3] | `.cursor/agents/*.md` (also reads `.claude/agents/`, `.grok/agents/`), `~/.cursor/agents/`; frontmatter `name`, `description`, `model` (inherit default), `readonly`, `is_background`; no `tools` documented [C4] | `.gemini/agents/*.md`, `~/.gemini/agents/`; frontmatter `name`, `description` (req), `kind`, `tools`, `model`; on by default (`experimental.enableAgents`) [G3] |
| Pre-action hooks (can block) | Yes. `PreToolUse` (matcher on tool_name e.g. `Bash`, `Edit\|Write`); command/http/mcp_tool/prompt/agent handlers; stdin JSON `tool_name`, `tool_input`, `tool_use_id`; block by exit 2 (stderr = reason) or `hookSpecificOutput.permissionDecision: deny`; config in `.claude/settings.json` `hooks` [K5] | No shell-command hooks ("There is no shell-command hook system in Kilo"). Instead TS/JS plugins in `.kilo/plugin/*.ts`, `~/.config/kilo/plugin/`: `tool.execute.before(input, output)` (`input.tool`, mutate `output.args`); blocking = throw an Error (example-only, not specified); also `permission.ask`, `chat.message`, `command.execute.before` [L6,L7]. Plugins need `KILO_PURE` unset | Yes. `PreToolUse` covers Bash, `apply_patch` (matches `Edit`/`Write` too), MCP, local function tools; not hosted tools (WebSearch); stdin JSON `session_id, transcript_path, cwd, hook_event_name, model, tool_name, tool_use_id, tool_input` (cmd at `tool_input.command`); block by exit 2 or `permissionDecision: deny`; config `.codex/hooks.json` (trusted projects), `$CODEX_HOME/hooks.json`, `[hooks]` in config.toml; hooks must be reviewed/trusted (`/hooks`); "guardrail, not a complete enforcement boundary" [X4] | Yes. `beforeShellExecution` (`command`,`cwd`,`sandbox`), `preToolUse` (`tool_name`,`tool_input`...), `beforeMCPExecution`, `beforeReadFile`, `subagentStart`; output `permission: allow/deny/ask`, `user_message`, `agent_message`, `updated_input`; exit 2 = deny; other codes fail open unless `failClosed: true`; file `.cursor/hooks.json` (version 1) [C1]. Terminal UI variant: only `PreToolUse`/`UserPromptSubmit` block; files `.grok/hooks/*.json` | Yes. `BeforeTool` (regex matcher), exit 2 blocks, JSON on stdout only; `.gemini/settings.json` `hooks` [G4] |
| Post-action hooks | `PostToolUse`, `PostToolUseFailure`, `Stop`, `SessionEnd`, etc. [K5] | `tool.execute.after`, `event` (`session.idle` = Stop, `file.edited`) in plugins [L7]; docs recommend git hooks/CI for formatters | `PostToolUse` (cannot undo), `Stop`, `SessionEnd`, `PostCompact`... [X4] | `afterShellExecution`, `afterFileEdit`, `postToolUse`, `stop`, `afterAgentResponse`... [C1] | `AfterTool`, `AfterAgent`, `SessionEnd` [G4] |
| Status line | Yes: `statusLine` in settings.json `{type:"command", command, refreshInterval}`; script gets session JSON on stdin [K6] | No found (CLI reference has none); `tui.jsonc` exists for TUI settings (contents unconfirmed) [L1,L8] | Built-in only: `tui.status_line = [item ids]` in `~/.codex/config.toml` (`/statusline` picker; ids e.g. `context-remaining`, `five-hour-limit`, `weekly-limit`); arbitrary script statusline: unconfirmed [X5 search] | unconfirmed | unconfirmed |
| Structured questions to user | Yes: `AskUserQuestion` tool (options, multi-select); also `Elicitation` hooks for MCP [K5] | Yes: `question` tool ("clarifying question with selectable options", always available); params undocumented. Subagent (`task`) children cannot ask. Behavior under `kilo run --auto`: unconfirmed [L9] | Only `request_user_input`, reportedly Plan mode only (flag `default_mode_request_user_input` in development); not in official docs I could read: unconfirmed [X6 search] | unconfirmed (no ask-tool page found) | unconfirmed (`ask_user` seen in third-party refs only) |
| Memory | Auto memory dir per project (`~/.claude/projects/<project>/memory/`, `autoMemoryDirectory` setting); subagent `memory:` scopes -> `.claude/agent-memory/<n>/` [K4,K7] | No equivalent (migration guide says move durable facts to AGENTS.md) [L1] | `features.memories` + `memories.*` keys, `/memories` command; file location/format unconfirmed [X7,X6] | User/team rules only; no memory dir confirmed | `save_memory` tool writing `GEMINI.md`: unconfirmed |
| Permissions (allow/deny cmds) | `permissions.allow/deny/ask` arrays in settings.json, rule syntax `Bash(git *)`, `Read(...)` [K5] | `permission` map in kilo.jsonc: keys `"*"`, `bash`, `edit`, `read`, `external_directory`; "last match wins" (put `"*"` first); `.kilocodeignore` hides files; per-agent `permission:` in frontmatter [L1,L4] | `.rules` files `~/.codex/rules/*.rules`, `<repo>/.codex/rules/` (trusted): `prefix_rule(pattern=[...], decision="allow\|prompt\|forbidden")`; `approval_policy`, `sandbox_mode`, `default_permissions` in config.toml; `.git/.agents/.codex` read-only even in workspace-write [X8,X9] | Cursor-named config: unconfirmed. Grok-side: `[permission] rules=[{action,tool,pattern}]` in `~/.grok/config.toml`, deny wins [C5] | policy engine / settings: unconfirmed |
| Headless run | `claude -p "<prompt>"` (+ `--output-format json/stream-json`, `--allowedTools`, `--permission-mode`) [K8 not re-fetched] | `kilo run "<msg>"`; `--auto` (auto-approve unless denied, "dangerous"), `--format default\|json`, `-m provider/model`, `--agent`, `-c/--continue`, `-s <id>`, `--fork`; no stdin documented [L8] | `codex exec "<prompt>"` or `codex exec -` (stdin); `--json`, `-o/--output-last-message`, `--output-schema`, `--sandbox`, `--ephemeral`, `--skip-git-repo-check`, `exec resume --last`; `--full-auto` removed [X10] | `cursor-agent -p` with `--output-format text\|json\|stream-json`, `--force` for writes, `CURSOR_API_KEY` (from search snippets; official page redirected) [C6]. Grok analog: `grok -p`, `--output-format plain\|json\|streaming-json`, `--always-approve` [C7] | `gemini -p "<prompt>"` [G5 search snippet]; other flags unconfirmed |
| Context-usage reporting (hook can see ctx %) | Yes via status line stdin JSON `context_window.used_percentage`, `remaining_percentage`; hooks (`PreCompact`, `PostCompact`) but not usage % unless via status line script [K6] | No. Plugin docs list no usage/token event; only `session.compacted` / `experimental.session.compacting`. `kilo stats` = post-hoc tokens/cost [L7,L8] | Built-in status line items only (`context-remaining`, `context-used`); hooks do not receive ctx % (unconfirmed); `PreCompact/PostCompact` events exist [X4,X5] | unconfirmed | unconfirmed |
| Usage / plan-limit reporting | status line JSON `rate_limits.five_hour.used_percentage`, `.seven_day...`, `resets_at`, `cost.*`; `/usage` [K6] | `kilo stats` (tokens, cost; `--days --models --project`); no plan limits [L8] | status line items `five-hour-limit`, `weekly-limit` (from search results, not official page); `/status`: unconfirmed [X5] | unconfirmed | unconfirmed |

## Adapter needs per tool (what an installer must generate)

### Claude Code (reference, no adapter)
- `CLAUDE.md` containing `@AGENTS.md`; `.claude/agents/<n>.md` (name, description, tools, model); `.claude/skills/<n>/SKILL.md`; `.claude/settings.json` (`hooks`, `permissions`, `statusLine`); memory dir via `autoMemoryDirectory`.

### Kilo Code
- `AGENTS.md` (source of truth; nothing else needed for always-loaded). Optional `kilo.jsonc` `instructions` array only for extra files. No import support: inline or list files in `instructions`.
- Skills: nothing if "Claude Code Compatibility" is on (reads `.claude/skills/`); otherwise copy to `.agents/skills/` (default-loaded, shared with Codex/Cursor) or `.kilo/skills/`. Keep `name` = folder name.
- Agents: `.kilo/agents/<name>.md` with frontmatter `description`, `mode: subagent` (or `all`), optional `model: provider/model-id` (omit to inherit; map sonnet/opus to real ids via `kilo models`), `permission:` map translated from `tools:` (e.g. read-only => `edit: deny`, `bash: deny`), `steps` from maxTurns. Drop `memory`, `skills`, `hooks`, `isolation`, `permissionMode`.
- Pre/post hooks: translate each Claude hook to a plugin `.kilo/plugin/<name>.ts` exporting `"tool.execute.before"` (throw to block), `"tool.execute.after"`, `event` for `session.idle`. Plugin input shape differs from Claude's stdin JSON, so the installer needs a shim that builds a Claude-style JSON, runs the existing script, and throws on exit 2. Blocking by throw is example-only: verify with a test.
- Permissions: `permission` block in `.kilo/kilo.jsonc` (`"*"` first, then `bash`, `edit`, `read`), plus `.kilocodeignore` for invisible files.
- Questions: `question` tool exists; check headless behavior under `--auto` before relying on it.
- Headless: `kilo run --auto --format json "<msg>"` replaces `claude -p`; no stdin (pass the message as an argument or a file path).
- Gaps with no equivalent: status line, memory dir, context %, plan limits, path-scoped rules. Memory: keep as repo files read through AGENTS.md instructions.

### OpenAI Codex CLI
- `AGENTS.md` natively. If `CLAUDE.md` must also load, add `project_doc_fallback_filenames` in `~/.codex/config.toml` (user-level only). Watch the 32 KiB cap (`project_doc_max_bytes`); `@AGENTS.md` imports are not followed.
- Skills: `.agents/skills/<n>/SKILL.md` (shared path). Optional `agents/openai.yaml`.
- Agents: `.codex/agents/<name>.toml` with `name`, `description`, `developer_instructions` (the markdown body), `model`, `model_reasoning_effort`. No tool list: restrict via feature keys. Convert `.md` to `.toml`.
- Hooks: `.codex/hooks.json` (project must be trusted; user reviews via `/hooks`). Event names match Claude (`PreToolUse`, `PostToolUse`, `Stop`, `SessionStart`), stdin shape nearly the same, so existing scripts may work with a thin matcher mapping (`Bash`, `apply_patch|Edit|Write`). Windows: hooks and sandbox support unconfirmed.
- Permissions: `.codex/rules/*.rules` with `prefix_rule(...)` and `[permission profiles]` in config.toml.
- Headless: `codex exec`. Statusline: `tui.status_line` in config.toml (built-in items only).
- Gaps: reliable question tool (Plan mode only), memory dir format, stable context % for hooks, custom statusline script.

### Cursor
- Always-loaded: `AGENTS.md` (nested supported). `.cursor/rules/*.mdc` with `alwaysApply: true` if rules are needed (not `.md`).
- Skills: `.agents/skills/` (shared) or `.cursor/skills/`; it also reads `.claude/skills/`.
- Agents: `.cursor/agents/<n>.md` (also reads `.claude/agents/` directly) with `name`, `description`, `model`, `readonly`, `is_background`. `tools` is not documented, so use `readonly` as the only restriction.
- Hooks: `.cursor/hooks.json` `{version:1, hooks:{beforeShellExecution:[...], preToolUse:[...], afterFileEdit:[...]}}`; script reads stdin JSON, writes `{"permission":"deny","user_message":...}` or exits 2. Set `failClosed: true` for security hooks. Docs say Claude hooks are auto-mapped via third-party hook loading (separate page, not read).
- Headless: `cursor-agent -p --force --output-format json` (unconfirmed, search snippets). Admins can disable headless.
- Gaps: question tool, memory, statusline, context %, usage, `tools` allowlist; all unconfirmed or none.

### Gemini CLI (brief)
- `GEMINI.md` with `@AGENTS.md` import; skills `~/.gemini/skills/`; agents `.gemini/agents/<n>.md` (name, description, tools, model); hooks in `.gemini/settings.json` (`BeforeTool`, exit 2 blocks); headless `gemini -p`. Question tool, statusline, memory, usage: unconfirmed.

## Key gap summary
- No pre-action hook in the Claude sense: **Kilo** (plugins only, in TypeScript; blocking = throw). All others have one.
- No/unconfirmed question tool: Codex (Plan mode only), Cursor, Gemini unconfirmed; Kilo has `question` but headless behavior unconfirmed.
- Headless exists everywhere checked (`kilo run`, `codex exec`, `cursor-agent -p`, `gemini -p`); Kilo lacks documented stdin.
- Memory dir: only Claude Code; Kilo explicitly "no equivalent"; Codex has an experimental `memories` feature.
- Context % and plan limits for scripts: only Claude Code (status line JSON); Codex shows them in its built-in footer only.
- Status line script: only Claude Code.

## Sources (all checked 2026-12-09)
- [K1] Claude Code memory/settings, via Kilo mapping table: https://kilo.ai/articles/claude-code-to-kilo-code-migration-guide
- [K2] Claude Code memory docs (not re-fetched, from prior knowledge): https://code.claude.com/docs/en/memory
- [K3] Claude Code skills (not re-fetched): https://code.claude.com/docs/en/skills
- [K4] https://code.claude.com/docs/en/sub-agents
- [K5] https://code.claude.com/docs/en/hooks ; permissions (not re-fetched): https://code.claude.com/docs/en/permissions ; AskUserQuestion (not re-fetched): https://code.claude.com/docs/en/tools-reference
- [K6] https://code.claude.com/docs/en/statusline
- [K7] https://code.claude.com/docs/en/memory
- [K8] https://code.claude.com/docs/en/headless (not re-fetched)
- [L1] https://kilo.ai/articles/claude-code-to-kilo-code-migration-guide
- [L2] https://kilo.ai/docs/customize/agents-md
- [L3] https://kilo.ai/docs/customize/skills
- [L4] https://kilo.ai/docs/customize/custom-subagents
- [L5] migration guide [L1] (agent frontmatter mapping)
- [L6] migration guide [L1] ("There is no shell-command hook system in Kilo")
- [L7] https://kilo.ai/docs/automate/extending/plugins
- [L8] https://kilo.ai/docs/code-with-ai/platforms/cli-reference
- [L9] https://kilo.ai/docs/automate/tools
- [X1] https://learn.chatgpt.com/docs/agent-configuration/agents-md (redirect of developers.openai.com/codex/agent-configuration/agents-md)
- [X2] https://learn.chatgpt.com/docs/build-skills
- [X3] https://learn.chatgpt.com/docs/agent-configuration/subagents.md
- [X4] https://learn.chatgpt.com/docs/hooks
- [X5] search results (non-official, status line ids): https://www.jdhodges.com/blog/codex-usage-cli-status-line/ , https://contextbolt.com/blog/codex-statusline/
- [X6] https://developers.openai.com/codex/cli/slash-commands.md (`/plan`, `/memories`); `request_user_input` from GitHub/community threads: https://community.openai.com/t/let-a-codex-skill-raise-a-modal-request-user-input-in-default-mode-and-an-enterplanmode-exitplanmode-tool/1381866
- [X7] https://learn.chatgpt.com/docs/config-file/config-reference (first 100k chars only)
- [X8] https://learn.chatgpt.com/docs/agent-configuration/rules
- [X9] https://learn.chatgpt.com/docs/agent-approvals-security
- [X10] https://learn.chatgpt.com/docs/non-interactive-mode
- [C1] https://docs.grok.com/build/agents-window/hooks.md (redirect of https://cursor.com/docs/hooks)
- [C2] https://docs.grok.com/build/agents-window/rules.md (redirect of cursor.com/docs/context/rules)
- [C3] https://docs.grok.com/build/agents-window/skills.md
- [C4] https://docs.grok.com/build/agents-window/subagents.md
- [C5] https://docs.grok.com/build/features/permissions (Grok config, not Cursor-named)
- [C6] search snippets: https://cursor.com/docs/cli/headless ; https://cursor.com/docs/cli/reference/output-format
- [C7] https://docs.grok.com/build/cli/headless-scripting
- [G1] https://geminicli.com/docs/cli/gemini-md/ (search snippet)
- [G2] search snippet (skills): https://geminicli.com/docs
- [G3] https://geminicli.com/docs/core/subagents/
- [G4] https://geminicli.com/docs/hooks/
- [G5] search snippet: https://geminicli.com/docs/reference/commands
