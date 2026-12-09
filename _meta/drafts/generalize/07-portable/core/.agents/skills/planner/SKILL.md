---
name: planner
description: Turn an agreed goal for the project's tooling (a `_tools/` script, a skill, a role definition, a loop) into one plan file - goal and done, read-first list, tasks cut by file, checkpoints, how it runs, proof by breaking changes - for a fresh session to build. No code is written while planning. Use when the owner says "plan this" or "make a plan" about tooling work.
---

# Planner

Step two of: agree the goal, then **plan**, then start a fresh session, then run the plan there. Adapted from a third-party planner skill, with this workspace's rules for running it.

**Scope.** Tooling only: `_tools/`, `.agents/skills/`, `roles/`, `_templates/`, hooks and loops. If the goal is a feature of the product itself (anything the source of truth specifies), say so and stop: that is a spec, built by the project's own build process, not by this skill.

**Output.** One file, `<paths.drafts>/<version>/plan-<slug>.md` (the current version from the handoff; unfinished work goes in the drafts folder, never temp), with frontmatter `author: main-session`, `type: plan`, `status: draft`, `description:`, and these sections in order: **Goal and done**, **Read first**, **Tasks**, **Checkpoints**, **How to run it**, **Proof**, **Progress** (empty). Sections 4-6 are instructions for the session that runs the plan, so they are written into the plan itself. Write no code and change no other file while planning.

## 1. Start from the agreed goal

Write the goal as a user story ("As the owner, I want ... so that ...") with numbered acceptance criteria, each one checkable. Anything unclear goes to the owner with the structured question tool whenever your tool has one (see `CAPABILITIES.md`; numbered options only without one), before planning; first look it up in the source of truth, `<paths.learnings>/_index.md`, the decision logs and the handoff, and never ask what they already answer.

## 2. Read before you write

Read the code, docs and patterns the change touches: `_tools/CONTEXT.md` (what each script does), `<paths.learnings>/_index.md` and only the records that touch the change (what broke before and the check that now prevents it; grep the shelf for the script's name), the affected `CONTEXT.md` files. For each change, find what uses it and what depends on it (search the callers, the pre-commit hook, the tests). Ask the owner when that can't be found.

**Read first** lists files with line numbers and why, exact doc sections, and the existing code to copy (file:line). A new session that has never seen the repo must be able to build from it.

## 3. Cut the work for helpers

Split tasks by file: no file is owned by two tasks in the same checkpoint. Each task gives the change, its file(s), the code to copy (file:line), the pitfalls (from learnings where one applies) and the one command that proves it. Mark which tasks can run in parallel and say why any task must wait. Maximise parallel work if your tool can run helpers in parallel; otherwise the same cut gives the order.

Pick the cheapest owner that fits: a cheap-tier helper for script work, the matching role when the file is its own (the hiring-manager role for role definitions). Briefs are sliced: only that task's rows.

## 4. Set the checkpoints

Group tasks into checkpoints that each work on their own, each with a named check (a command and its expected result). Built one at a time: run the check, commit, write the result and evidence into **Progress**, then the next. A single-step change needs no checkpoints.

## 5. Write how it runs (goes into the plan)

- The lead (the main session) reads the whole plan and writes no code.
- At each checkpoint, launch every parallel task as a helper in one go (if your tool supports it). Each brief names its task, its files only, the quality bar (change only the needed lines), a reply of at most 150 words with the files changed and the command result, and forbids git.
- Only the lead runs the check, commits and updates **Progress**. Commits go on the main branch (`project.main_branch`) through the pre-commit hook, never with `--no-verify`; stage by path or glob.
- Test, build and render runs go to the script-runner role; tooling tests the lead runs by path with `python -I <script>`, never inline interpreter code.
- Anything unplanned is written into the plan before anyone builds it. Something that broke gets a record in `paths.learnings` (see its `CONTEXT.md`).
- If the context is half full after a checkpoint, write the next checkpoint into **Progress** and stop for a fresh session.
- After the last checkpoint, before the final report: the lead rewrites the handoff (NEXT and Still open) itself, even if a helper already touched it, commits it, and ends the report by asking the owner to start a fresh session.

## 6. Define the proof (goes into the plan)

- For each acceptance criterion: the test that proves it, and a one-line breaking edit that must make that test fail.
- The whole-build commands: the affected test files, `python -I _tools/links.py`, the project's consistency check if it has one, and any manual step (for a skill: run it once).
- At the end: apply each breaking edit, confirm the failure, then revert it with the exact inverse edit (never a reset or a checkout of the file).
- Before each commit, check the actual files, not the helpers' reports; send mismatches back or fix them. Commit only when every check passes, and never call it fixed without that commit.
- Finally, use the result through its real entry point (the command or phrase the owner will use) and confirm normal use still works.

## 7. Check the plan, then hand it over

Give the finished plan file to a fresh agent or session with no context (give it the path, not your conclusions) to read and answer four questions: does it serve the goal, is it complete, is it safe, can it be built right the first time. If your tool cannot start one, ask the owner to open a fresh session for the review. Write every finding into the plan. Then tell the owner, in two lines: the plan's path, and to start a fresh session and say "run the plan at <path>".
