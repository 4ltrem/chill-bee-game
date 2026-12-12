---
name: end-of-day
description: Close the owner's working day - export transcripts where the agent tool allows, log the day's decisions, rebuild the decision page, audit the docs, run the checks, and prepare the commit for the owner's yes. Use only when the owner says the exact phrase "end of work day" (or runs /end-of-day). Never on your own initiative mid-session.
---

# End of work day

The owner keeps a record of every working session. This routine is the same on every machine and every agent tool; what a tool cannot do is skipped and said.

Run the steps in order. Stop and report if a step fails; never commit over a failing check. The mechanical steps are one script: `python -I _tools/end_of_day.py prep` (step 0 check, step 1 export, generated docs, next decision ID) and `python -I _tools/end_of_day.py checks` (page rebuild, checks, staged-path guard). Each stops at its first failure.

## 0. Check this machine is set up

- `git config --get core.hooksPath` must print `.githooks` (the pre-commit floor). If not, run `python -I install.py --target <this tool>` again.
- Claude Code only: `.claude/settings.local.json` must hold `autoMemoryDirectory` pointing at `_meta/memory` (the installer writes it). Other tools read memory through `AGENTS.md`.

## 1. Export the session

Where the agent tool keeps local transcripts and the export extra is installed (Claude Code: `_tools/export_session.py --all`), the prep script copies every unexported transcript into `_meta/sessions/<date>-<id>/` (gitignored). Elsewhere, create `_meta/sessions/<date>-<short id>/` by hand for the decision log.

## 2. Log the day's decisions

In that folder, create or update `decisions.md` from `_templates/decisions.md`:
- Every decision made today that is not logged yet: process, architecture, rule and tooling decisions, and anything the owner decided or deferred. Single-draft decisions go in that file's frontmatter instead.
- Number them after the highest `D<n>` in any `_meta/sessions/*/decisions.md`, in the order they were made. Dates are the owner's local date.
- Format: `### D<n> · <YYYY-MM-DD> · <Topic> · <Title>`, then `- Label: text` bullets (`Decided` first, then `Why`, `Rejected`, `Files`).
- Rewrite `## Still open` as the full current list.
- Each decision that fixed something that broke gets a learning record in `_meta/learnings/` (copy `_templates/learning.md`; What broke, How noticed, Cause, How fixed, Prevention; `prevention: open` when none).

## 3. Rebuild the decision page

`python -I _tools/decision_page.py` rebuilds `_meta/sessions/decision-comb.html`. Where the agent tool can publish a page, republish it to the same link; otherwise tell the owner the file path.

## 4. Audit the docs against the day's changes

1. `python -I _tools/sync_docs.py` rewrites the generated sections.
2. Stage everything, then run the doc-auditor: `python -I _tools/doc_audit.py` (headless through `runner.py`; with no headless agent tool it saves the prompt for you to run by hand).
3. Fix every finding whose fix is a plain correction. A finding that needs a decision goes under `## Still open` and in the report.

## 5. Run the checks

`python -I _tools/end_of_day.py checks`: decision page, `consistency.py`, `py_tests.py`, `index.py` on `docs.index_folders`, `links.py`, then refuses staged transcripts. All must pass.

## 6. Prepare the commit, then stop

- `git status`; never stage `session.jsonl`, `subagents/`, `manifest.json` or `_meta/sessions/runs/`.
- Stage the day's work, including `_meta/memory/` and the decision log, and write the commit message: a short subject, a body with the main changes and the decision IDs, then `commit.trailer` from project.json if set.
- **Stop here and ask the owner** before committing. Commit only on their yes; push and tag only on a separate yes.

## 7. Report

Briefly: the session folder, the decision IDs added, the doc-audit findings and fixes, the page path, the commit (or that it waits for a yes), and anything still open for the next day.
