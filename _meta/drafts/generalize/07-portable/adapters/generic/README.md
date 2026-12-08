# Generic adapter: any agent that reads AGENTS.md

`python -I install.py --target generic` copies the core and the floor and nothing else: no agent-tool config.

What works:
- `AGENTS.md` is loaded by most agent tools (Kilo, Codex, Cursor, Gemini CLI with a setting); it tells the agent to read `_meta/memory/MEMORY.md` first, so the seed memories steer from the first reply.
- Skills in `.agents/skills/` are found by tools that support the Agent Skills format; otherwise the agent reads the `SKILL.md` when the route table points at it.
- Roles in `roles/` are plain Markdown: paste one as the instructions of a subagent, or follow it yourself.
- Every `_tools/` script runs with plain Python. Loops that start agents use `runner.py`; with `agent_tool: "generic"` they save each prompt under `reports/_runs/prompts/` for you to run by hand.

What is lost without hooks (the floor catches some of it later, at commit time):

| Rule | Without hooks |
|---|---|
| no-inline-code | not refused at tool time; the floor refuses it in committed scripts and CI files |
| edit-lines-only | not refused at tool time; the floor flags a commit that replaces most of a long file |
| repo-only, outside-write | not caught (the floor sees only repo files) |
| one-votes-page | not caught |
| run-owns-paths | caught at commit time by the floor |
| runner-only, link-delete | not caught |
| context warning | none; follow the handoff rule in AGENTS.md by habit |

See [CAPABILITIES.md](../../core/CAPABILITIES.md) for each tool.
