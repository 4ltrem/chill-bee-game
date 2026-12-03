# {Project name} - workspace

{One sentence: what this project produces, built by one owner directing AI agents.} What leaves it: `SPEC.md`, kept current with each accepted proposal, and the artefacts built from it.

## Where things live

| Path | What it holds |
|---|---|
| `SPEC.md` | the source of truth: every accepted decision |
| `GUIDE.md` | the approved style rules, numbered: **measured** rules (checked by script) and **judged** rules (checked by the critic) |
| `README.md` | public overview and the **Open questions** list (the only place open questions live) |
| `CONTEXT.md` | the design loop: request, propose, decide, apply, log, verify |
| `proposals/<role>/` | proposals, one shelf per proposing role, each file with a `status:` line |
| `{artefact shelf}/` | {what the maker produces}; one shelf per producing role |
| `research/` | sourced briefs: each claim with a verbatim quote, URL and date checked |
| `_meta/team.md` | the roster: roles, models, rules every agent follows |
| `_meta/agent-runs.md` | cost summary (rows in `agent-runs.csv`) and the daily budget |
| `_meta/learnings/` | one record per break; read `_index.md` and the matching records before changing a loop |
| `_meta/memory/` | the assistant's project memories; `session-handoff.md` is read first |
| `_meta/sessions/` | one folder per session: `decisions.md` committed, transcripts local |
| `_meta/drafts/<version>/` | unfinished work for a later session; the handoff links it |
| `_templates/` | blank starters for every output type |
| `_tools/` | scripts, listed in `_tools/CONTEXT.md` |
| `.claude/agents/` | one definition per roster row |

## Route by task

| If | Go to | Then stop at |
|---|---|---|
| a feature or structural change needs a proposal | **architect** → `proposals/design/` | the owner's decision |
| numbers need modelling | **modeller** → `proposals/numbers/` | the owner's decision |
| an artefact needs producing from an applied proposal | **maker** → `{artefact shelf}/` | the critic's verdict |
| an artefact needs checking | check script, then **critic** | PASS, or FAIL back to the maker (round cap 3) |
| real-world facts are needed | **researcher** → `research/` | the owner spot-checks one quote |
| tests, builds or renders need running | **runner** (cheap tier), dispatched by the main session only | its reply; failures go to their owner |
| an artefact is ready to verify | **verifier**: tests written from the spec (software), or every factual line checked against its brief (writing) | the owner's hands-on review |
| something touches legal, privacy, money or minors | **compliance** | its findings |
| a proposal was accepted | `CONTEXT.md` step 4 (apply) | link check passes |
| a skill gap no agent covers | **hiring** agent | the owner reviews the diff |
| tooling needs building | `planner` skill → plan file in `_meta/drafts/` | a fresh session builds it |
| a session starts, or "what's next" | `next` skill | the owner's pick: the session's one job |
| "end of work day" (exact phrase) | `end-of-day` skill | the commit, reported |

Delete the rows you don't use; add a row the day you add a role.

## The one rule

Nothing reaches `SPEC.md` until the owner has accepted it. Agents propose; they never edit the spec.

## Session flow

- One job per session, picked with `/next`.
- Search the files before asking; settled decisions are inputs. Ask in the question tool, a few at a time, recommended option first, a preview per option.
- Wait on background notices, never poll.
- Scripts go to the runner; small admin to a cheap subagent.
- Replies are at most 150 words; the work goes in files.
- Edit the lines that need it; write only inside the repo; drafts go in `_meta/drafts/<version>/`.
- Done = looked at + committed. A bug's test fails first.
- Small, clear cause: diagnose, make one fix, commit. Bigger or repeated: back to the owner agent.
- Same correction twice: propose a guard (hook, script or check), not another memory.
- When a job ends, rewrite `_meta/memory/session-handoff.md` (NEXT and Still open) before anything else.
- When the context guard warns: finish the step, rewrite the handoff, tell the owner to clear.
- Outward actions only on the owner's yes, each time: push, tag, publish, deploy, run a migration on shared data, send anything to real people, spend money, delete outside the repo.
- Secrets stay in the environment: no agent reads production credentials, and no key, token or `.env` file is written to the repo, a log or a brief.
