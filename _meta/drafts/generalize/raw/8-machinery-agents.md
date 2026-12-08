# Machinery inventory: agents (session 3, step 1)

Reader: one Sonnet subagent, read-only, every file in full. Group: `.claude/agents/*.md` (15) + `_templates/agent.md`.

All 15 share frontmatter `name, description, tools, model`. No `color`, no `$CLAUDE_PROJECT_DIR`. Claude-specific names only in `tools:` (Read, Grep, Glob, Write, Edit, Bash, WebSearch, WebFetch); "Monitor", "sleep is blocked" and `run_in_background` appear as harness quirks in builder, programmer, qa, script-runner.

| path | what it does | reads / writes | hard-coded domain names | Claude Code-specific | verdict | layer | neutral role |
|---|---|---|---|---|---|---|---|
| audiophile.md | licence-checked sound/music lists | R GDD, `_templates/audio-list.md`; W `audio/<slug>.md`, curl downloads | game, GDD sections, ukulele, biome | tools incl. WebSearch/WebFetch, model haiku | drop (audio shelf) | - | - |
| builder.md | Godot `.tscn` biome scenes | R GDD, `game/PATTERNS.md`; W `game/scenes/` | Godot, MultiMesh, godot_path, contract_check | Monitor, sleep quirk | drop (Godot) | - | - |
| compliance-officer.md | child-safety/privacy/store review | R GDD, research; W `proposals/compliance/` | COPPA, PIPEDA, Law 25, kid mode | model sonnet | drop (regulatory; shape = read-only critic) | - | - |
| content-critic.md | scored PASS/FAIL block vs GDD | R GDD, STYLE_GUIDE voice; W nothing | seven checks, T1-T6, voice_check, French | WebFetch | template | core | critic |
| doc-auditor.md | doc statements the day's diff made untrue | R diff, code, config, docs; W nothing | `_tools/*.py`, `.claude/agents`, `game/project.godot`, consistency.py, names | `.claude/` paths as truth sources | port + config | core | doc-auditor |
| gameplay-architect.md | feature proposal with impact table | R GDD, Glossary; W `proposals/design/` | Terry, Patricia, rush gap | model opus | drop (game design; maker variant) | - | - |
| hiring-manager.md | new agent definition + roster row | R `_meta/team.md`, `_templates/agent.md`; W `.claude/agents/`, team.md, AGENTS.md; runs links.py | `.claude/agents/`, GDD | writes `.claude/agents/` directly | port + config (writes `roles/`, then regenerate adapters) | core | hiring-manager |
| modeler.md | colorbox prop variants | W `game/scenes/variants/` | .tscn, ΔE, palette | "never under .claude/worktrees" | drop (Godot) | - | - |
| programmer.md | Godot scripts | W `game/scripts/*.gd` | GDScript, godot_run | Monitor | drop (Godot) | - | - |
| progression-tree-expert.md | balance numbers | W `proposals/balance/` | rush gap, Crystals | Bash for maths | drop (economy) | - | - |
| qa-build-engineer.md | tests, builds, reports | W `game/tests/`, `game/reports/` | Godot, run_tests.gd, 60 FPS | Monitor | drop (Godot; checklist is a learning) | - | - |
| research-assistant.md | sources with verbatim quotes | R GDD, web; W `research/` | Bee Journal, Canadian sources, 6 WebSearch / 12 WebFetch budget | named tool budgets | port + config (budget, source kinds, jurisdiction to config) | core | researcher |
| script-runner.md | runs repo scripts, reports counts + first errors | R logs; W nothing | allow-list of 15 `_tools/*.py`, godot_run flags, `game/reports/_runs/` | "cd blocked by repo-only hook", run_in_background, "subagents cannot launch agents" | port + config (allow-list, flags, log folder to config) | core | script-runner |
| style-critic.md | judges screenshots vs V-rules | R STYLE_GUIDE, PNGs; W nothing | V3-V15, 720x1280, style_loop | reads images via Read | template (same critic skeleton) | core | critic |
| writer.md | story/Journal text EN/FR | R GDD, briefs; W `content/` | Bee Journal, Glossary, French | Edit | template (maker shape, Edit-only revise rule) | core | maker |
| _templates/agent.md | blank agent starter | placeholders | "Chill Bee Game", GDD.md | name/description/tools/model; opus/sonnet/haiku | template | core | role template |

## Neutral role format (proposed by the reader)

- Frontmatter: `name`, `persona`, `description` ("Persona, the Role. What it produces. Use when ..."), `capabilities` (read, write, edit, shell, web-search, web-fetch, image-read), `tier` (heavy / standard / light). Adapters map capabilities to tool names and tier to a model.
- Body: identity line; "your contract is `{shelf}/CONTEXT.md`, paths from repo root"; "How you work" bullets (source of truth is read-only; settled decisions fixed; stay in scope); a "Return ..." line with a size cap. Critics and the doc auditor add a fixed verdict block and "you are read-only".

## Uncertain rows

- compliance-officer: critic shape but writes files; dropped as domain.
- hiring-manager: must write `roles/` and rerun the adapter generator, not `.claude/agents/`.
- writer vs "maker": only the Edit-only revise rule and template-copy flow generalise.
- doc-auditor: its truth-order list names `.claude/agents` frontmatter; after the port, `roles/` is the source.
- critics: image reading is a capability not every tool has.
- script-runner: cites a Claude hook; the core version needs the floor or prose only.
