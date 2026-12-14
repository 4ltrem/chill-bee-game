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
