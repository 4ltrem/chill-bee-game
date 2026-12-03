# Team

Each agent is a module: a trigger in, a structured output out, the owner sees the result. All agents run through Claude Code. Each gets the smallest model that fits its task type; agent calls stay inside their own context window. Cost and the daily budget live in `_meta/agent-runs.md`.

## Roster (role slots)

Fill only the slots the project needs this week. Give each a short name if it helps routing in conversation ("send it to the runner"); nothing depends on names.

| Slot | Role | Task type | Tier | Why this tier | Definition | Checked by | Signal (rework) |
|---|---|---|---|---|---|---|---|
| architect | turns a question into a proposal with options, a recommendation, an impact table and parameters | cross-part reasoning | strong | must catch contradictions between parts | `.claude/agents/architect.md` | owner | owner changes the recommendation |
| modeller | models numbers with stated assumptions and arithmetic | multi-step numbers | strong | errors compound | `modeller.md` | owner | values revised after review |
| maker | produces artefacts from an applied proposal | routine production | mid | a critic follows | `maker.md` | critic, tester | FAIL rows per round |
| critic | judges artefacts against the judged rules; scored verdict block | judgement | mid (never down) | nothing checks it but fixtures | `critic.md` | known-bad fixtures | missed fixture error |
| researcher | sourced brief: verbatim quote per claim | search + judgement | mid (never down) | cheap tier overclaimed | `researcher.md` | owner spot-check, critic | unsupported claim found |
| verifier | software: writes tests from the spec without reading the code in progress. Writing: checks every factual line of a draft against its brief, quoting line and source | spec reading | mid | a runner and the owner follow | `verifier.md` | fail-first gate, planted faults (planted false facts for writing) | test wrong, not code; missed planted error |
| runner | runs repo scripts exactly as asked; counts and first errors | mechanical | cheap | a stronger reader follows | `runner.md` | main session | wrong command run |
| compliance | legal, privacy, money, minors: findings with sources, sign-off items marked | judgement | mid | — | `compliance.md` | owner, outside counsel | — |
| doc-auditor | lists doc statements the day's diff made untrue | judgement, read-only | mid | — | `doc-auditor.md` | owner | missed stale doc |
| hiring | writes a new agent definition from the template | fixed template | cheap | owner reviews the diff | `hiring.md` | owner | definition rewritten |

## Rules every agent follows

1. Output only deliverables within the role's domain; name the owner of anything else.
2. Copy the template for the output type, then fill it; never start blank.
3. Ground every suggestion in `SPEC.md`; read only the sections the task touches; don't invent.
4. Agents propose; the owner decides. Settled decisions given in the task are fixed.
5. Change an existing file only with Edit, on the lines that need it. Write is for new files.
6. Never sleep to wait; run long work in the background and wait for its notice.
7. No fact or quote from memory: cite it or leave it out.
8. Stop every process you started before handing back.
9. Final reply: at most 150 words (judges: only the verdict block).
10. If the request is unclear or contradicts the spec, stop and say where.
11. Never read production credentials; never write a key, token or `.env` content into a file, log or reply.

## Model reviews

- Review a model after 5 runs of its kind. Switch up (or back) when 2 or more of 5 runs, or 2 of the first 3, needed rework.
- Switch at once if a mistake gets past every agent and the owner catches it.
- **Switch down** only an agent that has a stronger check after it. Critics and researchers have none: test them on known-bad fixtures before and after any rule or model change.

## Rework tally

Every bug counts against the agent that made it, whoever fixed it. Revisit a dedicated fixer role if cross-owner bugs recur in 3 of 5 features.

## Retired

{Role, dates, why. Keep the row; delete the definition.}
