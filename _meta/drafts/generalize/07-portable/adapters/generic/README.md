# Generic adapter: any agent that reads AGENTS.md

`python -I install.py --target generic --dest <repo>` installs the core and the floor and nothing else.

What the agent gets: `AGENTS.md` (read every session), the memory index it points to, skills as `SKILL.md` folders in `.agents/skills/` (tools that scan that path load them; others read them when AGENTS.md routes there), role briefs in `roles/`, and every script in `_tools/`.

What is lost without hooks (details in `CAPABILITIES.md`):
- Guard rules are not refused before they run. AGENTS.md tells the agent to run `python -I _tools/check.py shell "<cmd>"` (or `write <path>`, `edit <path>`) first; the git pre-commit hook and CI catch whole-file rewrites, edits to paths a live run owns, and secrets at commit time.
- No context warning, no plan-limit guard, no automatic run log, no status line.
- No question tool assumed: owner decisions are asked as numbered options.
- Loops need `agent_runner.command` in `_tools/project.json` set to the tool's headless command.

Tools with their own hooks (Codex `.codex/hooks.json`, Cursor `.cursor/hooks.json`, Gemini `.gemini/settings.json`): point their pre-tool hook at `.claude/hooks/claude_shim.py` from the claude-code adapter (copy it to the same path); their stdin JSON carries `tool_name` and `tool_input` like Claude Code's. Untested; record what you find in `CAPABILITIES.md`.
