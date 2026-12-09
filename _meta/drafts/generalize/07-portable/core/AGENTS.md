# Workspace

A project built by one owner directing a crew of AI agents. Project name, summary, source-of-truth file and owner label live in `_tools/project.json` (keys `project.name`, `project.summary`, `project.source_of_truth`, `project.owner`); this file says "the source of truth" for whatever file that names. What leaves this workspace: the source of truth, kept current with each accepted proposal, and the artefacts built from it.

Every path below is a default; `_tools/project.json` (key `paths.*`) can move any of them. Tool differences (hooks, subagents, question tool, slash commands) are listed in `CAPABILITIES.md`.

## Read first

1. `_meta/memory/MEMORY.md`: one line per standing rule the owner has set. Read the files it points to that touch your job.
2. The session handoff, `_meta/memory/session-handoff.md` (key `paths.handoff`): current state, NEXT and Still open. It is the first thing a fresh session reads.

## Where things live

| Path | What it holds |
|---|---|
| the source of truth (`project.source_of_truth`) | every accepted decision; the one authoritative document |
| `README.md` | public overview and the Open questions list (the only place open questions live) |
| `CONTEXT.md` | the design loop: request, propose, decide, apply, log, verify |
| `proposals/<role>/` | proposals, one shelf per proposing role, each file with a `status:` line |
| `research/` | sourced briefs: each claim with a verbatim quote, URL and date checked |
| `roles/` | one definition per role slot, tool-neutral; a tool's installer turns them into its own agent files |
| `.agents/skills/` | the workspace skills: `next`, `status`, `end-of-day`, `dream`, `planner`, `icm-architect` |
| `_meta/team.md` | the roster: roles, tiers, rules every agent follows |
| `_meta/memory/` | the project's standing rules, `MEMORY.md` index, and `session-handoff.md` |
| `_meta/learnings/` | one record per break: how it was noticed, its cause, fix and the check that prevents it; read `_index.md` and the matching records before changing a loop |
| `_meta/sessions/` | one folder per working session: `decisions.md` is committed, transcripts stay local |
| `_meta/drafts/<version>/` | unfinished work for a later session; the handoff links it |
| `_meta/agent-runs.md` | cost summary (rows in `agent-runs.csv`) and the daily budget |
| `_templates/` | blank starters for every output type |
| `_tools/` | the workspace scripts, listed in `_tools/CONTEXT.md`; settings in `_tools/project.json` |
| `CAPABILITIES.md` | what the tool you run in can and cannot do (hooks, subagents, question tool) |

Add a row the day you add a shelf; delete none without checking links with `python -I _tools/links.py`.

## Route by task

Roles are slots; each is defined in `roles/<id>.md`. Names are optional; nothing depends on them. If your tool cannot dispatch subagents, read the role file and do the job yourself in a fresh session, keeping to its contract.

| If | Go to | Then stop at |
|---|---|---|
| a feature or structural change needs a proposal | the **maker** role ([roles/maker.md](roles/maker.md), design work), writing to `proposals/design/` | the owner's decision |
| numbers need modelling | the **maker** role (numbers work), writing to `proposals/numbers/` | the owner's decision |
| an artefact needs producing from an applied proposal | the **maker** role, writing to its shelf | the critic's verdict |
| an artefact needs checking against the rules | the check script, then the **critic** role ([roles/critic.md](roles/critic.md)) | a PASS, or a FAIL back to the maker (round cap in `_meta/team.md`) |
| real-world facts or sources are needed | the **researcher** role ([roles/researcher.md](roles/researcher.md)), writing to `research/` | the owner's spot-check of one quote |
| a test suite, build or other script needs running | the **script-runner** role ([roles/script-runner.md](roles/script-runner.md)), dispatched by the main session | its reply; failures go to their owner |
| an artefact is ready to verify (optional role) | the **qa-verifier** role ([roles/qa-verifier.md](roles/qa-verifier.md)) | the owner's hands-on review |
| something touches legal, privacy, money or minors (optional role) | the **compliance-critic** role ([roles/compliance-critic.md](roles/compliance-critic.md)) | its findings report |
| a proposal was accepted | `CONTEXT.md`, step 4 (apply) | `python -I _tools/links.py` passes |
| a skill gap no role covers | the **hiring-manager** role ([roles/hiring-manager.md](roles/hiring-manager.md)) | the owner reviews the diff |
| docs need checking against the day's changes | the **doc-auditor** role ([roles/doc-auditor.md](roles/doc-auditor.md)), from the `end-of-day` skill | its findings: plain corrections fixed, decisions listed for the owner |
| tooling needs a plan before it is built | the `planner` skill | the plan file in `_meta/drafts/<version>/`, then a fresh session runs it |
| a session starts, or the owner says "next" or "what's next" | the `next` skill | the owner's pick, which is the session's one job |
| the owner asks for status | the `status` skill | report the facts; start nothing |
| the owner says "end of work day" (exact phrase) | the `end-of-day` skill | the owner's yes to the commit, then the report |
| memory needs consolidating ("dream") | the `dream` skill | the owner's pick of rows to apply |
| a folder needs structuring for agents | the `icm-architect` skill | the owner reviews the result |

Delete rows for roles you do not use; add a row the day you add a role.

## The one rule

Nothing reaches the source of truth until the owner has accepted it. Agents propose; they never edit it. A spec error an agent finds goes under a **Spec issues** heading in its output.

## Session flow

- One job per session, picked with the `next` skill (the owner says "next"). Do it up to its stop, then end the session's work.
- Search the files before asking; settled decisions are inputs. Put owner decisions in the structured question tool whenever your tool has one (AskUserQuestion in Claude Code, `question` in Kilo; a few questions at a time, recommended option first, a preview per option); only a tool without one gets numbered options in one short message.
- Wait on notices from background runs; never poll or sleep to wait.
- Scripts (tests, builds, renders) go to the script-runner role; small admin tasks go to a cheap-tier model, never a switch of the main session's model.
- Replies are at most 150 words, even when the owner asks for detail: the detail goes in a file (`_meta/drafts/<version>/`) and the reply names it. If you can't write the file, reply with the 150-word summary and offer it.
- Edit only the lines that need changing; write only inside the repo; unfinished work goes in `_meta/drafts/<version>/`, never temp.
- Done means looked at and committed; a bug's test fails first. Never say "fixed" without the commit that changed the cause.
- When a job ends, rewrite the handoff (NEXT and Still open) before anything else.
- On a context warning: finish the current step, rewrite the handoff, and ask the owner to start a fresh session.
- Outward actions (push, tag, publish, deploy, a migration on shared data, a message to real people, spending money, deleting outside the repo) only on the owner's yes, each time.
- A correction the owner makes twice becomes a guard (a hook, script or check), not another memory.

## Guards

The standing rules that can be checked mechanically are enforced by `_tools/check.py` (rules, by number): 1 no inline interpreter code; 2 edit lines only, no whole-file rewrites; 3 repo-relative paths in shell commands; 4 writes only inside the repo; 5 no publishing of files listed in `guard.no_publish`; 6 a live run's locked paths are not edited by hand; 7 restricted scripts run only as their allowed role; 8 no recursive delete across a link; 9 no secrets read or written (when enabled).

- If your tool runs hooks (see `CAPABILITIES.md`), its adapter calls the check before each action and relays a refusal with its reason; rewrite the call the way the reason says.
- If your tool runs no hooks, run `python -I _tools/check.py shell "<cmd>"` before any shell command that writes, deletes or runs code, and obey a deny. For file edits run `python -I _tools/check.py write <path>` or `edit <path>` first. The git pre-commit hook (`python -I _tools/check.py --staged`) catches the rest at commit time.
- Never bypass a hook (`--no-verify`) or the guard's override variables unless the owner says so in that session.
