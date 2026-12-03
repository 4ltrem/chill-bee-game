# Tools to rebuild

Scripts, hooks and skills from the original workspace that carry over, each with a one-line spec. Rebuild from the spec, not by copying: the originals' bodies were not reviewed (raw/5 Skipped) and several hold domain names. All scripts are standard-library Python, run by path with the isolated flag (`python -I _tools/<name>.py`), never as inline code.

**When to build:** Tier 1 in week 1. Tier 2 when its **trigger** happens, Tier 3 only for the loop that needs it. A guard enters after the second repeat of the same correction (P20), not before.

## Tier 1: week 1

| Tool | Kind | Spec | Origin |
|---|---|---|---|
| `links.py` | script, pre-commit | list every relative link and input path that doesn't resolve; exit 1 on any | `_tools/links.py` |
| `index.py` | script | write `_index.md` for each shelf, one line per file from frontmatter and heading | `_tools/index.py` |
| `runlog.py` | library | append/upsert rows to `_meta/agent-runs.csv` (two token measures, turns, duration, plan % before/after) | `_tools/runlog.py` |
| `log_subagent.py` | SubagentStop hook | one run-log row per finished subagent, with the main session's tokens over the same span; never fails the session | `_tools/log_subagent.py` |
| `log_session.py` | Stop hook | one run-log row per main session; skips headless runs | `_tools/log_session.py` |
| `statusline.py` | status line | show plan usage and what runs now; save usage readings for calibration | `_tools/statusline.py` |
| `guard_shell.py` | PreToolUse hook (shell, write) | refuse and name the right way: (1) inline interpreter code, (2) in-place or whole-file rewrites of existing files, (3) leading `cd` / absolute repo paths, (4) writes outside the repo; (5) if the project has credentials: reads of `.env`/secret stores and writes of key-shaped strings (added after the kit test, no origin here) | `_tools/guard_shell.py` rules 1-4 |
| `next` | skill | run `status.py`, read the handoff's NEXT and Still open, offer 2-3 jobs with owners in the question tool, start nothing until picked | `.claude/skills/next/` |
| `status.py` | script | branch and sync, uncommitted work, last commits, open stops, next decision ID, usage, what runs now | `_tools/status.py` |

## Tier 2: when the trigger happens

| Tool | Kind | Trigger | Spec | Origin |
|---|---|---|---|---|
| `context_guard.py` | PostToolUse + UserPromptSubmit hook | first session that runs long | warn once at 50% and 75% of the context window (window size from settings, per model) | `_tools/context_guard.py` |
| `budget_guard.py` | PreToolUse hook (Agent) | first time a usage limit is near or hit | deny a launch when the agent's average cost would push the short window past 95%, or the week is at 95%, or a heavy agent runs the week ahead of pace; warn at 65%; owner override file | `_tools/budget_guard.py` |
| `checkpoint.py` | script | first loop that stops waiting for the owner | commit WIP with the last check's counts in the message; refuse on detached head or a live-run lock; never push. If pushing `main` deploys, checkpoint to one long-lived work branch instead | `_tools/checkpoint.py` |
| `export_session.py` | script | first end-of-day | copy unexported transcripts into `_meta/sessions/<date>-<id>/` (not committed) | `_tools/export_session.py` |
| `session_digest.py` | script | a session ended without a decision log | print the owner's messages and question answers in order | `_tools/session_digest.py` |
| `decision_page.py` | script | 30+ decisions | build one filterable HTML page from every `decisions.md`, with a Still open pane; warn on out-of-time IDs | `_tools/decision_page.py` |
| `end-of-day` | skill + `end_of_day.py` | first day with commits | exact phrase only. Script: setup check, export, regenerate docs, checks. Skill: decisions, doc audit, learnings, commit; push/tag on yes | `.claude/skills/end-of-day/`, `_tools/end_of_day.py` |
| `doc_audit.py` | script + doc-auditor agent | docs found stale once | run the read-only auditor on the staged diff; print `DOC AUDIT` rows citing the contradicting line | `_tools/doc_audit.py` |
| `sync_docs.py` | script | a doc section repeats code or config | rewrite sections between `<!-- generated -->` markers; `--check` mode | `_tools/sync_docs.py` |
| `consistency.py` | script, pre-commit | docs found stale twice | generated sections current; roster ↔ definitions ↔ routes; every top-level path in the maps | `_tools/consistency.py` |
| `compare_page.py` | script | first choice the owner can't make from a short description | add a section to the one vote page: ≤9 options (images, audio players, or text passages too long for a question preview), 3 columns, yes/maybe/no + note, unique safe IDs, earlier rounds collapsed | `_tools/compare_page.py` |
| `contact_sheet.py` | script | first review of 5+ images | tile a folder of images into one labelled sheet | `_tools/contact_sheet.py` |
| `live.py`, `watch.py` | script | first headless run that looks hung | record every agent step, check and commit to a local log; follow it in a terminal | `_tools/live.py`, `watch.py` |
| `run_cost.py` | script | first cost report | price transcripts at list rates per model and token type | `_tools/run_cost.py` |
| `dream` | skill | memory index past ~30 lines | sync check, cheap readers on decisions/commits/memory, Add/Change/Prune proposal, apply approved rows only | `.claude/skills/dream/` |
| `planner` | skill | first tooling job over ~1 hour | one plan file (goal, read-first, tasks by file, checkpoints, proof by breaking changes); no code; a fresh session builds | `.claude/skills/planner/` |
| `rename_paths.py` | script | first folder restructure | `git mv` by an old→new map, then rewrite path strings; dry run by default | `_tools/rename_paths.py` |
| `md_to_pdf.py` | script | first printed deliverable | Markdown to print PDF with a page-count gate | `_tools/md_to_pdf.py` |
| `py_tests.py` | script | 3+ tool test files | run every `_tools/test_*.py` in parallel, `--only` | `_tools/py_tests.py` |

## Tier 3: per loop

| Tool | Loop | Spec | Origin |
|---|---|---|---|
| `generate.py` | generate, critique, revise | run research → maker → check script → critic → revise; round and token caps; writes the blackboard; slices per agent | `_tools/generate.py` |
| `test_generate.py` | same | test the loop with fake agents in a throwaway workspace: order, parsing, caps, crash handling | `_tools/test_generate.py` |
| `<domain>_check.py` | same | measure the guide's measured rules; blocking rows skip the critic | `voice_check.py`, `style_check.py` |
| `critic_check.py` | same | run the critic on known-bad fixtures; exit 0 only if every planted error is caught | `_tools/critic_check.py` |
| `source_cache.py` | same, with research | print the brief's checked quotes for the URLs a draft cites, so the critic doesn't re-fetch | `_tools/source_cache.py` |
| `refine_loop.py` | sandboxed refiner | refiner on a sandbox copy; guard restores locked items; gate vs baseline; undo failing turns; output a patch | `_tools/style_loop.py` |
| `goal_agent.py` | spec, goal by goal | parse goals, scan evidence, score, build top goal with fresh agents on slices, checks, ≤2 fix rounds with one owner, checkpoint, re-scan; refuse a build on untrue spec claims | `_tools/goal_agent.py` |
| `spec_factcheck.py` | goal | one auditor call marks each claim about current state TRUE/UNTRUE/UNCLEAR/NEW | `_tools/spec_factcheck.py` |
| `spec_lint.py` | goal | FAIL a change with no owner line or several items in one line; WARN on change words with no quantity | `_tools/spec_lint.py` |
| `<domain>_check.py` for prose | writing | measured rules per section: word count, banned words, a citation on every sentence tagged as a fact, reading level | `voice_check.py` (generalised) |
| `test_run.py` | any with tests | run suites with a short summary; `--only`, `--changed`, shards; parse error stops the rest | `_tools/godot_run.py` |
| `mutate.py` | any with tests | apply named faults to a copy; expect named tests to fail; already-red catch = BROKEN | `_tools/mutate.py` |
| `test_registry.py` | any with tests | every test is wired to run; every wired name exists | `_tools/test_registry.py` |
| `contract_check.py` | two builders | every name one side looks up exists on the other side; every event has a listener | `_tools/contract_check.py` |
| `shot_diff.py` | any with renders | mean pixel difference per image between two render folders | `_tools/shot_diff.py` |
| `render_moments.py` | any with renders | render the fixed list of review moments by script; an agent only for a new moment | `_tools/ui_shots.py` |
| guard rules 5+ | hook | add a numbered rule per repeated correction: one vote page; no edits to files a live run reads; scripts only in the runner's shell; no recursive delete through links | `_tools/guard_shell.py` rules 5-8 |

## Not carried over

Engine-specific runners and renderers, asset generators, audio cutters, the deadline audit script and its numbers (see the appendix of [../06-gaps.md](../06-gaps.md)).
