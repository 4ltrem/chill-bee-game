---
name: planner
description: Turn an agreed goal for the project's tooling (a `_tools/` script, a skill, a role, a loop, a guard rule) into one plan file - goal and done, read-first list, tasks cut by file, checkpoints, how it runs, proof by breaking changes - for a fresh session to build. No code is written while planning. Use when the owner says "plan this", "make a plan", or runs /planner on tooling work.
---

# Planner

Step two of: agree the goal → **plan** → start a fresh session → run the plan there.

**Scope.** Tooling: `_tools/`, `.agents/skills/`, `roles/`, `_templates/`, the floor, loops. Product work goes through the project's own spec flow (`goal_agent.py` if the project uses it); if the goal is product work, say so and stop.

**Output.** One file, `_meta/drafts/<version>/plan-<slug>.md`, with frontmatter `type: plan`, `status: draft`, `description:`, and these sections in order: **Goal and done**, **Read first**, **Tasks**, **Checkpoints**, **How to run it**, **Proof**, **Progress** (empty). Write no code and change no other file while planning.

## 1. Start from the agreed goal

Write it as a user story ("As the owner, I want … so that …") with numbered, checkable acceptance criteria. First look up anything unclear in the spec, `_meta/learnings/_index.md`, the decision logs and the handoff; ask the owner only what they don't answer (structured question tool if there is one, else numbered options).

## 2. Read before you write

Read what the change touches: `_tools/CONTEXT.md`, the learnings that name the script, the affected `CONTEXT.md` files. For each change find its callers, the floor (`.githooks/pre-commit`, `project.json` `checks`) and the tests. **Read first** lists files with line numbers and why, and the code to copy (file:line), so a session that has never seen the repo can build from it.

## 3. Cut the work

Split tasks by file: no file owned by two tasks in one checkpoint. Each task gives the change, its files, the code to copy, the pitfalls (from learnings) and the one command that proves it. Mark what runs in parallel. Pick the cheapest owner that fits; briefs carry only their task's rows.

## 4. Set the checkpoints

Group tasks into checkpoints that each work alone, each with a named check (command and expected result). One at a time: run the check, commit, write the evidence into **Progress**, then the next.

## 5. Write how it runs (into the plan)

- The lead (main session) reads the whole plan and writes no code.
- Parallel tasks start together where the agent tool has subagents; one by one where it doesn't. Each brief: its task, its files only, edit only the needed lines, a reply of at most 150 words with files changed and the command result, no git.
- Only the lead runs the check, commits and updates **Progress**, through the pre-commit floor, never skipping it.
- Long test and build runs go to the script-runner; tooling tests the lead runs by path with `python -I`, never inline code.
- Anything unplanned is written into the plan before it is built; a break gets a learning record.
- If the context is half full after a checkpoint, write the next one into **Progress** and stop for a fresh session.
- At the end the lead rewrites the handoff (NEXT and Still open), commits it, and tells the owner to start a fresh session.

## 6. Define the proof (into the plan)

- Per acceptance criterion: the test that proves it and a one-line breaking edit that must make it fail.
- The whole-build commands: affected tests, `python -I _tools/links.py`, `python -I _tools/consistency.py`, any manual step.
- At the end: apply each breaking edit, confirm the failure, revert it with the exact inverse edit.
- Check the actual files before each commit, not the reports. Commit only when every check passes.
- Use the result once through its real entry point.

## 7. Check the plan, then hand it over

Give the plan's path (not your conclusions) to a fresh reviewer, a subagent if the tool has them, to answer: does it serve the goal, is it complete, is it safe, can it be built right the first time. Write every finding into the plan. Then tell the owner in two lines: the plan's path, and to start a fresh session with "run the plan at <path>".
