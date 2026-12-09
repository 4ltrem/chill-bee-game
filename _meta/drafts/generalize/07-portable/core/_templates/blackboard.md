---
loop: {generate | refine | goal | ...}
slug: {run subject}
run: {n}
previous_run: {path, if this revises an earlier run}
started: YYYY-MM-DD
max_rounds: 3
max_tokens: {cap}
result: {running | draft | needs-review | pass | done | stopped | paused | blocked | waiting-owner | failed}
---
# {Loop}: {slug} (run {n})

The shared record of this run. **The loop script writes every section and hands each agent only the slice it needs; no agent reads this file.** Inputs (briefs, drafts, renders) are linked, never copied. What agents and checks return (verdicts, replies, scores) is written here. A finished or failed run is never overwritten; a revision opens a new run folder.

## Request
{what the run was asked to do; the command that started it}

## Round 1
{full: link to the round-1 artefact snapshot; the check-script table}

### Check script, round 1
| Rule | Item | Measured | Limit | Blocking? |
|---|---|---|---|---|

### Critic, round 1
{verdict block as returned: PASS/FAIL, each check scored 0-10 with a one-line reason; below 6 needs a blocking row; a "Checked" list}

## Round 2
{only what changed: the maker's diff, the critic's new verdict}

## Waiting for the owner
{only if the run stops for a creative choice or a failed fix: what it waits on, the vote-page link, the command to resume}

## Resumed YYYY-MM-DD
{the command and the owner's answer}

## Result
{always last, rewritten at each stop: summary, transcript links, placeholders taken (for the next hands-on review), per-call table}

| Call | Total processed | Final context | Turns | Duration |
|---|---|---|---|---|
| {agent, round n} | {tokens} | {tokens} | {n} | {s} s |
| **Total** | **{tokens}** | | | |
