---
name: dream
description: Consolidate the project's memory - read the recent decision logs, commits and memories, then propose memories to add, merge, correct or prune, and apply only what the owner approves. Use when the owner says "dream", "consolidate memory", "clean up memory", or runs /dream, or when the memory index passes ~30 lines. Refuses to run on a copy that is not in sync with origin.
---

# Dream: consolidate memory

Memory lives in `paths.memory` (default `_meta/memory/`) and travels through git. A pass on a stale copy would undo or duplicate another machine's memories, so step 0 is a hard gate. Only the owner approves memory changes; this skill proposes, then applies the approved rows by editing lines.

## 0. Sync gate (refuse on fail)

Run `git fetch origin` and `git status -sb`. Stop, changing nothing, if the branch is behind its upstream, if the memory folder has uncommitted changes this session did not make, or if the handoff says another machine has unpushed work.

## 1. Choose the window

Since the newest `_meta/drafts/dream/*.md`; without one, everything: the decision logs (`_meta/sessions/*/decisions.md`), `git log --all` messages, and every memory file.

## 2. Read (cheap readers, in parallel)

If the agent tool can start subagents, brief three on the cheap tier, each writing one file to `_meta/drafts/dream/<date>/` and replying in at most 150 words; otherwise do the three reads yourself, one at a time:
- **decisions:** owner preferences (corrections, always/never, rejections, repeats), with D-numbers and how often each recurs.
- **commits:** preferences in commit messages, and work done by hand again and again.
- **memory:** memories that are stale, duplicated, contradicting or too long, each checked against the repo, plus index lines that no longer match their files.

## 3. Propose

Write `_meta/drafts/dream/<date>.md` with two tables: **Add** (preference, evidence) and **Change** (file, merge / correct / prune, reason). Check every claim that names a file, flag or count against the repo first. Drop any rule already in memory, in `AGENTS.md` or enforced by `check.py`. A correction seen twice is proposed as a guard, not a memory.

## 4. Owner approves

Show the two tables and ask which rows to apply (structured question tool if there is one, else numbered options). Apply nothing without that answer.

## 5. Apply

Edit only the needed lines. A new memory is a new file written in the seed format (rule, **Why**, **How to apply**); each delete needs the owner's yes. Update the `MEMORY.md` index line in the same pass. Then `python -I _tools/links.py` must report 0 broken links.

## 6. Leave it for end-of-day

Don't commit. The `end-of-day` skill commits memory with the day's other changes.
