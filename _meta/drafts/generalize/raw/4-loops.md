# 4 - Loops and their write-ups (raw notes)

Scope: STYLE_LOOP.md, CREW.md, GOAL_AGENT.md, PIPELINE.md, MILESTONES.md, operator/ (CONTEXT.md, escalate.md, queue.md). Learning records read in full: L21, L40, L52, L55. Other learning IDs appear only as index titles (`_meta/learnings/_index.md`) and are marked as such. Course dates are written as "a fixed external deadline"; personal names, emails, local paths and external URLs are left out. Agent persona names are kept.

## 1. Visual style loop (Generator, Evaluator, Refiner for scenes)

- **Name:** Visual style loop. Controller `_tools/style_loop.py`; script evaluator `_tools/style_check.py`; judgement evaluator Vera (style critic).
- **Problem:** scenes must keep the approved look (rules V1 to V15 in STYLE_GUIDE.md) without a person checking every render. A single judge can be persuaded, so whatever a number can settle is a script row.
- **Roles:** Generator and refiner for 3D rows: Bob (Sonnet). Refiner for UI rows: Patricia (Sonnet). Script evaluator: `style_check.py` (stdlib, no tokens). Judgement evaluator: Vera (Sonnet, reads the PNG shots). Test gate: the unit suite run on the sandbox copy.
- **Files and flow:** a sandbox copy of `game/` (the game itself never changes). `style_shots.gd` renders six shots and `measure.json`. `style_check.py` produces blocking rows. Vera reads the shots and scores every asset. A round passes only when Vera passes and there is no blocking script row. A FAIL sends open rows to Bob or Patricia, up to 3 rounds. The loop ends with `sandbox.patch` for the designer to apply. Record: `game/reports/style/<slug>/run-N/blackboard.md`, in the shared format `_templates/blackboard.md`.
- **Needs:** `_tools/style_loop.py`, `_tools/style_check.py`, `_tools/style_critic_check.py` with `_tools/fixtures/style/`, `game/tests/style_shots.gd`, `.claude/agents/style-critic.md`, Godot for renders, the unit suite as gate, a guard for picked props and UI layout. Model tiers: Sonnet for Bob, Patricia, Vera; the script half uses no tokens.
- **Cost (as stated):** run-5 (3 rounds, no designer step) 768,463 tokens; run-1 581,609; the earlier 0.1.2 run 466,798 with two designer stops. "Vera costs about 53k tokens per round." Bob: "51k on a small fix list and 256k when his rows need layout reasoning" (STYLE_LOOP.md, Cost).
- **Failure modes:** the refiner broke more than it fixed (truck motion and size, jars, Spin icon), which led to the sandbox, guard and gate (L43, index title only). The gate undid a good Patricia turn because of a flaky real-time test; a re-run-once fix is listed as planned (STYLE_LOOP.md, MILESTONES.md Open). Bob's scope (scenes and materials only) could not fix rows needing script or config changes (0.1.2 run). The first render failed on a second machine with no import cache (L38, index title only).
- **Status:** current. The designer-stop rule for two-answer rows is superseded by the loop's own choice of option A (2026-11-20).

| # | item | source | quote | class | status | basis |
|---|---|---|---|---|---|---|
| 1 | Measure first, judge second | STYLE_LOOP.md, What makes it rigorous | "Measure first, judge second." | general | current | observed |
| 2 | A round needs both evaluators to pass | STYLE_LOOP.md | "A round passes only when Vera says PASS and style_check.py has no blocking row." | general | current | observed |
| 3 | Judge scores every asset out of 10; below 6 is a blocking row | STYLE_LOOP.md | "each prop and UI element gets a score out of 10 with a one-line reason" | general | current | observed |
| 4 | Refiners get a slice of the board, not the board | STYLE_LOOP.md | "Refiners get a slice, not the board." | general | current | observed |
| 5 | Two-answer rows: the loop takes option A and logs it; only a row no guide token can fix stops the loop | STYLE_LOOP.md | "Only a row that nothing in the current guide can fix (a new token or a rule change) still stops the loop." | general | current | observed |
| 6 | Designer stop for every A/B row | STYLE_LOOP.md, 0.1.2 run | "The loop held them back from Bob and added the question, with votes" | general | superseded by item 5 (loop's own choices, 2026-11-20) | observed |
| 7 | Refiners cannot break the game: sandbox, guard, test gate, undo on a failing turn | STYLE_LOOP.md | "The refiners can't break the game" | general | current | observed (L43 title as cross-reference, inferred) |
| 8 | The gate compares against a baseline run before any edit | STYLE_LOOP.md, run-3 note | "the gate compares against a baseline run before any edit" | general | current | observed |
| 9 | Guard puts back any change to motion | STYLE_LOOP.md | "a guard puts back any change to motion" | general | current | observed |
| 10 | UI rows go to a UI refiner who may restyle but never move | STYLE_LOOP.md | "UI rows go to Patricia, who may restyle but never move it." | general | current | observed |
| 11 | Scene-only refiner limit | STYLE_LOOP.md, 0.1.2 run | "That is a real limit of a scene-only refiner." | general | superseded by item 10 (UI refiner) | observed |
| 12 | Palette parsed from the guide on every run | STYLE_LOOP.md | "The palette is parsed from the guide on every run, so the designer's edits to the guide take effect without code changes." | general | current | observed |
| 13 | Measured thresholds (CIE Lab distance, touch size, font size, contrast, glass alpha) | STYLE_LOOP.md | "palette distance in CIE Lab" | game-only | current | observed |
| 14 | Critic sees only what scripts cannot measure | STYLE_LOOP.md | "The critic sees only what scripts can't measure" | general | current | observed |
| 15 | Both evaluators are calibrated on known-bad fixtures | STYLE_LOOP.md, Evaluator calibration | "The evaluators are tested." | general | current | observed |
| 16 | A removed part of a picked prop is removed entirely, so no empty nodes stay | STYLE_LOOP.md, run-5 | "The guard now removes parts added to a picked prop entirely" | general | current | observed |
| 17 | Re-run a failing gate test once before undoing a turn | MILESTONES.md, Open (grader's next steps) | "a new failure is re-run once (alone) before the turn is undone" | general | current (planned; built state not shown in these files) | observed |
| 18 | Script rows go through the cheap path before the judge is called | MILESTONES.md, Open | "Vera runs only once the script rows are clear" | general | current (planned; built state not shown) | observed |
| 19 | Judge's wording cannot keep a locked prop's shape; the guard does | STYLE_LOOP.md, run-5 | "The guard, not the critic's wording, is what kept the prop's shape." | general | current | observed |
| 20 | Refiner cost grows with layout reasoning, so script-only rows should be sent less often | STYLE_LOOP.md, Cost | "He is the cost to watch, and it argues for sending him script-only rows less often." | general | current | observed |

## 2. Voice content loop (the content crew: Ruth, William, Clara, generate.py)

- **Name:** Content crew loop. Controller `_tools/generate.py`; script checks `_tools/voice_check.py`; cached source quotes `_tools/source_cache.py`; agents Ruth (research, Sonnet), William (writer, Sonnet), Clara (content critic, Sonnet). Martin, the hiring agent, wrote Clara and Ruth.
- **Problem:** player text (onboarding, biome intros, Bee Journal) must match the GDD and cite real sources, without a person re-checking every line.
- **Roles:** Ruth writes the research brief for Journal runs (skipped with `--no-research`). William drafts from the GDD and the brief, and does no research himself. Clara checks the draft and replies with a verdict. The script checks T5 (cited GDD section exists), T2 (glossary terms) and empty table cells run before Clara.
- **Files and flow:** brief (Ruth) → draft (William) → blackboard (round 1 full draft, later diffs) → `voice_check.py` → Clara verdict. FAIL: rows asking for a better source go to Ruth, other rows to William, up to 3 rounds. PASS ends with `status: draft` for the designer. A cap stop or a third FAIL keeps the draft as `needs-review`. Commands: `generate.py <slug> --type ... --request ...`, `--revise`, `--no-research`, `--max-tokens` (default 500,000). Record: `content/_runs/<slug>/run-N/blackboard.md`.
- **Needs:** Python 3.10 or later, the Claude Code CLI logged in, GDD.md, `_tools/critic_check.py` with its fixtures (known-bad drafts), `_tools/test_generate.py` (fake agents, no tokens), `_templates/blackboard.md`, the run-log writer to `_meta/agent-runs.csv`.
- **Cost (as stated):** onboarding script 221k and 195k; biome intros 301k; fictional Journal 352k; real-species Journal 879k, 503k and 1,170k; biome-intros re-run 196,227 (two Clara calls, one William). One actual run (`guides-run-5`, two rounds): USD 0.32 for 186,229 tokens (PIPELINE.md). "Total processed" is far larger than "final context" for the same run (234,632 against 39,232). "a single turn costs about 12,000 tokens before any work".
- **Failure modes:** William researching alone overclaimed and cost 720k tokens (CREW.md). Ruth on Haiku marked eight claims "all supported" against its own notes. The first Clara passed a bad draft with an empty findings table. The critic check missed one of three known errors on each of two runs (2026-11-01). Real-species Journal runs stopped at the token cap twice. No L-ID is cited for these in the docs.
- **Status:** current. Superseded: Clara fetching every cited URL (by cached quotes), William researching alone (by Ruth), Clara's five checks (by seven scored checks), Ruth on Haiku (back on Sonnet).

| # | item | source | quote | class | status | basis |
|---|---|---|---|---|---|---|
| 1 | Writer uses no research of its own; unsupported facts are left out | CREW.md, step 2 | "a fact no brief supports stays out of the text." | general | current | observed |
| 2 | Ruth's brief: each claim as narrow as its quote; capped searches and fetches | CREW.md, step 1 | "every claim as narrow as its quote" (cap: "at most 6 searches and 12 fetches") | general | current | observed |
| 3 | Orchestrator gives each agent only its slice of the history | CREW.md, Blackboard | "it hands each agent only the slice it needs in the prompt" | general | current | observed |
| 4 | PASS needs evidence: a Checked list and a sources check | CREW.md, What the critic caught | "a required "Checked" list, a sources check" | general | current | observed |
| 5 | Clara fetches every cited URL herself | CREW.md, step 4 | "She fetches every cited URL herself rather than trusting the brief." | general | superseded by source_cache.py (cached quotes, built 2026-11-20) | observed (CREW.md, MILESTONES.md Open) |
| 6 | Clara runs five checks | CREW.md, step 4 | "runs five checks" | general | superseded by the seven scored checks (STYLE_LOOP.md lists seven, including Look & words and Completeness) | observed (both files disagree) |
| 7 | Each check scored 0 to 10; a check below 6 needs a blocking row | STYLE_LOOP.md, What makes it rigorous | "A check with a blocking row scores below 6" | general | current | observed |
| 8 | T5 and T2 checked by script before the critic is called | MILESTONES.md, Open (grader's next steps) | "checked by script before Clara, as style_check.py runs before Vera" | general | current (built 2026-11-17) | observed |
| 9 | Token cap is checked after each FAIL, so a run can finish above it | CREW.md, step 5 | "so a run can finish above it" | general | current | observed |
| 10 | A failed agent call marks the blackboard failed and logs what was spent; a fresh run can replace it | CREW.md, Not crashing | "A failed agent call marks the blackboard `result: failed`" | general | current | observed |
| 11 | A finished run is never overwritten | CREW.md, Not crashing | "A finished run is never overwritten." | general | current | observed |
| 12 | Two token measures per call: total processed and final context | CREW.md, Records | "total processed (summed over the call's turns)" | general | current | observed |
| 13 | Each call's transcript kept on the machine, out of git | CREW.md, Records | "kept on the machine and out of git" | general | current | observed |
| 14 | Decision fields that agents never read | CREW.md, Provenance | "which agents never read" | general | current | observed |
| 15 | Agents written from the workspace template by a hiring agent | CREW.md, intro | "Clara and Ruth were themselves written by a fourth agent" | general | current | observed |
| 16 | Real-species facts need a conservation partner's review before launch | CREW.md, Limits | "need a conservation partner's review before launch." | game-only | current | observed |
| 17 | Critic scores vary run to run; repeated misses trigger a review of rules or model | CREW.md, Limits | "treats repeated misses as the signal to revisit her rules or model" | general | current | observed |
| 18 | Ruth on Haiku produced unsupported "all supported" claims | CREW.md, Limits | "Her Haiku brief called eight claims "all supported" while its own notes said otherwise" | general | superseded by Ruth on Sonnet (model tier) | observed |
| 19 | Research by the writer costs far more than research by Ruth | CREW.md, Limits | "Research is expensive: William's two calls in that run took 706k tokens" | general | current | observed |
| 20 | Fictional species skip research | CREW.md, step 1 | "`--no-research` skips her, e.g. for fictional species" | general | current | observed |

## 3. Goal-oriented build agent (goal_agent.py)

- **Name:** Goal agent. Controller `_tools/goal_agent.py`; tests `_tools/test_goal_agent.py`; spec parsed from `game/specs/<spec>.md`. Its demo run built one version from one spec.
- **Problem:** build what a spec asks for that the game lacks, in an order that can be read, tested and repeated. The reasoning (parse, scan, gaps, score) is code and spends no tokens. Only the code-writing step calls agents.
- **Roles:** Patricia (scripts), Bob (scenes) and Quinn (test lines), each a fresh headless `claude -p` given only its spec slice. Rex runs the scripts. The checks are `contract_check.py`, `godot_run.py`, `ui_shots.py` and `mutate.py --since`. Doris checks a spec's claims against the code (spec_factcheck). The budget guard (`budget_guard.decide()`) runs before every agent call.
- **Files and flow:** `parse_spec()` → goals (H handoff, C changes, T test lines) → `scan()` and `gaps()` (done, partial, missing, with evidence) → `priority_score()` → top goal → agents → checks → up to 2 fix rounds → checkpoint commit and ledger → re-scan, until nothing is left or a stop. Record: blackboard, briefs, ledger, `gaps.json`, checkpoint commits, run-log rows.
- **Needs:** Python, the Claude Code CLI, Godot, the game folder with specs and tests, `_templates/blackboard.md`, `budget_guard.py`, `checkpoint.py`, `spec_factcheck.py`, the test file with 34 cases at first (52 after the L40 fixes).
- **Cost (as stated):** first run 6,110,208 tokens over 27 calls; second 2,455,757 over 11; third 10,630,066 over 42; the hive-alignment goal 4,566,414 over 15 with no finish; total 23,762,445 over 95 calls. Single goal: C2 2,855,348. "The reasoning layer (scan, gaps, scores) costs no tokens." One run about 1.5M tokens all-in (1.1 to 2.2M), per MILESTONES.md.
- **Failure modes:** the spec made claims about existing behaviour that were wrong (L52). Each round ran the full unit suite (L40). "Green with nothing changed" was committed as built. The hive-alignment goal used 8 fix rounds and was finished by hand. Cross-referenced records (index titles only, inferred): L19, L34, L41, L44, L47 to L49, L53, L56, L57, L62 to L67.
- **Status:** current. Superseded: the per-round check of "the Godot unit and start suites" (by own tests per round plus one full gate, L40); committing on `milestone/0.1.4` (by `main`-only commits, 2026-11-21); native `/goal` alone (by running both together, adopted for 0.2).

| # | item | source | quote | class | status | basis |
|---|---|---|---|---|---|---|
| 1 | The reasoning layer is plain code, so the order can be read and tested | GOAL_AGENT.md, How it decides | "is plain Python that spends no tokens, so the order can be read and tested." | general | current | observed |
| 2 | A goal is done only with green tests and present evidence | GOAL_AGENT.md, step 2 | "A goal is done when its tests are green and its evidence is present." | general | current | observed |
| 3 | Priority score: ready times (3 times unblocks, plus 2 times value, minus cost) | GOAL_AGENT.md, step 3 | "ready × (3·unblocks + 2·value − 1·cost)" | general | current | observed |
| 4 | Value tiers: play-test fix 3, designer feature 2, housekeeping 1 | GOAL_AGENT.md, step 3 | "3 for a play-test fix, 2 for a designer feature, 1 for housekeeping." | reword | current | observed |
| 5 | Ambiguous goals are held, not scored; the rest are built, then the run stops with the question | GOAL_AGENT.md, step 4 | "is not scored. The rest are built, and then the run stops with the question." | general | current | observed |
| 6 | A build run starts only after the spec's claims have been fact-checked against the code | GOAL_AGENT.md, step 4 | "a build run starts only once `spec_factcheck.py` has had" | general | current | observed (L52 cited in the same paragraph; L52 record read) |
| 7 | An "I assumed" reply stops the run after the step's green commit | GOAL_AGENT.md, step 4 | "a reply line saying "I assumed" stops the run after its step's green commit" | general | current | observed |
| 8 | Dependencies: scene work waits on the handoff; a test line waits on its change | GOAL_AGENT.md, step 1 | "a change with scene work waits on the handoff, and a test line waits on the change it tests" | general | current | observed |
| 9 | Fix rounds capped at 2; agent turns capped at 15 | GOAL_AGENT.md, step 5 and Compared table | "fix rounds are capped at 15 turns" | general | current | observed |
| 10 | Checks in each round: the Godot unit and start suites | GOAL_AGENT.md, step 5 | "the Godot unit and start suites (`godot_run.py`)" | general | superseded by own tests per round plus one full gate (L40) | observed (L40 record read) |
| 11 | Own tests per round; a non-own failing test is rerun alone once; one full unit gate before the checkpoint | L40 record (read in full), cited in MILESTONES.md | "as `goal_agent.py` does (L40)" | general | current | observed |
| 12 | Checkpoint commit on the current branch, never pushed | GOAL_AGENT.md, step 5 | "never pushed" | general | superseded by commits on `main` only (2026-11-21) | observed |
| 13 | Budget guard runs before every agent call; the agent calls it itself because the hook only sees the Agent tool | GOAL_AGENT.md, step 5 | "The hook only sees the Agent tool, so the agent calls it itself" | general | current | observed |
| 14 | Each agent is a fresh headless run given only its spec slice | GOAL_AGENT.md, step 5 | "given only its spec slice" | general | current | observed |
| 15 | Gap evidence: config keys, node names, tests under a group comment, ledger | GOAL_AGENT.md, step 2 | "the tests registered in `tests/run_tests.gd` under a group comment naming the spec" | general | current | observed |
| 16 | Green with no change is held, not committed as built | GOAL_AGENT.md, Manual changes 4 | "Green with nothing changed" counted as built | general | current | observed |
| 17 | A `/goal` condition must be something the agent can make true on its own | GOAL_AGENT.md, Compared with /goal; L23 title | "a `/goal` condition has to be something the agent can make true on its own." | general | current | observed (L23 title as cross-reference) |
| 18 | Native `/goal` alone replaced by running both: `/goal` as the outer loop, scripted gaps as the test | GOAL_AGENT.md, Compared with /goal | "`/goal` stays the outer loop" | general | superseded by running both together (adopted for 0.2); a `/goal` wrapper is still listed as backlog in the memory index | observed |
| 19 | The loop has no give-up rule for visual problems | GOAL_AGENT.md, Cost and What the order shows | "It doesn't know when to give up on a visual problem." | general | current | observed |
| 20 | New spec items are picked up by the re-scan, not by restarting | GOAL_AGENT.md, What the order shows | "New spec items were picked up by the re-scan, not by restarting." | general | current | observed |
| 21 | Blackboard follows the format shared by all loops | GOAL_AGENT.md, step 3 | "The board follows the format all three loops share" | general | current | observed |
| 22 | Run stops on its own when no goal is left | GOAL_AGENT.md, What the order shows | "The loop stopped on its own when the gaps were closed" | general | current | observed |
| 23 | Final tally of one version (38 of 38 goals) and per-goal costs | GOAL_AGENT.md, In short and Cost | "38 of 38 goals done" | game-only | current | observed |
| 24 | Other goal-agent failure records (titles only, not opened) | _meta/learnings/_index.md | "The scan read an older log and held a green goal" (L44 title) | general | current | inferred (index titles only; records not read) |
| 25 | A render command with environment variables was blocked, so the agent never saw its scene | GOAL_AGENT.md, Manual changes 6 | "the permission check blocked it in C10 and in C5" | general | current (no fix stated) | observed |

## 4. Script runner (Rex) and the shell guard

- **Name:** Script runner Rex with the shell guard (`guard_shell.py`, rule 7). Agent definition `.claude/agents/script-runner.md`, Haiku, tools Read, Grep, Glob, Bash.
- **Problem:** Godot tests, builds, mutation runs and shots produced logs that filled the QA or orchestrator context. One run cost 1.16M to 9.06M tokens.
- **Roles:** Rex runs the scripts and replies with counts and first error lines only. Only the main session dispatches Rex, and no other agent runs scripts. Quinn writes tests and does not run them.
- **Files and flow:** `godot_run.py` summarises each suite. Rex runs it and replies briefly. The guard refuses the Godot test, build, mutation and shot scripts in any shell except Rex's, checked in both directions. Test-speed flags are in the memory index entry on test speed.
- **Needs:** `godot_run.py`, `mutate.py`, `ui_shots.py`, `build.py`, `guard_shell.py`, `.claude/agents/script-runner.md`, the shell guard wired in the settings, a Haiku model tier.
- **Cost (as stated):** before, Quinn ran the suites himself: "USD 1.50 (CAD 2.13) on average" per run, 1.16M to 9.06M tokens. After, about 88k tokens per run; "122 runs for USD 0.44 (CAD 0.62) in all, under half a cent each".
- **Failure modes:** the main session and Quinn ran scripts themselves (L21: 974k tokens, 38 turns in one brief). Real-time tests hit the 15-minute cap (L17, index title only). A render command was blocked by the permission check (GOAL_AGENT.md).
- **Status:** current. The earlier practice of Quinn running his own suites is superseded.

| # | item | source | quote | class | status | basis |
|---|---|---|---|---|---|---|
| 1 | Scripts are dispatched by the main session to Rex, never by another agent | AGENTS.md route table | "dispatched by the main session, reporting to it" | general | current | observed |
| 2 | Quinn's briefs no longer tell him to run tests | L21 record (read in full) | "Quinn's briefs no longer say to run tests" | general | current | observed |
| 3 | Guard refuses the Godot scripts in any shell but Rex's | L21 record (read in full) | "the Godot test, build, mutation and shot scripts are refused in any shell but Rex's" | general | current | observed |
| 4 | Rex replies with counts and first errors only | PIPELINE.md, Mid-project cost reduction | "Rex (Haiku) runs it and replies with counts and first errors only" | general | current | observed |
| 5 | Replies are at most 150 words | AGENTS.md, Session flow | "Replies are at most 150 words." | general | current | observed |
| 6 | Fast test flags: one unit subset at time scale 6 after a hand fix | memory index line on test speed | "Rex runs ONLY start + `unit --only <real test names> --time-scale 6`" | general | current | observed (memory index line only; file not opened) |
| 7 | Tests at real-time speed hit the cap | L17 title, index only | "Tests ran at real-time speed and hit the 15-minute cap" | general | current | inferred (index title only) |

## 5. Automated pipeline and its audit (spec to web build)

- **Name:** The automated pipeline: spec to goal agent to build, tests, shots, text export, web export and upload. Write-up `PIPELINE.md`, full audit in a PDF (not opened).
- **Problem:** show that agent output lands in the engine without manual reformatting, and say which manual steps and costs remain.
- **Roles:** goal agent (controller), Patricia, Bob and Quinn (writers), Rex (scripts), William and Clara (text, via `generate.py`), `journal_csv.py` (approved Markdown to translation CSV), `build.py` (web export), `contract_check.py` (every node a script looks up exists in a scene).
- **Files and flow:** a spec → the goal agent → agents write straight into the Godot project → tests, mutation checks and shots → text through the content loop → `journal_csv.py` → `TranslationServer` → `build.py` zips the web build. Upload to itch is by hand. The write-up proposes `pipeline.py` as a script orchestrator, not built.
- **Needs:** the scripts above, Godot 4.2.1, the content loop, a manual upload step.
- **Cost (as stated):** whole project USD 730.25 (CAD 1,036.96), mostly cache reads. The Opus orchestrator session was USD 584 (80%). Agents that build, write and check cost USD 146. About USD 27 per working day, about USD 80 per playable version, at list prices. One goal-agent build of a spec: USD 8.44 to 16.47. One content run: USD 0.32.
- **Failure modes:** play-testing finds layout and visibility bugs that pass every test (L52). The goal agent stopped five times in one version for hand debugging or acceptance by note. Upload and export are manual. The long-lived orchestrator session is the main cost (see section 6, L55).
- **Status:** the flow is current. The `pipeline.py` orchestrator is a proposal (the write-up's status is "proposed").

| # | item | source | quote | class | status | basis |
|---|---|---|---|---|---|---|
| 1 | Proposed script orchestrator `pipeline.py` replaces the long Opus session | PIPELINE.md, Architectural change | "a script orchestrator, `pipeline.py`, that chains the stages" | general | current (proposed, not built) | observed |
| 2 | Designer approvals stay manual by design | PIPELINE.md, Manual steps | "nothing reaches the GDD or the game without the designer's yes" | general | current | observed |
| 3 | Proposed: auto-accept content that passes the critic and script checks with no open rows | PIPELINE.md, Manual steps | "auto-accept content that passes Clara and the script checks with no open rows" | general | current (proposed) | observed |
| 4 | Proposed: a visual check on every build, judged against the UI design doc | PIPELINE.md, Manual steps | "a visual check on every build" | general | current (proposed) | observed |
| 5 | Proposed: a third fix round with a stronger model, then skip-and-report instead of a stop | PIPELINE.md, Manual steps | "a third round with a stronger model and the failing test's diag lines" | general | current (proposed) | observed |
| 6 | Proposed: export from the approval step and upload with itch's CLI | PIPELINE.md, Manual steps | "upload with itch's `butler` CLI from `build.py`" | general | current (proposed) | observed |
| 7 | Sonnet instead of Opus for the orchestrator would save about USD 290 | PIPELINE.md, Cost | "Sonnet instead of Opus there would save about USD 290" | general | current (estimate) | observed |
| 8 | Layout bugs pass every test and reach the play-test | PIPELINE.md, Manual steps (L52) | "pass every test and reach the designer (L52)" | general | current | observed |
| 9 | Sustainability test: cost per working day and per version | PIPELINE.md, Cost | "About USD 27 (CAD 38) per working day" | general | current | observed |
| 10 | Play-link gate: a stranger plays within two minutes with no setup | MILESTONES.md, A7 brief | "a stranger opens it and plays within 2 minutes with no setup instructions" | game-only | current | observed |

## 6. Operator (Oscar), retired; replaced by the session flow

- **Name:** The operator, a Sonnet routing agent launched with `claude --agent operator`, retired 2026-11-23. Files: `operator/CONTEXT.md` (process), `operator/escalate.md` (stops), `operator/queue.md` (jobs). Definition `.claude/agents/operator.md` was deleted (L55).
- **Problem:** the Opus main session used about 83% of logged tokens (735M across 44 sessions, 98% cache re-reads), and about half of that sat in sessions spent routing and waiting.
- **Roles:** the operator sent each task to its owner (script, loop or agent) per the route table, waited without spending turns, relayed stops, and did mechanical upkeep. Judgement went to the designer or an Opus session.
- **Files and flow:** seven-step process (restate, find owner, brief with a 150-word reply, wait, read the reply, upkeep, end the session). Stops split into "to the designer" and "to an Opus session". Upkeep included checkpoint commits, the handoff line and the queue status.
- **Needs:** the agent definition, the route table in AGENTS.md, the handoff file, `checkpoint.py`, the budget guard.
- **Cost (as stated):** the operator was built against the 83% figure: "a cheaper model, a smaller context, and fewer turns." No measured operator cost is recorded in these files. The planned Phase 5 comparison with Opus sessions has no result in these files.
- **Failure modes:** it stopped at the first real task in every session that ran it (L55). Each hand-off meant a new session, and the designer kept switching to an Opus session.
- **Status:** superseded by the session flow in AGENTS.md: one job per session picked with `/next`, scripts to Rex, small admin to a cheap subagent, replies at most 150 words, and `_tools/context_guard.py` warning at 50% and 75% of the window (L55).

| # | item | source | quote | class | status | basis |
|---|---|---|---|---|---|---|
| 1 | Purpose: run the day's work on Sonnet instead of Opus | operator/CONTEXT.md | "One job: run the designer's day of work on Sonnet instead of Opus." | general | superseded by the session flow | observed |
| 2 | Opus main session's share of logged tokens (the reason for the operator) | operator/CONTEXT.md | "the Opus main session used about 83% of all logged tokens" | general | superseded (figure kept as history) | observed |
| 3 | Designer-only stops: proposal acceptance, GDD changes, push, deletes outside the repo, budget override, ambiguous goals | operator/escalate.md | "Accepting a proposal, or any change to `GDD.md`" | general | current (the one rule is still in AGENTS.md) | observed |
| 4 | Opus-only stops: trade-offs, loop or script logic changes, the same failure twice | operator/escalate.md | "Changing a loop or a script's logic" | general | superseded (Opus main session does these directly) | observed |
| 5 | A designer instruction overrides the same-failure-twice stop for its job | operator/escalate.md | "a designer instruction in the session" | general | superseded | observed |
| 6 | Designer-only stops are never overridden | operator/escalate.md | "The "To the designer" stops are never overridden." | general | superseded (no override rule in AGENTS.md) | observed |
| 7 | Edit lines, not files | operator/CONTEXT.md, Hard limits | "Edit lines, not files (team rule 5)." | general | current (also in the memory index) | observed |
| 8 | Park a blocked goal in a git stash with a handoff line | operator/CONTEXT.md, Hard limits | "Parking a blocked goal: `git stash push -u -m" | general | superseded (no stash rule in AGENTS.md) | observed |
| 9 | Operator's own check: keep it only if cheaper and no extra rework | operator/CONTEXT.md, Check | "the operator stays only if it costs less and the designer saw no extra rework" | general | superseded (retired; no result recorded) | observed |
| 10 | Queue: one row per job with a status, and the built tooling it left behind | operator/queue.md | "Each row is one job and its status" | general | current for built rows (end-of-day prep and checks, status script, live view) | observed |
| 11 | Queue row: commits to `main` only, milestone branches dropped | operator/queue.md, row 7 | "all work on `main`" | general | superseded (branches dropped 2026-11-21) | observed |
| 12 | Context guard warns to rewrite the handoff and ask for /clear | AGENTS.md, Session flow; L55 | "rewrite the handoff and tell the designer to /clear" | general | current | observed |
| 13 | Header link to `_meta/learnings.md` is stale; the records are in the `_meta/learnings/` folder | operator/*.md, header | "`_meta/learnings.md` L55" | general | superseded by the `_meta/learnings/` folder (header link stale) | observed (folder listing) |

## 7. Milestone plan and cost forecast

- **Name:** Milestone plan with a cost forecast. File `MILESTONES.md`. No agent: the designer approves. External grader feedback is turned into planned builds before the next loop run.
- **Problem:** fit build stages and version numbers to fixed external deadlines, and forecast agent cost and calendar time.
- **Roles:** the designer (plan and approval). The forecast is measured from `_meta/agent-runs.csv` and the goal ledger.
- **Files and flow:** stages (prototype, vertical slice, alpha, beta, launch); version `0.<milestone>.<build>`; one spec per milestone; each milestone adds a play-test fix build and design work; forecast by phase using sizes S, M and L in runs.
- **Needs:** `_meta/agent-runs.csv`, `_meta/agent-runs.md`, the goal ledger, a roadmap proposal for sizes.
- **Cost (as stated):** one goal-agent run about 1.5M tokens all-in (1.1 to 2.2M), about one third of a percent of the weekly limit, about 8 runs per hour of agent time. Whole forecast about 2,650 runs, about 4B tokens, about 9 weeks of the full weekly limit, about 350 hours. "Ranges are ±30% or more."
- **Failure modes:** held rows and outside gates hold the calendar whatever the budget. The grader's flaky-check gap led to the gate re-run planned in section 1.
- **Status:** current. The forecast is dated and will drift.

| # | item | source | quote | class | status | basis |
|---|---|---|---|---|---|---|
| 1 | Build stages: prototype, vertical slice, alpha, beta, launch | MILESTONES.md, intro | "prototype (tests one question, thrown away or folded in)" | general | current | observed |
| 2 | Version number is milestone then build, set in the engine config | MILESTONES.md, intro | "`0.<milestone>.<build>` until launch" | reword | current | observed |
| 3 | Each milestone has its own specs, not one growing spec | MILESTONES.md, intro | "Each milestone has its own specs" | general | current | observed |
| 4 | Each milestone adds a play-test fix build and design work | MILESTONES.md, Cost forecast | "each milestone adds a play-test fix build (~40 runs) and design-side work (~10-15)" | general | current | observed |
| 5 | Sizes S, M and L in agent runs, from the roadmap proposal | MILESTONES.md, Cost forecast | "S ≈ 6, M ≈ 22, L ≈ 65 runs" | general | current | observed |
| 6 | Forecast ranges are wide | MILESTONES.md, Cost forecast | "Ranges are ±30% or more." | general | current | observed |
| 7 | Calendar set by the weekly limit, with most of each week on builds | MILESTONES.md, Cost forecast | "The weekly limit sets the pace" | general | current | observed |
| 8 | Held rows and outside gates hold the calendar whatever the budget | MILESTONES.md, Cost forecast | "hold the calendar regardless of budget" | general | current | observed |
| 9 | Check the run log daily for the budget | MILESTONES.md, Open | "check `_meta/agent-runs.md` daily" | general | current | observed |
| 10 | Upload to the external store only at a new milestone number (or for an assignment demo) | MILESTONES.md, Open | "a build goes to itch.io only when a new milestone number is reached" | reword | current | observed |
| 11 | Feedback becomes planned builds before the next loop run | MILESTONES.md, Open (grader's next steps) | "Both built before the next `style_loop.py` run" | general | current | observed |
| 12 | A flaky check undid a good fix it could not have caused | MILESTONES.md, Open (grader's next steps) | "a flaky real-time check undid a good colour fix it couldn't have caused" | general | current | observed |
| 13 | Assignment demo link resubmitted after each milestone | MILESTONES.md, Open | "Each assignment is submitted as a demo link, resubmitted after every milestone." | game-only | current | observed |
| 14 | Forecast total (runs, tokens, weeks, hours) | MILESTONES.md, Cost forecast | "~2,650" | game-only | current (dated forecast) | observed |

## Skipped

- Not opened: `_meta/drafts/a7/audit.pdf` (instruction). Figures in PIPELINE.md's audit summary are cited as stated and not checked.
- Referenced by operator/ but not opened: `_meta/drafts/operator/analysis.md`, `wiring.md`, `obstacles-2026-11-21.md`. The "83%" figure is therefore taken from operator/CONTEXT.md only.
- Learning records read in full: L21, L40, L52, L55. All other IDs above come from `_meta/learnings/_index.md` titles only and are marked inferred.
- Memory: only the index lines in the session context (`_meta/memory/MEMORY.md`) were used. No memory file was opened. The `/goal` wrapper status rests on the index line.
- Agent definitions in `.claude/agents/` and AGENTS.md were taken from the session context, not reopened.
- Not included on purpose: the designer's name and git identity, local paths, the itch, GitHub and video links, and the game's own content (names of specific props, costs of specific goals beyond the run totals). Course dates are generalized to a fixed external deadline; run dates are kept as workspace dates.
- Not in this group, left for other notes: the memory practices (`_meta/memory/`), the learnings and checks as a system (`_meta/learnings/`), the end-of-day skill, and budget_guard.py, which is referenced but has no write-up of its own here.
