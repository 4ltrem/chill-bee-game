# project.json keys
Every key a script reads, by group. `project.reference.json` holds each with its default; copy only the keys you change into `project.json`.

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

# Config keys: loops group (agent_runner, generate, checks, vote page, mutate, code_map)

Merge `loops.json` into `core/_tools/project.json`. A `null` means "not set / use the script's built-in default"; leaving a key out is the same. Read everywhere through `project.get`.

## agent_runner (core/_tools/agent_runner.py)
- `preset`: starting values, `claude-code` | `kilo` | `codex`; any key below overrides the preset's value (kilo and codex are unverified: CLI not installed where this was built).
- `command`: the argv template; placeholders `{agent} {tools} {model} {prompt_file} {max_turns} {sandbox} {prompt}`; a placeholder-only element with an empty value is dropped with the `-flag` before it.
- `max_turns_args`: extra argv when a turn cap is given; `[]` for a tool with no cap (then `timeout_per_turn` x max_turns is the timeout).
- `prompt_via`: `stdin` | `arg` (last argument or the `{prompt}` element) | `file` (temp file for `{prompt_file}`).
- `persona_mode`: `flag` (the tool loads the role itself) | `prefix` (read `<paths.roles>/{agent}.md`, drop frontmatter, prepend body; model from its `tier:` via `models.<tier>.<target>`).
- `target`: the key under `models.<tier>` for prefix mode (default: the preset name).
- `result_format`: `claude-stream-json` | `json` | `plain`; selects the stdout parser.
- `default_tools`: the tool list when a caller passes none (`WebFetch,WebSearch` for claude-code).
- `sandbox_read_only_tools`: a call asking only for these gets `{sandbox}` = `read-only`, any other `workspace-write`.
- `transient_regex`: error text that raises `Transient` (retry later); null = the built-in network/overload list.
- `env`: extra environment for the CLI; `AGENT_HEADLESS=1` and `AGENT_ROLE=<agent>` are always added.
- `timeout`, `timeout_per_turn`: seconds; null = no limit.
- `transcripts`: where the tool keeps session transcripts, e.g. `~/.claude/projects/{cwd_slug}/{session_id}.jsonl`; null = nothing is moved or measured (the Claude adapter sets it).

## generate (core/_tools/generate.py)
- `roles`: role ids of the writer (maker), critic and researcher; `names`: their display names in boards and the run log.
- `types`: allowed `--type` values; `research_types`: the types that start with a researcher brief.
- `shelf`: folder holding drafts and `_runs/` boards; `research_dir`: folder of research briefs.
- `check_script`: module run before the critic (`check(text, doc, n=)` -> (verdict, block)); null = none.
- `max_rounds`, `max_tokens`: defaults for the two caps. `log_table`, `phase`: columns written to the run log.
- `facts_check`: the critic's check name whose source-asking rows go to the researcher.
- `index_cmd`: command run after a run to rebuild indexes (list; `python` = this interpreter; `{folders}` expands to shelf and research dir); null = none.

## Checks and pages
- `prose.terms_file`: the rules file for `prose_check.py` (word limits, banned terms, placeholders, fact-tag citation rule).
- `critic_check.fixtures`: list of `{name, draft, request, expect:{label: regex}}` known-bad drafts the critic must fail.
- `research.dir`, `research.max_age_days`, `research.skip_files`: where `source_cache.py` reads briefs, how old a quote may be, files skipped.
- `spec.dir`, `spec.test_owner`, `spec.owners`: where specs live, the Contract owner whose lines are tests, which owners count (empty = any).
- `spec_lint.views` ({name: regex}), `generic` (extra stop words), `cover`, `timed`, `answered` (regexes), `exclude` (path text skipped by `--staged`): domain word lists for the REVIEW heuristics.
- `factcheck.agent`, `report_dir`, `code_dirs`, `claim_regex`, `max_turns`, `log_table`: the claim fact-check agent and where its report goes.
- `votes.page`, `db_dir`, `port`, `eyebrow`: the decision page, vote store, server port and page eyebrow text.
- `images.bg`, `images.ink`: RGB colours of `contact_sheet.py`.

## tests and mutation (core/_tools/mutate.py)
- `tests.run`: the test command, a list with `{root} {suite} {only}` (`python` = this interpreter); null = mutate stops with a message.
- `tests.mutations_file`, `copy_root`, `copy_ignore`, `copy_siblings`: the mutations file, the folder copied, what is left out, folders copied beside it.
- `tests.only_env`: env var naming the tests to run alone (null = whole suite, or use `{only}` in the command).
- `tests.fail_line_regex`: a failing test's output line, group 1 = test name; `crash_marker`: text marking a crash rather than an assertion.
- `tests.timeout_s`, `default_suite`: per-run timeout and the suite that is narrowed by `expect`.

## code_map (core/_tools/code_map.py)
- `code_map.dirs`: folders to scan (null = src, lib or app, else the root); `skip_dirs`: folder names never entered.
- `code_map.languages`: `{".ext": {comment, docstring, lists:{Label: regex}}}` extractors; python and js ship built in.

Keys for the session and memory tools. Every key is optional; the value shown is the built-in default (empty = off / skipped). Merge into `project.json`. Notes: `rename.text_extensions` empty means the tool's built-in list; `decision_page.id_prefix` and `status.decision_prefix` should match.

- sessions.transcript_source: module name the core imports to read sessions ("none" disables export, digest and cost; the Claude Code one is `claude_transcripts`)
- sessions.quiz_answer_markers: strings that mark a structured-question answer in a transcript (read by the Claude Code source)
- end_of_day.hooks_path: expected git `core.hooksPath` for the setup check ("" = not checked)
- end_of_day.memory_setting: optional {file, key, suffix}: a settings file key that must end with the suffix (a tool's memory-folder setting)
- end_of_day.never_staged: regexes of repo-relative paths that must never be staged (transcripts, manifests, run folders); also used by checkpoint
- end_of_day.prep: steps for `prep`, each {label, cmd}; a `_tools/*.py` cmd is skipped when absent (default shown above)
- end_of_day.checks: steps for `checks`, same shape; add a test runner step here (default: decision page, consistency, index, links)
- decision_page.template: HTML template with the `/*__DATA__*/null` marker (a built-in plain page is used if the file is absent)
- decision_page.out: where the built page is written
- decision_page.id_prefix: letter prefix of decision headings (`### D12 · date · Topic · Title`)
- doc_audit.auditor: role id run through agent_runner
- doc_audit.history_excludes: pathspecs left out of the audited diff (history that records what was true then)
- doc_audit.run_dir: folder for each audit's stat/diff/audit/usage files
- doc_audit.log_table: run-log table name for the audit call
- sync_docs.docs: files holding generated sections (empty = every .md with a marker)
- sync_docs.generators: {section name: "module:function"} generators; built in: `roles-table`, `run-summary`
- consistency.checks: toggles {generated, roster, map}
- consistency.roster_file: roster table whose rows link each role definition
- consistency.route_doc: route table that must mention every role definition path
- consistency.map_docs: [[doc, "## Heading"], ...] map tables that must name every tracked top-level path
- consistency.map_exempt: top-level names the map need not list
- consistency.role_exempt: file stems in the roles folder that are not roles
- index.folders: folders `index.py` rebuilds/checks when none is given
- index.skip_names: extra file names never listed as notes
- links.skip: folder names the link check ignores
- checkpoint.paths: paths a checkpoint commit stages
- checkpoint.version_file: file the commit subject's version is read from ("" = "wip")
- checkpoint.version_regex: one-group regex for that version
- checkpoint.test_log_glob: test logs (newest full log + newer partial ones) for the pass/fail counts ("" = none)
- checkpoint.pass_regex: regex (group 1 = test name) for a passing line in those logs
- checkpoint.fail_regex: same for a failing line
- checkpoint.partial_regex: regex marking a log as a filtered run ("" = every log is full)
- checkpoint.count_command: alternative: a command whose output gives the counts
- checkpoint.count_regex: two-group regex (passed, failed) over that output
- checkpoint.lock_file: refuse while this lock file exists (falls back to guard.run_lock.path)
- run_cost.prices: {model prefix: [input, output, cache read]} in $ per million tokens
- run_cost.cache_write_multipliers: [5-minute, 1-hour] cache write multiple of the input price
- run_cost.fallback_model: a key of `prices` charged for unlisted models
- status.goal_boards_glob: loop run boards (front matter `result:`); section skipped when empty
- status.waiting_heading: heading of a board's "waiting for the owner" section
- status.test_runs_glob: test-run folders (newest by name); section skipped when empty
- status.test_total_regex: two-group regex (count, failed) over each folder's *.log
- status.stop_pattern: regex for open STOP lines in `paths.handoff`
- status.decision_glob: decision logs read for the next decision ID
- status.decision_prefix: decision ID prefix
- status.usage_file: JSONL of usage readings (last line's numeric fields shown); skipped when empty
- status.deep_folders: top folders whose uncommitted paths are grouped one level deeper
- rename.default_map: default `old<TAB>new` map file
- rename.never_rewrite: extra files the path rewrite never touches
- rename.short_forms: {"long/prefix/": "short/prefix/"} forms docs use for a path
- rename.text_extensions: file extensions the rewrite reads (empty = built-in list)
- md_to_pdf.browser: path to a Chromium-family browser (else BROWSER_PATH, then PATH and usual install paths)

# Config keys: usage and context group

Merge `usage.json` into `core/_tools/project.json` (and DEFAULTS). Already in project.py and used as is: `context.window`, `context.warn_at`, `paths.usage`, `paths.runlog_csv`, `paths.runlog_md`, `paths.handoff`, `project.owner`.

- `runlog.subagent_table`: table name log_subagent writes ("Subagent runs").
- `runlog.orchestrator_table`: table name log_session writes and runlog.calibrate reads ("Orchestrator").
- `runlog.phase`: free text in the `phase` column of every hook row ("" = blank).
- `runlog.agent_defs`: folder of agent definitions; a `description: Name, ...` line gives the display name in the log ("Name (role)"). Claude adapter only.
- `budget.caps.five_hour`: deny a launch when 5-hour usage + the role's average cost exceeds this %.
- `budget.caps.warn`: allow but warn at this 5-hour %.
- `budget.caps.week`: deny every launch at or above this weekly %.
- `budget.caps.week_slack`: points the weekly % may run ahead of an even pace before heavy roles are denied (`--pace off|on|N` overrides at run time).
- `budget.max_age_minutes`: a reading older than this is ignored (launch allowed).
- `budget.heavy_at`: cost % at which a role counts as heavy for the pace check.
- `budget.unknown_cost`: assumed cost % for a role with no table entry or logged run.
- `budget.week_reset`: ISO time of any past or future weekly reset, rolled by 7 days; used when the reading has none. Empty = no pace check without a reading's `week_resets`.
- `budget.costs`: role id to starting 5-hour cost %, merged over the built-in table (qa-verifier 30, maker 20, general-purpose 10, researcher 3, critic 3, doc-auditor 2, hiring-manager 2, compliance-critic 5, script-runner 3, Explore 3, web-fetch 2, workflow 40). Logged runs replace it with their average.
- `budget.role_map`: Claude `subagent_type` to neutral role id (for the cost lookup).
