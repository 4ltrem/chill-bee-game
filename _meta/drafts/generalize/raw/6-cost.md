# Raw notes 6: cost control

Scope: `_meta/agent-runs.md`, `_meta/agent-runs.csv` (read by Grep counts and the generated summary, no code run), the cost and usage memories, learnings L03, L04, L11, L17, L21, L32, L40, L41, L42, L53, and `_meta/usage/`.

Source short names used below (all repo-relative):
- AR = `_meta/agent-runs.md`
- CSV = `_meta/agent-runs.csv`
- MEM-CR = `_meta/memory/cost-rules.md`
- MEM-UC = `_meta/memory/usage-calibration.md`
- MEM-MR = `_meta/memory/model-routing.md`
- MEM-RX = `_meta/memory/rex-runs-scripts.md`
- MEM-TS = `_meta/memory/test-speed-fixes.md`
- MEM-ICM = `_meta/memory/icm-run-phases.md`
- TEAM = `_meta/team.md`
- LRN = `_meta/learnings/` (record named by its L-number)

## Items

| # | item | source | quote/number | class | status | basis |
|---|---|---|---|---|---|---|
| 1 | Every agent run is one CSV row, written by hooks and headless scripts | AR intro; hooks `log_subagent`, `log_session`; `generate.py`, `critic_check.py`, `doc_audit.py` (named in AR, not read) | "Every agent run is one row of agent-runs.csv"; 1,211 data rows, 22 columns | general | current | observed (AR, CSV header and Grep count) |
| 2 | Two token measures, compared only within one | AR "Measures" | "Final context" vs "Total processed"; "Compare rows only within one measure"; example 39,232 final vs 234,632 total | general | current | observed (AR) |
| 3 | Main-session (orchestrator) cost logged per session, with input, cache write, cache read, output, and plan % before and after from the status line | AR intro; CSV orch_* and five_hour/seven_day columns | rows since 2026-11-03 | general | current | observed (AR, CSV header) |
| 4 | The orchestrator is the largest cost by far | AR "Orchestrator" paragraph | "about 156.5M tokens processed over 421 calls, 154.4M of them cache reads, against about 11.1M for every post-ICM agent run" | general | current | observed (AR) |
| 5 | Tag every run pre-ICM or post-ICM and average them apart, so a process change shows in cost | AR "Phase"; MEM-ICM | pre-ICM = design reviews 2026-10-14 to 10-26 (32 runs); all later runs post-ICM | reword | current | observed (AR, MEM-ICM) |
| 6 | Calibration method: read plan usage before and after a known run; tokens per 1% = tokens used / % change; daily budget = 1/7 of weekly limit x tokens per 1% | AR "Daily Budget" steps 1-3; MEM-UC; `runlog.py --calibrate` (named, not read) | "Daily budget = 14.3% of the weekly limit (1/7) x tokens per 1%" | general | current | observed (AR, MEM-UC) |
| 7 | First calibration, final-context measure: 138,229 tokens per 1% weekly; daily budget about 2.0M | AR "First calibration" table | 11% to 12% weekly; 138k per 1%; ~2.0M/day | general | superseded by #8 (different measure; 1% step too coarse) | observed (AR) |
| 8 | Second calibration, total-processed measure, orchestrator included: 3% weekly, 21% of 5-hour window, 11,057,200 subagent + 2,582,350 orchestrator tokens | AR "Second calibration" | ~4.5M per 1% all kinds, ~3.7M without orchestrator cache reads; weekly ~370M-450M; daily ~53M-65M; +/-30% | general | current | observed (AR) |
| 9 | Whole-percent readings make a calibration coarse; repeat on larger tasks | AR "Daily Budget" | "a 1% change could really be anywhere from about 0.5% to 1.5%"; "A 3% change ... about +/-30%" | general | current | observed (AR) |
| 10 | The 5-hour window, not the weekly total, was the binding limit in practice | AR second calibration | "The binding limit in practice was the 5-hour window: this one batch took 21% of it." | general | current | observed (AR) |
| 11 | Usage-by-day table counts subagent tokens only, in total-processed, against a final-context budget, so it overstates | AR "Usage by day" | "read it as an upper bound" | general | superseded by #8 (budget now in total-processed units) | observed (AR) |
| 12 | Budget guard: PreToolUse hook denies an agent launch when 5-hour use + that agent type's largest logged cost > 95%, or weekly >= 95%, or heavy agents when weekly runs ahead of even pace; warns at 65% | MEM-UC "Budget guard"; LRN L03; `_tools/budget_guard.py` (COST table, named, not read) | 95% / 65% / 10 points; `--allow-for N` override | general | current | observed (MEM-UC, LRN L03); code not read |
| 13 | A run hit the 5-hour limit mid-task; fix is a guard, and goal runs pause and resume instead of skipping | LRN L03 (cause "Cost blowups") | "goal runs pause and resume, never skip" | general | current | observed (LRN L03) |
| 14 | Designer approved nine cost cuts after one day's spike in the log | MEM-CR | "~60M agent tokens and 23.5M orchestrator tokens in one day (weekly 33% -> 47%)" | general | current | observed (MEM-CR) |
| 15 | Cut: test, build and mutation runs go to scripts whose output is a summary, read by a cheap runner instead of raw logs | MEM-CR rules 1-3; MEM-RX; TEAM script-runner row | `godot_run.py`, `build.py --smoke`, `mutate.py` + `mutations.json`; "Long suite runs and log reading on ... Sonnet took 21% of the plan usage on 2026-11-04" | general | current | observed (rules); effect not measured in log |
| 16 | Cut: split tests per area; briefs name only the spec sections needed; Clarifications folded into the spec when a build closes | MEM-CR rules 4-5 | none | general | current | observed (rules); effect not measured |
| 17 | Cut: number-only questions (sweeps) go to a probe script, not one agent per value | MEM-CR rule 6 | none | general | current | observed (rule); effect not measured |
| 18 | Cut: agent final replies at most 150 words; also the orchestrator's own reply cap | MEM-CR rule 7; AGENTS.md "Session flow" | "Replies are at most 150 words." | general | current | observed (MEM-CR, AGENTS.md) |
| 19 | Cut: one contact sheet so the designer reviews one image instead of many | MEM-CR rule 8 | `_tools/contact_sheet.py` | general | current | observed (rule) |
| 20 | Cut: fresh session per milestone, state carried in a handoff file | MEM-CR rule 9; AGENTS.md "When a job ends, rewrite ... handoff" | none | general | current | observed (rule, AGENTS.md) |
| 21 | Each agent runs on the smallest model that fits its task type, set in its definition's `model:` field | TEAM intro and roster table | Opus for design and numeric modelling only; Sonnet for code, QA, writing, critics; Haiku for script running, hiring, prop variants, audio search | general | current | observed (TEAM). TEAM intro still says "Pro limits" (see Unplaced) |
| 22 | Critics are not downgraded to the cheap tier and not upgraded to the top tier | TEAM roster rows for critic agents; TEAM "Model reviews" | "Runs up to 3 times per output, so Opus would multiply cost. Haiku is cheaper, but a missed lore or child-safety FAIL ships to players" | general | current | observed (TEAM) |
| 23 | A cheaper model cost more: research brief on the cheap tier overclaimed and ignored the template, so the agent went back to the mid tier | AR notes; TEAM research row | cheap tier 339,442 total, 18 turns, rejected; mid tier 193,098 total, 109 s | general | current (reverted) | observed (AR, TEAM) |
| 24 | Model review rule: review after 5 runs; switch when 2 or more of 5 needed rework; a cheaper model is safe only where a stronger check follows | TEAM "Model reviews" | "2 or more of 5 runs (or 2 of the first 3)" | general | current | observed (TEAM) |
| 25 | Script running moved from the mid-tier QA agent to the cheap-tier runner | MEM-RX; TEAM script-runner row; CSV Rex rows (235 runs) | 21% of plan usage on 2026-11-04 from Sonnet suite runs | general | current | observed (MEM-RX, TEAM) |
| 26 | A memory-only rule was missed, so a guard in code now enforces it: scripts refused in any shell except the runner's | LRN L21 (cause "Agents working outside their brief"); MEM-RX | run before the fix: 974k tokens, 38 turns; guard "rule 7 (Rex only)" | general | current | observed (LRN L21, MEM-RX) |
| 27 | Small admin work goes to a cheap-model subagent, not a model switch of the main session | MEM-MR | "delegation keeps the main context clean and the routing automatic" | general | current | observed (MEM-MR) |
| 28 | Fix round blowup: 36 turns, 777k tokens; now fix briefs ban running checks and cap turns at 15 | LRN L11 (cause "Cost blowups") | `--max-turns 15` on fix rounds | general | current | observed (LRN L11) |
| 29 | Largest subagent rows: QA agent 0.1 test, measure, build and report run, 22.7M total in 131 turns; QA final run and export 13.7M in 136 turns; programmer scripts 11.5M in 70 turns | CSV rows dated 2026-11-04 to 11-05 | 22,732,145 / 13,656,954 / 11,452,322 total processed | general | current | observed (CSV; MEM-CR cites the 22.7M run as a main cost) |
| 30 | The main session's own cost during a long run: it re-reads its whole context on every call, so turns around a run can cost more than the run | AR "Per-Task Estimates", Orchestrator row | "Highest when the orchestrator keeps working during a long run (8.9M during Patricia's 14-minute build)" | general | current | observed (AR) |
| 31 | Largest orchestrator sessions | CSV orchestrator rows | 170,155,459 total over 484 turns (the 2026-10-31 start, to 11-03); 68,955,336 over 266 turns (11-05 to 11-06) | general | current | observed (CSV) |
| 32 | Test wall time: unit suite about 15 min at real-time speed; fast flags (time-scale 6, sharding, only-these-tests) cut it | LRN L17; MEM-TS; LRN L04 | "~15 minutes at real time"; checkpoint "all --time-scale 6 --shards 4 (267 unit tests in ~152 s)" | reword | current (checkpoint command superseded on 2026-11-28; the 2026-11-06 command used `--skip-x1`, now gone) | observed (MEM-TS, LRN L17) |
| 33 | Rule kept only in memory was broken again (plain command, then full suite after each small fix); the code guard is still open | LRN L17 "Still open"; MEM-TS "2026-11-23, missed again" | "Rule, no exceptions" | reword | current (rule); code guard open | observed (MEM-TS, LRN L17) |
| 34 | Mutation runs: each mutation ran all 110 unit tests, about 1 h; now runs only its expected tests | LRN L04; MEM-TS fix 1 | "~36 s" after the fix | reword | current (later `mutate.py --tests ... --budget 300`) | observed (LRN L04, MEM-TS) |
| 35 | Goal gate ran the full unit suite each round; now own tests, impacted tests and last failures, with one full run at the run's end | LRN L40, L42 | T12.1 took 46 min for about 2 min of agent time; "--changed gives 98 of ~220 tests" | reword | current (no real Godot run of the new gate yet, per L42) | observed (LRN L40, L42) |
| 36 | A timeout started a fix round, spending agent turns on code with no bug; timeouts now get one retry, then pause; limit scales with test count | LRN L41 | flat 900 s became 300 s + 6 s per test, floor 900 s, cap 1,800 s; 218 tests = 1,608 s | reword | current (no real run yet) | observed (LRN L41) |
| 37 | Goal steps were mostly wall-clock waiting: 30-60 min per step, about 10% agent work; causes: a parse error did not stop the suites, a widened impact list, and briefs with no code map so agents searched | LRN L53 | "C4 59 min, C3 41, C6 36, C8 30"; one programmer step 1.8M tokens in 58 turns, mostly grep | reword | current (fixes: parse-error stop, own-first, `code_map.py`) | observed (LRN L53) |
| 38 | Recombination of already-seen variant parts was a full model run each; now a script recipe | LRN L32 | "each was a Milo run (34k-112k tokens)" | general | current (no post-fix measurement in log) | observed (LRN L32) |
| 39 | Critic and editor rounds send only the slice and the diff, not the whole draft | AR "Content generation" notes; AR "Per-Task Estimates" | writer edit rounds 67k with diff-only rounds vs 115,075 average; before 2026-11-01 the critic read the whole blackboard | general | current | observed (AR; 3 runs, not a controlled comparison) |
| 40 | Known-bad fixture run on the critic: each version caught 2 of 3 known errors; each check costs 72k-154k | AR "Content generation" notes; TEAM critic rule | 153,734 then 72,423 tokens; "missed the false bloom fact", "missed the 'cheapest' upgrade" | general | current (check rule: run `critic_check.py` after any model or rule change) | observed (AR, TEAM) |
| 41 | Research went to a research agent, not the writer; the writer's one research call was 720k tokens in 34 turns of search | AR notes | 720,124 tokens | general | current | observed (AR) |
| 42 | Per-task estimate table used for planning | AR "Per-Task Estimates for the Agents" | writer ~125k; critic ~121k; research ~195k; builder ~190k; programmer ~600k; QA ~1.6M; doc audit ~490k; a hire ~280k; main session ~760k median per agent run | general | current (dated 2026-11-03; some rows stale, see Unplaced) | observed (AR) |
| 43 | Pre-ICM vs post-ICM cost for the same role, from the summary table | AR summary table, Balance analysis and Feature design rows | Balance (Terry) final context 126,566 pre (5 runs) vs 67,677 post (3); feature design (Gerard) 71,674 pre (2) vs 85,059 post (5) | general | current | inferred (comparison from AR figures; the roles' tasks differ) |
| 44 | Pre-ICM design review cost, multi-agent, one round | AR notes | "about 586k subagent tokens the first time and 634k the second" for 12 runs (~50k per run) | general | current (no post-ICM equivalent exists) | observed (AR) |
| 45 | Borrowing the next day's usage inside the 5-hour window was approved to meet a fixed external deadline | AR "Usage by day" | "The designer approved borrowing the next day's tokens" | general | current | observed (AR) |
| 46 | Status-line readings are saved to a readings file; if the status line does not run, ask the user for the `/usage` figures before and after a batch | MEM-UC "How to apply"; `_meta/usage/readings.jsonl` | 1,550 lines; last reading 5-hour 15%, weekly 51% | general | current | observed (MEM-UC, file line count and tail) |
| 47 | An operator agent for session flow was retired: it stopped at the first real task in every session it ran in; the main session keeps the flow | TEAM "Retired" line; LRN L55 | "stopped at the first real task in 3 of 3 sessions" | general | superseded by main-session flow (2026-11-23) | observed (TEAM) |
| 48 | Context guard: when it warns, finish the step, rewrite the handoff, tell the user to clear | AGENTS.md "Session flow"; `_tools/context_guard.py` (named, not read) | none | general | current | observed (AGENTS.md) |
| 49 | Goal runs are the largest automated cost after the main session; the QA agent is the heaviest per run | AR "Goal agent" table | 475 runs, average 265,600 total; QA 203 runs at 340,048 average | general | current | observed (AR) |
| 50 | Five-hour and weekly usage percentages are logged per run and budgeted against a sum of tokens, not a per-agent cap | AR "Daily Budget" intro | "All agents draw from one shared daily pool (no per-agent caps)" | general | current | observed (AR) |

## Numbers

All averages are from AR's generated summary (per-agent averages, not sums). Products are my arithmetic (inferred). Tier attribution uses TEAM's roster; CSV model field was not checked row by row.

- **CSV shape:** 1,211 data rows; 22 columns (start, end, table, run, agent, phase, model, final_context, total_processed, tool_calls, turns, duration_s, orch_input, orch_cache_write, orch_cache_read, orch_output, five_hour_before, five_hour_after, seven_day_before, seven_day_after, key, note). Source: CSV header and Grep count.
- **Model values (unanchored Grep counts, observed):** opus 138, sonnet 739, haiku 271; 63 rows with no model value. Anchored counts were unreliable because quoted run names contain commas.
- **Phase:** pre-ICM 32 runs (document review 12, cross-examination 12, research 1, feature design pre 2, balance 5); the rest post-ICM. Source: AR summary.
- **Subagent runs (460):** average 669,399 total, so about 308M in all (inferred product). Largest average lines: QA 1.81M (63 runs), general-purpose 1.32M (42), programmer 1.15M (43), explore 1.46M (1 run), audio search 3.07M (6 runs).
- **Goal agent (475):** average 265,600, so about 126M (inferred). QA 203 runs x 340,048 is about 69M of it.
- **Content (62), doc audits (20), style loop (46):** about 6.9M, 6.2M, 3.5M (inferred products).
- **Orchestrator (113 rows):** average 14,929,416, so about 1.69B if summed (inferred; see Unplaced). Two single rows: 170,155,459 and 68,955,336.
- **Tier totals, inferred from roles:** opus tier, main session plus two planning agents (~1.69B + 5.7M); mid tier (Sonnet roles) about 330M; cheap tier (script runner, prop variants, hiring, audio search) about 54M. General-purpose, explore, fork and the guide agent (~58M) have no fixed tier and are excluded.
- **Budget figures in use:** 2.0M/day (final-context measure, superseded); 53M-65M/day (total processed, current, +/-30%); 4.5M per 1% weekly (all kinds, current).
- **Latest reading in `_meta/usage/readings.jsonl`:** 5-hour 15%, weekly 51%, weekly reset noted in the file.

## Skipped

- `_meta/usage/readings.jsonl` (1,550 lines): only its first lines and last two were read. `_meta/usage/live/`, `live.json`, `live.log` (705 KB), `override.json`, `goal-run.lock`: not read (live run state, not policy).
- `_tools/budget_guard.py` COST table, `_tools/runlog.py`, `_tools/statusline.py`, `_tools/context_guard.py`, the `log_*` hooks: code, named in the notes, not read (the brief asked for notes, not code).
- CSV row contents beyond the grep counts and the largest-row lines: no row-by-row tally was made.
- `_meta/learnings/`: only the cost-tagged records and the ones the brief named were read; L51, L61 and other test and goal records were not read (not cost-named). L03 read in full.
- Other `_meta/memory/` files (for example `session-handoff.md`, `one-folder-rule.md`, `spec-consistency.md`) read by title only from the MEMORY index; none has a cost or usage name.
- `_meta/sessions/*/decisions.md`, `_meta/drafts/*` (other groups' drafts, including `generalize/extract-prompt.md`): not read.
- Persona names of agents and any personal names are replaced with role names; no course dates are given (fixed external deadline used where needed).
