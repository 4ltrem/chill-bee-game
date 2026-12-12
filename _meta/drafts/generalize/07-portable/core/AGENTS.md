# {Project name} - workspace

{One sentence: what this project produces, built by one owner directing AI agents.} What leaves it: `SPEC.md`, kept current with each accepted proposal, and the work built from it.

**Read first, every session:** [_meta/memory/MEMORY.md](_meta/memory/MEMORY.md) and the memories it lists, then the handoff (`_meta/memory/session-handoff.md`, NEXT and Still open only). They are how the owner works; follow them from the first reply. Settings the rules below refer to (reply length, model tier, paths) are in [_tools/project.json](_tools/project.json).

## Where things live

| Path | What it holds |
|---|---|
| `SPEC.md` | the source of truth: every accepted decision (`project.source_of_truth`) |
| `README.md` | public overview and the **Open questions** list |
| [CAPABILITIES.md](CAPABILITIES.md) | what each agent tool can do, and how each rule is enforced in it |
| `roles/` | one neutral definition per agent role; the adapters generate each tool's agent files from them |
| `.agents/skills/` | the skills: `next`, `status`, `end-of-day`, `dream`, `planner`, `icm-architect` |
| `_tools/` | the scripts; `project.json` holds every project name they need; `check.py` holds every guard rule |
| `_templates/` | blank starters: handoff, decisions, learning, proposal, research brief, blackboard, shelf CONTEXT |
| `_meta/memory/` | the memories (`MEMORY.md` is the index) and `session-handoff.md` |
| `_meta/learnings/` | one record per break; read the matching records before changing a loop |
| `_meta/sessions/` | one folder per working session: `decisions.md` committed, transcripts local |
| `_meta/drafts/` | unfinished work for a later session, one folder per version; the handoff links it |
| `.githooks/` | the pre-commit floor: the same checks for every agent tool |

## Route by task

| If | Go to | Then stop at |
|---|---|---|
| an artefact needs producing | **maker** (`roles/maker.md`) | the critic's verdict |
| an artefact needs checking | the project's check script, then **critic** (`roles/critic.md`) | PASS, or FAIL back to the maker (round cap 3) |
| real-world facts are needed | **researcher** (`roles/researcher.md`) → `research/` | the owner spot-checks one quote |
| a test, build or render script needs running | **script-runner** (`roles/script-runner.md`), dispatched by the main session only | its reply; failures go to their owner |
| the day's docs need checking against the day's changes | **doc-auditor** (`roles/doc-auditor.md`), from the `end-of-day` skill | its findings |
| a skill gap no role covers | **hiring-manager** (`roles/hiring-manager.md`) | the owner reviews the diff |
| tooling needs building | `planner` skill → plan file in `_meta/drafts/<version>/` | a fresh session builds it |
| a session starts, or "what's next" | `next` skill | the owner's pick: the session's one job |
| "status", "where are we" | `status` skill | report what exists |
| "end of work day" (exact phrase) | `end-of-day` skill | the commit, waiting for the owner's yes |
| memory past ~30 lines, or "dream" | `dream` skill | the owner's approval of each row |

Delete the rows you don't use; add a row the day you add a role (`consistency.py` checks every role file has one).

## The one rule

Nothing reaches `SPEC.md` until the owner has accepted it. Agents propose; they never edit the spec.

## Session flow

- One job per session, picked with the `next` skill.
- Search the files before asking; settled decisions are inputs. Ask with the structured question tool if the agent tool has one, else as numbered options with the recommended one first; a few questions at a time.
- Wait on background notices; never poll.
- Scripts go to the script-runner; small admin goes to a cheap-tier subagent, never a model switch.
- Replies are at most `session.reply_words` words (project.json); the work goes in files.
- Edit only the lines that need it; write only inside the repo; drafts go in `_meta/drafts/<version>/`. (`check.py` enforces these where the tool has hooks, and the pre-commit floor everywhere.)
- Run code from scripts by path (`python -I _tools/<name>.py`), never as inline interpreter code.
- Done = looked at + committed. A bug's test fails first. Never say "fixed" without the commit.
- Small, clear cause: diagnose, make one fix, commit. After two failed fix rounds on one goal: read the code and brief one cause; no third blind round.
- Same correction twice: propose a guard (a `check.py` rule, a script or a check), not another memory.
- When a job ends, rewrite the handoff (NEXT and Still open) before anything else.
- When the context guard warns: finish the step, rewrite the handoff, tell the owner to start a fresh session.
- Outward actions only on the owner's yes, each time: push, tag, publish, deploy, send anything to real people, spend money, delete outside the repo.
- Secrets stay in the environment: no key, token or `.env` file is written to the repo, a log or a brief.
