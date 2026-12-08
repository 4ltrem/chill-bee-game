# _tools: the scripts

Standard-library Python, run by path from the repo root: `python -I _tools/<name>.py`. Every project name they need is in `project.json` (read through `project.py`).

| Script | What it does |
|---|---|
| `check.py` | every guard rule: `check(action) -> allow/deny + reason`; `--staged` for the floor |
| `hook_shim.py` | turns an agent tool's hook JSON into a `check.py` action and the decision back (claude-code, codex, cursor, kilo) |
| `context_guard.py`, `transcripts.py` | warn once at 50% and 75% of the context window; read each tool's transcript where it can be read |
| `floor.py` | what the pre-commit hook and CI run: compile every script, then `checks.pre_commit` / `checks.ci` |
| `runner.py` | the one agent-runner interface (claude-code, kilo, codex, manual) every loop uses |
| `status.py` | branch, uncommitted work, last commits, loop runs, newest test run, STOPs, next decision ID |
| `links.py`, `consistency.py`, `sync_docs.py`, `index.py` | broken links; docs vs code and roles; generated doc sections; shelf indexes |
| `end_of_day.py`, `decision_page.py`, `doc_audit.py` | the end-of-day skill's mechanical steps, decision timeline page, headless doc audit |
| `checkpoint.py` | WIP commit with the last test counts; refuses on detached HEAD or a live run lock |
| `live.py`, `watch.py` | what runs now; follow it in a terminal |
| `compare_page.py`, `votes_server.py` | the one local votes page and its server |
| `generate.py`, `source_cache.py` | generate → check → critique → revise loop; checked quotes for the critic |
| `goal_agent.py`, `spec_lint.py`, `spec_factcheck.py` | spec → goals → build loop (template sections marked); spec lint; claim fact-check |
| `style_loop.py` | sandboxed visual refine loop (render and gate are project commands) |
| `py_tests.py`, `test_*.py` | run every unittest file in parallel; the tests |
| `rename_paths.py` | move folders by a map and rewrite path strings (dry run by default) |
| `templates/` | fill per project: `prose_check`, `visual_check`, `code_map`, `test_registry`, `contract_check`, `critic_check`, `mutate` |
| `optional/` | image tools needing Pillow: `contact_sheet`, `shot_diff` |
