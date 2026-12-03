# The design loop

Each shelf's own `CONTEXT.md` holds its inputs, process, outputs and check. This file is the loop that ties them.

| Step | Who | What |
|---|---|---|
| 1. Request | owner | name the question and the agent |
| 2. Propose | agent | copy `_templates/proposal.md` into `proposals/<role>/`, `status: proposed` |
| 3. Decide | owner | accept, change or reject. **This is the check.** |
| 4. Apply | main session | edit the accepted decisions into `SPEC.md`; update the README Open questions list; set `status: applied` and the ledger fields |
| 5. Log | hooks | tokens, calls, duration and plan usage go to `_meta/agent-runs.csv` automatically |
| 6. Verify | scripts | `index.py`, then `links.py`, must pass |

## Provenance and the ledger

Every output's frontmatter is its provenance: `author`, `type`, `status`, and a `Sources:` line. The ledger fields `decided: YYYY-MM-DD` and `decision: <one-line why>` are written by the owner (or the main session on the owner's word) only; agents write neither and never read them.

Status: `proposed` → `applied` or `rejected`; a later revision marks the earlier one `superseded`. Each shelf's `_index.md` is generated from frontmatter; never edit it by hand.

A spec error found by any agent goes under a **Spec issues** heading in its output for the architect. Nobody but the main session, on the owner's yes, edits `SPEC.md`.

## Factory and product

- **Factory** (stable, every run): `SPEC.md`, `GUIDE.md`, `_templates/`, `.claude/agents/`, `_meta/team.md`.
- **Product** (new each run): proposals, artefacts, research briefs, run boards.

Review rounds and retired folders are history: kept with a header saying so, never edited.
