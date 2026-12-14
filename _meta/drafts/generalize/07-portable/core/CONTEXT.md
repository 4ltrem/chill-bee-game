# The design loop

Each shelf's own `CONTEXT.md` holds its inputs, process, outputs and check. This file is the loop that ties them. "The source of truth" is the file named in `_tools/project.json` `project.source_of_truth`.

| Step | Who | What |
|---|---|---|
| 1. Request | owner | name the question and the role |
| 2. Propose | agent | copy `_templates/proposal.md` into `proposals/<role>/`, `status: proposed` |
| 3. Decide | owner | accept, change or reject. **This is the check.** |
| 4. Apply | main session | edit the accepted decisions into the source of truth; update the README Open questions list; set `status: applied` and the ledger fields |
| 5. Log | hooks or by hand | tokens, calls, duration and plan usage go to `_meta/agent-runs.csv` (automatic where the tool has hooks, see `CAPABILITIES.md`) |
| 6. Verify | scripts | `python -I _tools/index.py`, then `python -I _tools/links.py`, must pass |

## Provenance and the ledger

Every output's frontmatter is its provenance: `author`, `type`, `status`, and a `Sources:` line. The ledger fields `decided: YYYY-MM-DD` and `decision: <one-line why>` are written by the owner (or the main session on the owner's word) only; agents write neither and never read them.

Status: `proposed` → `applied` or `rejected`; a later revision marks the earlier one `superseded`. Each shelf's `_index.md` is generated from frontmatter; never edit it by hand.

A spec error found by any agent goes under a **Spec issues** heading in its output. Nobody but the main session, on the owner's yes, edits the source of truth.

## Factory and product

- **Factory** (stable, every run): the source of truth, the style guide, `_templates/`, `roles/`, `.agents/skills/`, `_meta/team.md`.
- **Product** (new each run): proposals, artefacts, research briefs, run boards.

Review rounds and retired folders are history: kept with a header saying so, never edited.
