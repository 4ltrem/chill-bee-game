---
name: end-of-day
description: Close the owner's working day - log the day's decisions, run the doc audit and the checks, and ask before committing. Optional steps export the session transcript and republish a decision page if the tool supports it. Use only when the owner says "end of work day", "done for the day", "wrap up" or "end of day". Do not run it on your own initiative mid-session, and "closing a session" is not "end of day".
---

# End of work day

The owner keeps a record of every working session. This routine is the same on every machine; everything it needs is in the repository. Settings come from `_tools/project.json` (keys named below).

Run the steps in order. Stop and report if a step fails; never commit over a failing check. Steps marked optional run only if your tool supports them; skip them silently otherwise.

The mechanical steps are one script: `python -I _tools/end_of_day.py prep` runs step 0's check, the export (if an exporter exists) and the generated-docs sync, and prints the next decision ID; `python -I _tools/end_of_day.py checks` runs the page rebuild, the checks and the staged-path guard. Each stops at its first failure. The sections below say what each step does and what stays yours: the decision log, the doc audit, the commit question.

## 0. Check this machine is set up

- `git config --get core.hooksPath` must print the hooks folder the package installed (`.githooks`). If not, run `git config core.hooksPath .githooks`: it enables the pre-commit hook, which refuses a commit whose docs contradict the code or whose links break.
- Memory: the project's memories live in the memory folder (`paths.memory`, default `_meta/memory/`) and travel with git. If your tool keeps its own per-user memory elsewhere and can be pointed at that folder, point it there and tell the owner it takes effect from the next session. Copy any memory the folder lacks into it and add it to `MEMORY.md` first.

## 1. Export the session (optional)

If an exporter exists for your tool (`python -I _tools/export_session.py --all`), run it. It copies each transcript not yet exported, or changed since, into `<paths.sessions>/<date>-<id>/`. Transcripts are not committed; they hold everything read. If there is no exporter, skip this step and write the decision log from the conversation and the git diff.

## 2. Log the day's decisions

In the session folder (create it under `paths.sessions` if needed), create `decisions.md` from `_templates/decisions.md` if it does not exist; otherwise update it (the routine may run twice in one session).

- Add every decision made that is not logged yet: process, architecture, model, rule and tooling decisions, and anything the owner explicitly decided or deferred. Decisions about a single draft or proposal belong in that file's `decided:` / `decision:` frontmatter, not here, but a deferral or a rule change that came with them does belong here.
- Number them after the highest `D<n>` in any `<paths.sessions>/*/decisions.md` (IDs are global across sessions and machines), in the order they were made, not the order you write them.
- Dates are the owner's local date in `project.timezone`, never UTC: a decision made at 02:51 UTC may belong to the previous local day. A session past midnight gets both dates.
- Use the strict format the template shows: `### D<n> · <YYYY-MM-DD> · <Topic> · <Title>`, then `- Label: text` bullets (`Decided` first, then `Why`, `Rejected`, `Files`, or another label). Reuse an existing topic name when one fits.
- Rewrite `## Still open` as the full current list: carry over unresolved items from the newest previous log, drop resolved ones, add new ones.
- Write for the owner reading it later: plain sentences, what was decided and why, real file paths.
- For each decision that fixed something that broke (a bug, a repeat failure), add a record to `paths.learnings` if it has none, following its `CONTEXT.md` (copy `_templates/learning.md`; What broke, How noticed, Cause, How fixed, Prevention). A fix with no prevention gets `prevention: open`. Then `python -I _tools/index.py <paths.learnings>`.
- A correction the owner made twice today is a guard candidate: list it under `## Still open` as "propose a guard".

## 3. Rebuild the decision page (publish is optional)

```
python -I _tools/decision_page.py
```

It rebuilds the page from every session's log into `<paths.sessions>/decision-comb.html`. If your tool can publish a page and the owner has a published link for it (kept in the handoff or a memory), publish the file to that same link; otherwise leave the HTML file where it is.

## 4. Audit the docs against the day's changes

Docs must stay true without the owner checking them. Three layers do that; this step runs the third.

1. `python -I _tools/sync_docs.py` rewrites the generated sections (facts copied from code and config).
2. Stage everything (`git add -A`), then dispatch the **doc-auditor** role (`roles/doc-auditor.md`) with the staged diff since the last commit and the changed-file list. Run it as a separate agent if your tool supports that; otherwise `python -I _tools/doc_audit.py` runs it headless, and failing that read the role file and do the audit yourself in this session. It replies `DOC AUDIT: CLEAN` or a table of statements the day made untrue. If the day already has commits, give it the whole day's range, not only the last commit.
3. Fix every finding whose fix is a plain correction to match the source of truth. If a finding needs a decision (the doc may be right and the code wrong), do not guess: list it under `## Still open` in the decision log and in the report.
4. Fixed findings go in the report.

## 5. Run the checks

`python -I _tools/end_of_day.py checks` runs the project's checks (key `checks.pre_commit` and the test command in `checks.ci`), then refuses staged transcripts. All must pass. If the script is missing, run each command those keys list, one at a time.

## 6. Ask, then commit

- `git status`, and confirm nothing that should stay local is staged (transcripts, subagent folders, run manifests).
- **Stop here and ask the owner** (the structured question tool whenever your tool has one, see `CAPABILITIES.md`; only a tool without one gets numbered options): show the staged file list and a proposed commit message (a short subject line, a body listing the main changes and the decision IDs added). Commit only after their yes.
- Commit on the current branch (`project.main_branch` unless the owner says otherwise), on top of the step checkpoints. End the message with `commit.attribution` from the project settings, if set, and any attribution lines the session's instructions give.
- **Tag a shipped state** only when the owner has accepted the build and says yes to the tag.
- Do not push unless the owner asks. Push only a green main branch, with a timeout and without interactive login prompts, so a hidden prompt can't hang it.

## 7. Report

Tell the owner, briefly: the export folder (if any), the decision IDs added, what the doc-auditor found and what was fixed, the commit hash, and anything still open that needs them at the start of the next working day.
