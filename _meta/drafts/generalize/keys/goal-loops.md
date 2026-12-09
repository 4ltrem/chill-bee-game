# Config keys: goal and refine loops

Keys read by `goal_agent.py`, `stack.py`, `refine_loop.py` and `domain_check.py`. One line per key. Keys this group
also **reads** from other groups (not redefined here): `spec.dir`, `spec.test_owner` (loops: specs folder, test owner
label), `tests.run`, `tests.timeout_s`, `tests.default_suite`, `tests.fail_line_regex`, `tests.mutations_file`
(loops: the shared test command `{root} {suite} {only}` and mutate.py), `agent_runner.transient_regex`,
`guard.run_lock.path` (lock written while a build run is live; check.py rule 6), `commit.attribution` (commit trailer),
`project.main_branch`, `project.source_of_truth`, `paths.throwaway`.

## goal (goal_agent.py)

- `goal.specs_dir`: specs folder; null = `spec.dir`.
- `goal.reports_dir`: run folders, `ledger.json`, `test-results.json`.
- `goal.process_doc`: the doc every brief tells agents to follow.
- `goal.approved_status`: the spec front-matter `status:` a build needs.
- `goal.spec.changes_heading`, `contract_heading`, `questions_heading`: the spec's `## ` section names; `config_marker`: the bold word opening the config paragraph (`**Config**`).
- `goal.owners`: `{label: {role, folders, kind}}` in contract order; `kind: test` for exactly one owner; null = `Maker` (maker, src/) + `spec.test_owner` (qa-verifier, tests/). Labels are the spec's contract bullets (`- **Label (`folder/`):**`); the first code owner writes the handoff.
- `goal.critic_role`: role id for the optional review and read-only tools.
- `goal.build_paths`: folders whose changes count as the step's work and go in checkpoint commits; null = the owners' folders + specs.
- `goal.ignore_suffixes`: file endings tools regenerate (never a step's change).
- `goal.agent_tools.build` / `.read`: tool allow-lists passed to `g.run_agent` for builders / the critic.
- `goal.max_fix_rounds`, `fix_max_turns`, `build_max_turns`: fix-round count and turn caps (cost blowups, 04-learnings §C).
- `goal.qa_batch_max`: test lines per test-owner call.
- `goal.weights`: priority weights (unblocks, value, cost).
- `goal.value`, `goal.value_patterns`: value per goal class and the regexes that classify a change.
- `goal.owner_cost`: an owner's cost when the run log has no rows for it.
- `goal.factcheck`: true = a build needs `spec_factcheck.gate` to pass (refuses if spec_factcheck.py is missing).
- `goal.checks`: extra checks `[{label, cmd, when: always|change|test|owner:<label>, owner, gate, env}]`; `{version} {goal} {base} {slug}` placeholders; `gate: true` runs before the tests and ends the round on failure; `owner` routes its failures to that owner alone.
- `goal.review`, `goal.review_owner`: optional critic review of each green step's changed files, and who fixes its rows.
- `goal.brief_rules.maker` / `.fix` / `.qa` / `.tests`: text added to builder, fix, test-writing briefs; `qa` and `tests` default to the built-in interaction checklist and test rules (omit them to keep the defaults).
- `goal.answer_sources`: docs an agent must check before asking a `(owner)` question.
- `goal.recipes`: a how-to doc briefs point at (null = none).
- `goal.mark_comment`: comment prefix agents write in `goal <version> <ID>` test marks.
- `goal.locked_values.regex` / `paths` / `label`: lines setting values a fix round may not change without the owner (null regex = off); `minimums` + `minimums_rule`: approved minimum values that are not votes; `row_regex`: words making a `(owner)` row a vote rather than a question (null = sizes, offsets, fonts...).

## stack (stack.py default implementation)

- `stack.config_files`, `config_key_regex`: where config keys are defined and the regex (group 1) that finds them.
- `stack.name_files`, `name_regex`: files whose identifiers count as existing names (CamelCase by default).
- `stack.class_regex`, `ignore_names`: names a spec may backtick that are never evidence (classes, framework types).
- `stack.extra`: extra evidence kinds `{kind: {sentence, files, regex}}`, e.g. debug-panel buttons quoted in a spec sentence.
- `stack.code_map_cmd`: command printing a code map for `{names}` (default core code_map.py); null = none.

## tests (stack.py; shared section)

- `tests.files`: test file globs (marks, impact, change impact).
- `tests.func_regex`, `def_regex`: a test function line / any function line (group 1 = name).
- `tests.mark_regex`: the `goal [version] ID` mark line (group 1 version, group 2 id).
- `tests.result_regex`: a PASS/FAIL line in runner output (group 1 status, group 2 name), stored per test.
- `tests.run_all`: the full-run command; null = `tests.run` with an empty `{only}`.
- `tests.results_store`: where results are kept (default `<goal.reports_dir>/test-results.json`); `results_file`: a runner's own `{test: PASS|FAIL}` JSON to read too.
- `tests.registry`, `group_regex`: files listing registered tests under group comments naming the spec (optional).
- `tests.suite_files`: `{file glob: suite}` for test files that are their own suite; `suite_names`: suite lines to ignore as test names.
- `tests.manual`: tests the owner runs by hand (unrun counts for a built goal).
- `tests.known_flaky`: tests always rerun alone once before a fix round.
- `tests.set_aside_prefix`: prefix of tests set aside on purpose (count only for the goal naming them).
- `tests.truncated_regex`, `timeout_regex`, `summary_regex`: runner output that cut its fail list / hit its timeout / lines worth showing.
- `tests.mutate`: mutation command `{cmd, since_args, tests_args, budget_args, budget_s}` (names appended; null cmd = no mutation check).

## refine (refine_loop.py)

- `refine.target`: folder refined (copied to a sandbox).
- `refine.guide`: the rules doc the critic judges against (null = `project.source_of_truth`).
- `refine.reports_dir`: run folders (`<slug>/run-N/`).
- `refine.watch`: globs (relative to the target) of files snapshotted, guarded and patched.
- `refine.copy_ignore`, `copy_siblings`, `copy_docs`: what the sandbox copy leaves out, and folders/docs copied beside it.
- `refine.render_cmd`, `render_timeout_s`: optional render `{target} {out}` for the critic (null = the critic reads files).
- `refine.check_cmd`: the measured check writing JSON rows `{target} {json} {shots}` (default domain_check.py).
- `refine.gate_cmd`, `gate_timeout_s`: test gate on the copy `{target}`; null = no gate (the board says so).
- `refine.section_regex`: header lines that open a section (for section-scoped locks); null = none.
- `refine.locks`: `[{files, line, section, reason, refiners, new_sections}]` lines the guard puts back.
- `refine.refiners`: `[{label, role, files, rules}]` who fixes which rows (default one `maker`).
- `refine.refiner_rules`: text added to every refiner brief.
- `refine.critic_role`, `max_rounds`, `max_tokens`: the judging role and the run's caps.

## domain_check (domain_check.py)

- `domain_check.<rule>`: per-rule settings; the shipped example `x1` = `{files, max}` (long lines; empty files = off).
