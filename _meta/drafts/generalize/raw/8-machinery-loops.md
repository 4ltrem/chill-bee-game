# Machinery inventory: loop scripts (session 3, step 1)

Reader: one Sonnet subagent, read-only. Small files in full; files over ~800 lines (generate 566 in full, goal_agent 2701, test_generate 1625, test_goal_agent 1636) by docstring, args, agent-launch and path sites, rest skimmed.

| path | what it does | domain names | Claude Code-specific | verdict | layer |
|---|---|---|---|---|---|
| generate.py | research → maker → voice_check → critic → revise; blackboard; token cap; run log | writer/content-critic/research-assistant, William/Ruth, Bee Journal | **owns the one agent seam**: `run_agent` l.133-176 (`claude -p --agent X --output-format stream-json --verbose --permission-mode acceptEdits --allowedTools ... [--max-turns]`), `stream_agent` l.89-130, `keep_transcript` l.173-199, `CHILLBEE_HEADLESS` | port + config (runner → adapter, loop → core) | core + adapter |
| test_generate.py | tests with fake agents, temp workspace | names, `.claude/agents` fixtures, model ids | log_subagent tests assume stream-json | port + config (split; Claude parts to adapter) | core |
| voice_check.py | measured voice/citation rules | T-rules, GDD Glossary, Sources line | none | template | core |
| voice_terms.json | banned/confirmed terms | game terms | none | port + config (data) | core |
| critic_check.py | critic on known-bad fixtures | fixture content | via run_agent l.46 | template | core |
| source_cache.py | brief quotes by URL for the critic | `research/`, 180 days | none | port + config | core |
| style_loop.py | sandboxed refiner: fix, render, measure, critic, patch, test gate, owner stops | Bob/Vera/Patricia, Godot render, V-rules | run_agent l.297, 474, 478 | template (skeleton core, render/gate hooks per project) | core |
| style_check.py | measured visual rules over .tres/.tscn | Godot parsing, palette, V-rules | none | template | core |
| style_critic_check.py | critic regression for images | V-rules, fixtures | run_agent l.56 | template | core |
| goal_agent.py | spec → goals → score → build with fresh agents → checks → ≤2 fix rounds → checkpoint | Patricia/Bob/Quinn/Vera, Godot suites, spec grammar | run_agent wrapper l.1371-1392 (tool lists, transient retry); budget_guard l.1429-1436 | port + config (engine) + template (Godot scan/impact) | core |
| test_goal_agent.py | tests with fixture game and fakes | fixture game | none (fakes) | port + config | core |
| spec_factcheck.py | doc-auditor marks spec claims TRUE/UNTRUE/UNCLEAR/NEW | doc-auditor, `game/specs` | run_agent l.138 | port + config | core |
| spec_lint.py | lint specs; `--staged` gate | view/overlay vocabulary | none | port + config | core + floor |
| compare_page.py | the one vote page (images, audio, text) | honey palette, Design Votes, `game/reports/votes` | none | port + config | core |
| compare_page_head.html | page head/CSS | palette, title | none | template | core |
| votes_server.py | local server storing votes as JSON | two paths, port 8765 | none | port + config | core |
| test_compare_page.py, test_votes_server.py | tests | none | none | port | core |
| contact_sheet.py | tile PNGs (Pillow) | docstring only | none | port (optional dep) | core |
| mutate.py | named faults on a copy; expect named tests to fail | mutations.json, godot_run | none | template (runner command to config) | core |
| test_mutate.py | tests with fakes | godot_run fake | none | port + config | core |
| test_registry.py | every test wired, every wired name exists | run_tests.gd, `t_` prefix | none | template | core + floor |
| test_test_registry.py | tests | .gd shapes | none | template | core |
| contract_check.py | names looked up exist; signals heard | Godot syntax | none | template | core + floor |
| code_map.py | slice map of scripts and scenes | GDScript regexes | none | template | core |
| audit_data.py | one-off course audit numbers | commit SHAs, dates | none | drop (one-off report) | - |
| shot_diff.py | mean pixel diff between folders | plan ref only | none | port (optional dep) | core |

## The agent runner seam

One subprocess launch: `generate.py:137-141`, run at `generate.py:99` (`Popen`, prompt on stdin, `CHILLBEE_HEADLESS=1`). Contract every caller uses: `run(agent, prompt, tools, max_turns) -> (text, usage{tokens, turns, cmd, max_turns, subtype, seconds, session_id, start, end, model})`, errors as `AgentError`, `error_max_turns` a soft stop. Needs: an event hook for `live`, a keep-transcript hook, an agent-definition lookup.

Callers: generate.py:356, 477, 520, 524; style_loop.py:297, 474, 478; goal_agent.py:1373 (via 1383, 1389, 2458); spec_factcheck.py:138; critic_check.py:46; style_critic_check.py:56; pick_match.py:117; doc_audit.py:58. Tests mock `run_agent`, so they port once the seam is pluggable.

## Uncertain rows

- goal_agent.py: the engine/Godot split needs a full read of 2701 lines.
- style_loop.py: core skeleton with render/gate hooks, or a template?
- test_generate.py ConsistencyTest/BuildToolsTest (l.755-1300) not read for Claude parts.
- compare_page palette: parametrize or template?
- test_registry/contract_check: Godot-only; floor "domain check" slots in project.json?
- contact_sheet/shot_diff need Pillow: break stdlib-only; mark optional.
