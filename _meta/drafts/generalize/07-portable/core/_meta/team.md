# Team

Each agent is a module: a trigger in, a structured output out, the owner sees the result. Each role gets the smallest model tier that fits its task type (`tier` in its definition; `models.<tier>.<tool>` in `_tools/project.json` maps tiers to each tool's models). Cost and the daily budget live in `_meta/agent-runs.md`.

## Roster (role slots)

Fill only the slots the project needs this week; delete the others' rows and files (`_tools/consistency.py` checks rows against `roles/`). Give each a short name if it helps routing in conversation; nothing depends on names.

| Slot | Role | Task type | Tier | Why this tier | Definition | Checked by | Signal (rework) |
|---|---|---|---|---|---|---|---|
| maker | produces artefacts and proposals from an applied decision | routine production; design and numbers work | standard (strong for cross-part design) | a critic follows | [roles/maker.md](../roles/maker.md) | critic, owner | FAIL rows per round |
| critic | judges artefacts against the judged rules; scored verdict block | judgement | standard (never down) | nothing checks it but fixtures | [roles/critic.md](../roles/critic.md) | known-bad fixtures | missed fixture error |
| researcher | sourced brief: verbatim quote per claim | search + judgement | standard (never down) | a cheap tier overclaimed | [roles/researcher.md](../roles/researcher.md) | owner spot-check, critic | unsupported claim found |
| script-runner | runs repo scripts exactly as asked; counts and first errors | mechanical | cheap | a stronger reader follows | [roles/script-runner.md](../roles/script-runner.md) | main session | wrong command run |
| doc-auditor | lists doc statements the day's diff made untrue | judgement, read-only | standard | — | [roles/doc-auditor.md](../roles/doc-auditor.md) | owner | missed stale doc |
| hiring-manager | writes a new role definition from the template | fixed template | cheap | owner reviews the diff | [roles/hiring-manager.md](../roles/hiring-manager.md) | owner | definition rewritten |
| qa-verifier (optional) | writes tests from the spec without reading the code in progress; proves each can fail | spec reading | standard | a runner and the owner follow | [roles/qa-verifier.md](../roles/qa-verifier.md) | fail-first gate, planted faults | test wrong, not code |
| compliance-critic (optional) | legal, privacy, money, minors: findings with sources, sign-off items marked | judgement | standard | — | [roles/compliance-critic.md](../roles/compliance-critic.md) | owner, outside counsel | — |

## Rules every agent follows

1. Output only deliverables within the role's domain; name the owner of anything else.
2. Copy the template for the output type, then fill it; never start blank.
3. Ground every suggestion in the source of truth (`project.source_of_truth`); read only the sections the task touches; don't invent.
4. Agents propose; the owner decides. Settled decisions given in the task are fixed.
5. Change an existing file only with a line edit, on the lines that need it. A whole-file write is for new files (`_tools/check.py` rule 2).
6. Never sleep to wait; run long work in the background and wait for its notice.
7. No fact or quote from memory: cite it or leave it out.
8. Stop every process you started before handing back.
9. Final reply: at most 150 words (judges: only the verdict block).
10. If the request is unclear or contradicts the spec, stop and say where.
11. Never read production credentials; never write a key, token or `.env` content into a file, log or reply (`_tools/check.py` rule 9).

## Model reviews

- Review a role's tier after 5 runs of its kind. Switch up (or back) when 2 or more of 5 runs, or 2 of the first 3, needed rework.
- Switch at once if a mistake gets past every agent and the owner catches it.
- **Switch down** only a role that has a stronger check after it. Critics and researchers have none: test them on known-bad fixtures (`_tools/critic_check.py`) before and after any rule or model change.

## Rework tally

Every bug counts against the role that made it, whoever fixed it. Revisit a dedicated fixer role if cross-owner bugs recur in 3 of 5 features.

## Retired

{Role, dates, why. Keep the row; delete the definition.}
