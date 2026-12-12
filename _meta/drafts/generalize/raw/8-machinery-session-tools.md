# Machinery inventory: session and memory tools (session 3, step 1)

Reader: one Sonnet subagent, read-only, all 16 files + 5 live-pane files in full.

| path | what it does | domain names | Claude Code-specific | verdict | layer |
|---|---|---|---|---|---|
| end_of_day.py | `prep` (setup check, export, sync_docs, next D-ID) and `checks` (decision page, consistency, test_generate, index, links, staged-path guard) | `_meta/sessions/`, `.githooks`, index folders, NEVER_STAGED, Doris | autoMemoryDirectory check, Artifact hint | port + config | core (staged guard also floor) |
| export_session.py | copy session + subagent transcripts into `_meta/sessions/<date>-<sid8>/` | `_meta/sessions/` | all (`~/.claude/projects` munging, JSONL, meta.json) | port + config behind a transcript-source interface | adapter |
| session_digest.py | user messages + question answers in order | designer wording | transcript schema, AskUserQuestion result strings | port + config behind a "turn list" shape | adapter |
| decision_page.py | timeline HTML from every `decisions.md` | paths, `### D<n> · date · Topic · Title` | docstring only | port + config | core |
| doc_audit.py | doc-auditor headless on the staged diff; `DOC AUDIT` block; exit 1 on findings | HISTORY excludes, game name, Doris | `generate.run_agent` → `claude -p --agent` | port + config with an agent runner | core (diff/parse) + adapter (runner) |
| sync_docs.py | rewrite `<!-- generated -->` sections; `--check` | CREW.md, agent-runs.md, slug list | `.claude/agents` frontmatter | port + config (generators as plugins) | core |
| consistency.py | generated sections current; roster ↔ agent files; models; counts; README/AGENTS maps cover top-level items | team.md regex, model names, Ruth budget, generate.py defaults | `.claude/agents`, `.claude/skills` | port + config (generic checks) + template (roster checks) | core + floor |
| links.py | every relative link, consumes/produces, `@import`, Inputs paths | skip set | `@file` import (harmless) | port | core + floor |
| index.py | `_index.md` per shelf from frontmatter | NOT_NOTES list | none | port + config | core |
| checkpoint.py | WIP commit with last test counts; refuses on detached HEAD or run lock | `game/` paths, project.godot, run log format | hard-coded Co-Authored-By trailer | template (paths, version file, log glob, trailer to config) | core |
| live.py | registry of running agents/steps (`live.json`, `live.log`) | `_meta/usage`, `CHILLBEE_LIVE_TAG` | `.claude/agents` display names; `tool_line` parses stream-json | port + config (`tool_line` → adapter) | core + adapter |
| watch.py | terminal tail of live.log | via live | none | port | core |
| run_cost.py | price transcripts per model and token type | price table, "A7" | transcript format, Anthropic prices | port + config | adapter |
| rename_paths.py | `git mv` by map, rewrite path strings, dry run default | moves.tsv path, naming review | none | port + config (optional; reader said drop as a one-off) | core (optional) |
| md_to_pdf.py | Markdown → PDF via headless Edge with page gate | Edge path, A7 | none (Windows + Edge + `markdown`) | drop from core (optional user script) | - |
| py_tests.py | run every `_tools/test_*.py` in parallel | `_tools/` glob | none | port + config | core + CI |
| live-pane/ (5 files) | Claude Code side pane polling live.json | `_meta/usage` | Claude Code plugin/mod API | port as Claude adapter asset | adapter claude-code |

## Pre-commit candidates

Yes: links.py, consistency.py (already in `.githooks/pre-commit`), `sync_docs.py --check`, the `end_of_day.py` staged guard. CI: py_tests.py. No: doc_audit (model call), export/digest/run_cost (home folder), live/watch, checkpoint, full end_of_day.

## Uncertain rows

- consistency.py roster/model/budget checks only make sense with a roster: optional module?
- checkpoint.py trailer hard-coded; should come from config or the harness.
- live.py env var rename touches generate.py, godot_run.py, statusline.py together.
- Kilo/generic transcript formats unknown: export/digest/run_cost may be no-ops there.
- rename_paths.py: optional port or drop.
