# Inventory: skills, agents, agent template

Scope: `.claude/skills/*`, `.claude/agents/*.md` (15), `_templates/agent.md`. Read in full (icm-architect: SKILL.md, README, LICENSE read; references/scripts/assets skimmed).

## Table

| path | what it does | reads / writes | domain names hard-coded | Claude Code-specific | depends on | verdict | layer |
|---|---|---|---|---|---|---|---|
| .claude/skills/dream/SKILL.md | Memory consolidation: sync gate, 3 reader subagents, propose Add/Change tables, apply approved rows | reads `_meta/memory/`, `_meta/sessions/*/decisions.md`, git log; writes `_meta/drafts/dream/`, memory files | Chill Bee Game, designer's "two machines", Sonnet subagents, `_meta/...` paths, `session-handoff.md`, `autoDreamEnabled` note | frontmatter name/description, `/dream`, "Sonnet subagents", Edit tool, memory dir tied to Claude auto-memory | `_tools/links.py`, `_meta/memory/`, git | port + config | core |
| .claude/skills/end-of-day/SKILL.md | Close the day: setup check, export transcripts, log decisions D<n>, rebuild+publish decision page, doc audit (Doris), checks, commit, report | reads transcripts, git diff, `_meta/sessions/`, `_templates/decisions.md`; writes `decisions.md`, `decision-comb.html`, `_meta/learnings/`, commits | Doris, "designer", Toronto timezone, artifact URL claude.ai/code/artifact/d62b..., milestone tags, `main` branch rule, L24, topic names (Workspace & agents...), `autoMemoryDirectory` | Artifact tool publish/read, `.claude/settings.local.json`, `/end-of-day`, session.jsonl export, `export_session.py` (Claude transcript format), headless doc_audit | `_tools/end_of_day.py`, export_session.py, decision_page.py, sync_docs.py, doc_audit.py, consistency.py, test_generate.py, index.py, links.py, `.githooks/pre-commit` | port + config (split: floor checks/commit steps are core; transcript export + Artifact publish = optional adapter/drop) | core (+ floor) |
| .claude/skills/next/SKILL.md | Show status, read handoff NEXT/Still open, offer 2-3 jobs, start nothing | reads `_tools/status.py` output, `session-handoff.md` (2 sections), AGENTS.md route table | Chill Bee Game, designer, agent names (Patricia, Rex, Quinn), `_meta/memory/session-handoff.md` | AskUserQuestion, `/next` | `_tools/status.py`, AGENTS.md route table | port + config | core |
| .claude/skills/planner/SKILL.md | Writes one plan file (goal/read-first/tasks/checkpoints/how-to-run/proof) for tooling work; fresh subagent reviews it | reads `_tools/CONTEXT.md`, learnings, CONTEXT.md files; writes `_meta/drafts/<version>/plan-<slug>.md` | `_tools/`, `.claude/skills|agents`, `game/specs/`, goal_agent.py, spec_factcheck.py, Rex, Martin, Godot test/build/mutation, `--time-scale 6`, `[[wiki-links]]` to memory (drafts-folder, cost-rules...), test_goal_agent.py | AskUserQuestion, subagents "launch in one message", general-purpose subagent, `/planner`, `/clear`, "never --no-verify" | learnings index, `.githooks/pre-commit`, links.py, consistency.py, session-handoff.md | port + config (strip Godot/game-feature scope sentence) | core |
| .claude/skills/status/SKILL.md | Runs status.py, shows output, adds <=3 lines on next STOP | `_tools/status.py`, handoff | Chill Bee Game, designer, STOP / waiting-designer runs | `/status` | `_tools/status.py` | port + config | core |
| .claude/skills/icm-architect/SKILL.md | Third-party (MIT) skill: design/restructure a repo as an ICM workspace (10 invariants, AGENTS.md entry, CONTEXT.md per folder) | writes workspace files | none (generic); mentions CLAUDE.md/GEMINI.md pointers | frontmatter `license:` only | references/, scripts/, assets/ | port | core |
| .claude/skills/icm-architect/README.md | Install table for many agents, open Agent Skills format | - | none | install rows for Claude Code/apps | - | port | core |
| .claude/skills/icm-architect/LICENSE | MIT | - | none | none | - | port (must ship with skill) | core |
| .claude/skills/icm-architect/references/{core,forms,system-map,bundle-from-sources}.md | Method reference: naming/pointer rules, forms, map-an-existing-repo, bundling sources | - | none | core.md names `CLAUDE.md` -> `@AGENTS.md` pointer (neutral, lists Gemini too) | SKILL.md | port | core |
| .claude/skills/icm-architect/scripts/{index,links,quotes,viz}.py | Stdlib Python: index builder, link checker/graph, quote checker, cytoscape viz (viz loads CDN) | markdown tree | none (skip-lists claude.md/gemini.md) | none | stdlib | port | core |
| .claude/skills/icm-architect/assets/templates/*.md,keep-out.txt (14 files) | Blank ICM starters (CONTEXT, plan, claim, source, entry, schemas...) | - | none | none | - | port | core |
| .claude/agents/script-runner.md (Rex) | Runs repo scripts exactly as told, reports counts and first error lines, edits nothing | reads logs under `game/reports/_runs/`; writes none | Rex, Chill Bee Game, Godot, `game/CONTEXT.md`, whitelist godot_run/build/mutate/model_shots/ui_shots/style_check..., Quinn/Patricia/Bob, `--shards 4`, `--time-scale 6` | `tools:` Read,Grep,Glob,Bash; `model: haiku`; repo-only hook note; `run_in_background`, Monitor/sleep-blocked; "subagents cannot launch agents" | `_tools/*.py` whitelist | port + config (whitelist + log dir from project.json) | role: script-runner |
| .claude/agents/doc-auditor.md (Doris) | Reads day's diff, reports doc statements made untrue, with citation; read-only | reads prompt diff, repo; writes none | Doris, Chill Bee Game, README/CREW/AGENTS/CONTEXT.md/`_meta/team.md`/agent-runs.md, GDD.md, `.claude/settings.json`, `game/project.godot`, history exclusions (content/_runs, gdd-review*), consistency.py coverage list, Gerard/Terry/Connie/Clara | tools Read,Grep,Glob; `model: sonnet`; ties to end-of-day skill and `doc_audit.py` headless | end-of-day skill, doc_audit.py, consistency.py, `_tools/CONTEXT.md`, AGENTS.md tables | port + config (source-of-truth order, doc list, history excludes) | role: doc-auditor |
| .claude/agents/hiring-manager.md (Martin) | Writes a new agent def from template, adds roster row + route row | reads team.md, template; writes `.claude/agents/<slug>.md`, `_meta/team.md`, AGENTS.md, a new shelf CONTEXT.md | Martin, Chill Bee Game, `.claude/agents/`, `_meta/team.md`, GDD.md "must not edit", "lead architect" | tools Read,Grep,Glob,Write,Edit; `model: haiku`; writes to `.claude/agents/` (neutral target `roles/`) | `_templates/agent.md`, `_meta/team.md`, links.py | port + config | role: hiring-manager |
| .claude/agents/content-critic.md (Clara) | Checks writer drafts against GDD: 7 scored checks, PASS/FAIL verdict block appended by script | reads GDD, STYLE_GUIDE T1-T6, draft; writes none (reply) | Clara, William, Ruth, Connie, Gerard, GDD sections, Glossary, Enchanted Grove/Cloud Gardens, French/Canadian, child safety, Bee Journal, voice_check.py, blackboard | tools Read,Grep,Glob,WebFetch; `model: sonnet` | generate.py, voice_check.py, content/CONTEXT.md | template (critic shape: read-only, verdict block, per-check score table, round-diff protocol) | role: critic |
| .claude/agents/style-critic.md (Vera) | Judges shots vs STYLE_GUIDE visual rules V3-V15, scores each asset, option A/B for designer | reads PNG shots, STYLE_GUIDE; none written | Vera, Bob, style_check.py, style_loop.py, V-rule IDs, palette, hive/centrifuge/jars, 720x1280 | tools Read,Grep,Glob; `model: sonnet`; Read on PNG (needs vision) | style_loop.py, STYLE_GUIDE.md, `game/reports/style/` | template (same critic shape) / drop game rules | role: critic (2nd instance) |
| .claude/agents/research-assistant.md (Ruth) | Finds and verifies sources, verbatim quotes, budgeted searches, "Not supported" list | writes `research/<slug>.md` | Ruth, bees, Bee Journal, Canadian sources, GDD Tree C, Clara/Connie/William/Terry, budget 6 search/12 fetch | tools incl. WebSearch, WebFetch; `model: sonnet` | research/CONTEXT.md, generate.py budget | port + config (quote-or-unsupported discipline is general; domain from config) | role: researcher |
| .claude/agents/writer.md (William) | Writes story outlines and EN/FR Bee Journal text from research briefs | writes `content/<slug>.md` | William, Bee Journal, Glossary, Canadian French, fictional species names, Ruth/Clara/Connie | tools Read,Grep,Glob,Write,Edit; `model: sonnet` | content/CONTEXT.md, `_templates/content.md` | template (maker; domain=content) | role: maker (content) |
| .claude/agents/programmer.md (Patricia) | Implements accepted designs as Godot scripts | writes `game/scripts/` | Patricia, Godot, GDScript/C#, PATTERNS.md, 60 FPS, kid mode, Quinn/Bob/Gerard, godot_run.py, contract_check.py | tools incl. Bash; `model: sonnet`; "Monitor you don't have" | game/CONTEXT.md, PATTERNS.md | template (maker; code) | role: maker (code) |
| .claude/agents/builder.md (Bob) | Assembles Godot .tscn scenes, renders and looks | writes `game/scenes/` | Bob, .tscn, biomes (Sunny Meadow), MultiMesh, godot_path.py, render.gd, PATTERNS.md | Bash/Edit tools; `model: sonnet` | game/CONTEXT.md, contract_check.py | template (maker; scene) | role: maker (optional) |
| .claude/agents/modeler.md (Milo) | Colorbox prop variants, parts convention | writes `game/scenes/variants/` | Milo, primitives, palette V1-V6, compare_page.py, compose_variant.py | tools Read,Grep,Glob,Write,Edit; `model: haiku` | STYLE_GUIDE, game/materials | drop (game visual; shape = maker) | optional template |
| .claude/agents/qa-build-engineer.md (Quinn) | Writes/runs tests, builds, perf, reports | writes `game/tests/`, `game/reports/builds/` | Quinn, Godot, test_*.gd, run_tests.gd, mutations.json, L39, interaction checklist, 60 FPS | Bash, Edit; `model: sonnet` | godot_run.py, mutate.py, Rex | template (QA shape: test-then-prove-it-can-fail) | optional template (maker) |
| .claude/agents/gameplay-architect.md (Gerard) | Feature proposal with impact table, parameters for Terry | writes `proposals/design/` | Gerard, GDD, Glossary, PATTERNS, rush gap, leaderboards | tools Read,Grep,Glob,Write; `model: opus` | `_templates/proposal.md`, proposals/design/CONTEXT.md | template (maker; proposals) | role: maker (design) |
| .claude/agents/progression-tree-expert.md (Terry) | Balance modelling, arithmetic, targets | writes `proposals/balance/` | Terry, kappa, rush gap, Crystals, run length | Bash, Write; `model: opus` | refinery-parameters.md | drop (game balance) | - |
| .claude/agents/compliance-officer.md (Connie) | Child safety, COPPA, charity, privacy, store policy review | writes `proposals/compliance/` | Connie, COPPA, PIPEDA, Law 25, Royal Jelly, kid mode, Canadian partners | tools Read,Grep,Glob,Write; `model: sonnet` | Ruth briefs | drop (game/legal domain; "no memory, cite research, not a lawyer" pattern could become template) | optional template |
| .claude/agents/audiophile.md (Andrew) | Curates licensed audio | writes `audio/<slug>.md`, downloads via curl | Andrew, ukulele, Aesthetic & Tone, licences, Connie | WebSearch, WebFetch, Bash; `model: haiku` | `_templates/audio-list.md` | drop (game audio) | - |
| _templates/agent.md | Blank agent definition with frontmatter + contract/how-you-work/return skeleton | placeholders | "Chill Bee Game, cozy mobile beekeeping idle game", GDD.md, `_meta/team.md`, "{shelf}/CONTEXT.md" | frontmatter `tools:`/`model: {opus|sonnet|haiku}` | hiring-manager, `_meta/team.md` | port + config (project blurb, source-of-truth file, roster path, model names to project.json) | core (-> `roles/_template.md`) |

## Neutral role mapping

- script-runner <- Rex (script-runner.md)
- doc-auditor <- Doris (doc-auditor.md)
- critic <- Clara (content-critic.md) as primary template; Vera (style-critic.md) a second instance sharing the verdict-block + scores + round-diff shape
- maker <- William (writer.md) as the generic template; Patricia, Bob, Gerard, Quinn are optional specialisations
- researcher <- Ruth (research-assistant.md)
- hiring-manager <- Martin (hiring-manager.md)
- Drop or optional template only: Milo, Terry, Connie, Andrew

## (1) Skills: steps and wording needing neutralisation

**dream**: 0 sync gate (git fetch/status; refuse if behind, memory dirty, handoff says other machine unpushed) -> 1 window from newest dream draft -> 2 three reader subagents write files -> 3 propose Add/Change tables, verify claims against repo -> 4 designer approves -> 5 apply with Edit + `links.py` -> 6 leave uncommitted.
- "three Sonnet subagents" -> "three parallel read-only helpers on a cheap model if the tool supports delegation, else do the three reads sequentially".
- "Show tables and ask which rows" -> structured question tool if there is one, else numbered options.
- "Claude Code has no built-in consolidation... autoDreamEnabled" -> delete.
- "memory travels via git / `_meta/memory`" -> path from `project.json`; "Edit" -> "targeted line edit".

**end-of-day**: 0 hooksPath + memory dir setup -> 1 export sessions -> 2 decision log (D<n>, Toronto dates, learnings) -> 3 rebuild + publish decision page -> 4 sync_docs, stage, doc audit (Doris), fix findings -> 5 checks (consistency, tests, index, links) -> 6 commit (no push unless asked; tag with yes) -> 7 report.
- `.claude/settings.local.json` `autoMemoryDirectory` -> adapter-specific; core says "point the tool's memory at `_meta/memory/` if it supports that".
- Export of Claude session.jsonl -> optional per-tool exporter; skip if none.
- "publish with the Artifact tool to url ..." -> "publish the page if a publisher exists, else leave the HTML file"; remove the hard-coded artifact URL (config).
- "run Doris headless" -> "run the doc-auditor role (separate agent or `doc_audit.py` wrapper)".
- Timezone America/Toronto and branch `main` -> `project.json`.
- Commit attribution line: "end with attribution lines the session's instructions give" is fine as is.
- Steps 5-6 checks are floor material (pre-commit/CI).

**next**: 1 run status.py -> 2 read handoff NEXT/Still open -> 3 offer 2-3 jobs -> 4 start nothing.
- "offer them in AskUserQuestion" -> "ask with the structured question tool if there is one, else numbered options".
- Route table owner labels: generic "owner from the AGENTS.md route table".

**planner**: 1 user story + acceptance criteria, ask unknowns -> 2 read code/learnings -> 3 cut tasks by file for subagents -> 4 checkpoints -> 5 how-it-runs text -> 6 proof by breaking edits -> 7 fresh-agent plan review, hand over.
- "AskUserQuestion" -> structured-question wording above.
- "launch parallel tasks as subagents in one message" -> "in parallel if the tool supports it, else sequentially".
- "general-purpose subagent" -> "a fresh agent/session with no context".
- "run /clear" -> "start a fresh session".
- Godot/Rex/`--time-scale 6`, `[[wiki-links]]`, game-feature scope line -> config / remove.
- "never --no-verify" fine (floor).

**status**: run status.py, show output, <=3 lines. Only `/status` wording and "STOP" terms need removing.

**icm-architect**: already tool-neutral (README says works in Codex, Gemini, Cursor, Copilot, Claude). Only ship as is with LICENSE.

## (2) Frontmatter fields across agents

- `name` (all), `description` (all; "Use when..." trigger), `tools:` (comma list of Claude tool names: Read, Grep, Glob, Write, Edit, Bash, WebSearch, WebFetch), `model:` (opus/sonnet/haiku). Skills: `name`, `description`; icm-architect adds `license: MIT`.
- Neutral `roles/<name>.md` should hold `name`, `description`, `capabilities:` (read, search, write, edit, shell, web-search, web-fetch) and `model_tier:` (high / medium / low) rather than vendor names.
- Claude Code adapter: map capabilities to `tools:`, tier to opus/sonnet/haiku, write `.claude/agents/`.
- Kilo Code: custom modes in `.kilocode/modes` / `.kilocodemodes` (YAML: slug, name, roleDefinition, whenToUse, groups: read/edit/command/browser/mcp, optional file-regex limits on edit; model chosen per mode profile, not in the definition).
- Codex: no per-role tools/model in AGENTS.md; roles are prompt sections or separate profiles/skills (`.agents/skills`); model + sandbox/approval set in `config.toml` profiles. Read-only roles map to a read-only sandbox.
- Cursor: `.cursor/rules/*.mdc` with `description`, `globs`, `alwaysApply`; no tool or model restriction.
- Read-only roles (Doris, Clara, Vera) should carry an explicit `read-only: true` flag because several tools cannot enforce it by tool list; the floor must catch it.

## (3) Uncertain rows

- end-of-day: mixes core (log, checks, commit) with Claude-only parts (transcript export, Artifact publish, autoMemoryDirectory); split or keep as one with optional steps?
- dream: depends on the designer's two-machine git sync and the memory folder convention; may be too workflow-specific to ship.
- planner: "tooling work only; game features are specs" is a repo rule; generalising means choosing what the neutral scope is.
- Quinn (qa-build-engineer): mostly Godot-specific rules but the test-must-fail-first and interaction checklist ideas are general; template or drop?
- Connie: game/legal domain but "cite research, no memory rules, not a lawyer" is a reusable compliance-critic shape.
- Vera vs Clara: whether to ship one critic template with two examples or two roles.
- Rex: whitelist of scripts (game-only) vs the contract "run exactly the given commands" (general); the whitelist must come from config.
- Role mapping "maker": five agents (William, Patricia, Bob, Gerard, Quinn) fit it loosely; one generic maker or per-domain examples.
