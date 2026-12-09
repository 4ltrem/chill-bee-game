---
name: dream
description: Consolidate the project's memory - read the recent decision logs, commits and memories, then propose memories to add, merge, correct or prune, and apply only what the owner approves. Use when the owner says "dream", "consolidate memory" or "clean up memory", or when the end-of-day skill offers it. Refuses to run on a machine that is not in sync with origin.
---

# Dream: consolidate memory

Memory lives in the memory folder (`_tools/project.json` key `paths.memory`, default `_meta/memory/`) and travels between the owner's machines through git. A pass on a stale copy would undo or duplicate another machine's memories, so step 0 is a hard gate. Only the owner approves memory changes; this skill proposes, then applies the approved rows with targeted line edits.

## 0. Sync gate (refuse on fail)

```
git fetch origin
git status -sb
```

Stop and tell the owner, changing nothing, if any of these is true:
- the branch is behind its upstream, or the main branch (`project.main_branch`) is behind `origin`;
- the memory folder has uncommitted changes this session did not make;
- the session handoff (`paths.handoff`) says another machine has unpushed work.

## 1. Choose the window

Use the work since the last pass, read from the newest `*.md` in `<paths.drafts>/dream/` by date. Without one, use everything. The window covers:
- the decision logs in `<paths.sessions>/*/decisions.md`
- `git log --all` messages
- every file in the memory folder

## 2. Read (cheap readers, in parallel if your tool supports it)

Brief three read-only helpers on a cheap-tier model, each writing one file to `<paths.drafts>/dream/<date>/`. If your tool has no delegation, do the three reads yourself in turn and write the same three files.
- **decisions:** owner preferences (corrections, always/never, rejections, repeats), each with its D-numbers and a count of how often it recurs.
- **commits:** preferences in commit messages, plus work done by hand again and again.
- **memory:** memories that are stale, duplicated, contradicting each other or too long, each checked against the repo, plus the index lines that no longer match their files.

Each reader writes only its one file and replies in at most 150 words.

## 3. Propose

Write `<paths.drafts>/dream/<date>.md` with two tables:
- **Add:** each new preference and its evidence.
- **Change:** the file, the action (merge / correct / prune) and the reason.

Before writing them:
- Check every claim that names a file, flag or count against the repo; a reader can be wrong.
- Drop any rule that is already in memory, in `_meta/team.md` or enforced by a guard (`_tools/check.py`).
- A correction that appears twice in the decision logs is a candidate for a guard, not another memory: say so in the row.

## 4. Owner approves

Show the two tables and ask which rows to apply, with the structured question tool whenever your tool has one (see `CAPABILITIES.md`); only a tool without one gets numbered options. Apply nothing without that answer.

## 5. Apply

Use targeted line edits only. A new memory is a new file, and a pruned file needs the owner's yes for each delete. Update the matching `MEMORY.md` index line in the same pass. Then run:

```
python -I _tools/links.py
```

It must report 0 broken links. A dead `[[link]]` inside a memory is allowed (it marks a memory still to write).

## 6. Leave it for end-of-day

Do not commit. The `end-of-day` skill commits memory with the day's other changes.
