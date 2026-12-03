# Starter kit: one owner, a crew of agents

A domain-free workspace template distilled from a 7-week project (see [../03-patterns.md](../03-patterns.md) for why each part exists and [../02-principles.md](../02-principles.md) for the rules).

## Files

| File | What it is |
|---|---|
| [AGENTS.md](AGENTS.md) | entry file: where things live, route by task, the one rule, session flow |
| [team.md](team.md) | roster with role slots, model tiers, model reviews, rework tally |
| [CONTEXT.md](CONTEXT.md) | the design loop: request, propose, decide, apply, log, verify |
| [tools.md](tools.md) | scripts, hooks and skills to rebuild, each with a one-line spec and the week to build it |
| [templates/](templates/) | `shelf-CONTEXT.md`, `proposal.md`, `learning.md`, `blackboard.md`, `handoff.md`, `agent.md`, `decisions.md`, `research-brief.md` |

## Start in this order

**Day 1** (no scripts yet):
1. Copy `AGENTS.md`, `CONTEXT.md`, `team.md` and `templates/` into a new repo. Name the source of truth (`SPEC.md` below; call it what fits).
2. Fill 2-3 role slots in `team.md` only: usually an **architect** (proposes), a **maker** (produces artefacts) and a **critic** (judges them). Write their definitions from `templates/agent.md`.
3. Create one shelf per role with `templates/shelf-CONTEXT.md`.
4. Create `_meta/memory/session-handoff.md` from `templates/handoff.md`, `_meta/learnings/`, `_meta/drafts/`.

**Week 1:** the Tier 1 tools in [tools.md](tools.md) (link check, index, run log hooks, shell guard with rules 1-4).

**Later, only when the trigger in tools.md happens:** everything else. Most of the original machinery answered a specific break; don't build a guard for a break you haven't had (P20: second repeat).

## Words used in this kit

- **Owner**: the one human who decides.
- **Main session**: the strong-model chat the owner works in; it routes, briefs and makes small fixes.
- **Source of truth (`SPEC.md`)**: the one document every accepted decision goes into.
- **Shelf**: a folder owned by one role, with a `CONTEXT.md` contract.
- **Artefact**: whatever the project produces (chapter, page, module, dataset, slide).
- **Hands-on review**: the owner using the result directly: reading a chapter, clicking through the app, playing the build.
- **Vote page**: one page where every choice with 2+ acceptable answers is shown side by side.
