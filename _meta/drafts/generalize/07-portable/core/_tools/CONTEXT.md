# _tools: the workspace scripts

All standard-library Python, run by path: `python -I _tools/<name>.py` (never inline code; `check.py` rule 1). Every project name they need is in `project.json` (short, owner-facing) over the defaults in `project.reference.json`; `PROJECT_KEYS.md` explains each key. Tests: `python -I _tools/py_tests.py` runs every `test_*.py`.

## Guards and the floor

| Script | What it does |
|---|---|
| `check.py` | every guard rule: `check(action)` → allow / deny / warn + reason; `--staged` for the pre-commit floor |
| `precommit.py` | runs `checks.pre_commit` (the git hook) and `checks.ci` (`--ci`) |
| `project.py` | reads `project.json` over the defaults |
| `context_guard.py` | warns once at 50% and 75% of the context window; tools that report context call it (Claude Code: `context_hook.py`) |
| `runlog.py` | the run log CSV (`_meta/agent-runs.csv`): upsert, calibrate |

## Session and memory

| Script | What it does |
|---|---|
| `status.py` | branch and sync, uncommitted work, last commits, open stops, next decision ID, what runs now |
| `end_of_day.py` | the mechanical half of the end-of-day skill: setup check, export, regenerate docs, checks |
| `export_session.py`, `session_digest.py`, `run_cost.py` | session transcripts (where the tool keeps them) → `_meta/sessions/`, the owner's answers in order, cost per model |
| `decision_page.py` | one filterable HTML page from every `decisions.md` |
| `doc_audit.py` | runs the doc-auditor role on the day's diff |
| `sync_docs.py`, `consistency.py`, `links.py`, `index.py` | generated doc sections; roster ↔ roles ↔ routes; broken links; shelf indexes (`--check` modes for pre-commit) |
| `checkpoint.py` | commit WIP with the last check's counts; never pushes |
| `live.py`, `watch.py` | record every agent step of a headless run; follow it in a terminal |
| `rename_paths.py`, `md_to_pdf.py`, `py_tests.py` | folder moves with path rewrites; print PDFs; run the tool tests |

## Loops (templates: fill the domain parts)

| Script | What it does |
|---|---|
| `agent_runner.py` | one neutral way to run a role headless (presets: claude-code, kilo, codex) |
| `generate.py` | generate → check script → critic → revise, with round and token caps, on a run board |
| `prose_check.py` + `prose_terms.json` | measured rules for prose (template) |
| `domain_check.py` | measured rules for any artefact (template; one example rule) |
| `critic_check.py`, `critic_fixtures/` | the critic must catch every planted error in known-bad fixtures |
| `goal_agent.py` + `stack.py` | spec → goals → build the top one with fresh agents, checks, ≤2 fix rounds; `stack.py` is the part to fill for your stack |
| `refine_loop.py` | refiner on a sandbox copy, locked items restored, gate vs baseline, patch out |
| `spec_lint.py`, `spec_factcheck.py` | spec items have an owner and one change each; claims about the current state are true |
| `source_cache.py` | the checked quotes for the URLs a draft cites |
| `compare_page.py`, `votes_server.py`, `contact_sheet.py` | the one local review page (sections of ≤9 options), its server, image contact sheets |
| `mutate.py`, `code_map.py` | planted faults the tests must catch; a names map for briefs |
