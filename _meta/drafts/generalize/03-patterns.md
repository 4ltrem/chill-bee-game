# 03 - Patterns: the architecture

One section per reusable mechanism. Game nouns are replaced by roles: the **owner** (the one human), the **main session** (the strong-model chat the owner works in), the **source of truth** (the spec document), **artefacts** (whatever the project produces: scenes, chapters, code, pages). Source tags as in [02-principles.md](02-principles.md): `R1#n` … `R7`, learning IDs `Ln`, memory files by name.

Superseded ideas appear inside the pattern that replaced them as **Tried:** "X, replaced by Y, because Z".

## Contents

1. [Folder structure as agent architecture](#1-folder-structure-as-agent-architecture)
2. [Roster of narrow agents](#2-roster-of-narrow-agents)
3. [Propose, decide, apply](#3-propose-decide-apply)
4. [Generate, critique, revise on a blackboard](#4-generate-critique-revise-on-a-blackboard)
5. [Measure before the model judges](#5-measure-before-the-model-judges)
6. [Goal agent: build a spec goal by goal](#6-goal-agent-build-a-spec-goal-by-goal)
7. [Sandboxed refiner with guard and gate](#7-sandboxed-refiner-with-guard-and-gate)
8. [Cheap script runner](#8-cheap-script-runner)
9. [Session handoff, memory and consolidation](#9-session-handoff-memory-and-consolidation)
10. [One job per session and the context guard](#10-one-job-per-session-and-the-context-guard)
11. [End-of-day audit and commit](#11-end-of-day-audit-and-commit)
12. [Learnings shelf](#12-learnings-shelf)
13. [Vote page for human choices](#13-vote-page-for-human-choices)
14. [Usage logging and the budget guard](#14-usage-logging-and-the-budget-guard)
15. [Hooks that enforce rules](#15-hooks-that-enforce-rules)
16. [Plan in one session, build in a fresh one](#16-plan-in-one-session-build-in-a-fresh-one)
17. [Hiring agent](#17-hiring-agent)
18. [Sourced research brief](#18-sourced-research-brief)
19. [Decision log and decision page](#19-decision-log-and-decision-page)
20. [Fail-first tests and planted faults](#20-fail-first-tests-and-planted-faults)
21. [Named contract between two builders](#21-named-contract-between-two-builders)
22. [Checkpoint commits](#22-checkpoint-commits)
23. [Live view](#23-live-view)
24. [Model review and rework tally](#24-model-review-and-rework-tally)
25. [Generated docs and the consistency gate](#25-generated-docs-and-the-consistency-gate)
26. [Placeholder, log, confirm later](#26-placeholder-log-confirm-later)
27. [Two-machine sync (optional)](#27-two-machine-sync-optional)
28. [Test: two projects, first week](#28-test-two-projects-first-week)

---

## 1. Folder structure as agent architecture

- **Problem:** agents load too much, drift out of their lane, and nobody can tell which file is current.
- **How it works:** the folder tree *is* the routing (the ICM method, a vendored third-party skill, R5 skills #3). One entry file (`AGENTS.md`) maps every top-level folder and routes each kind of task to an owner, a shelf and a stop. Each shelf has a `CONTEXT.md` contract with four fixed parts: **Inputs** (split "Working, this run" / "Reference, when cited"), **Process**, **Outputs**, **Check**, plus a **Do NOT load** list (R1#3-6). Status lives in each file's frontmatter (`status:`), rolled up by a generated `_index.md` (R1#49-50). "Factory" (spec, templates, agent definitions, roster: stable) is kept apart from "product" (new each run) (R1#52). Retired folders stay with a header saying so (R1#178).

```
AGENTS.md            where things live · route by task · the one rule · session flow
<source-of-truth>.md the spec
proposals/<role>/    one shelf per proposing role   ─┐
<artefact shelves>/  one shelf per producing role    ├─ each with CONTEXT.md + _index.md
_meta/               team, run log, learnings, memory, sessions, drafts
_templates/          one blank per output type
_tools/              scripts + CONTEXT.md listing them
.claude/agents/      one definition per roster row
```
- **Needs:** `links.py` (every relative link resolves), `index.py` (generated indexes), a consistency check that every top-level folder is mapped (L46). Any model tier.
- **Cost / when not worth it:** the restructure took a day (R7 2026-10-26). Per-role contract cost fell for one role and rose for another (R6#43, inferred, tasks differ). Not worth it for a one-agent project or a week-long job.
- **Failure modes:** maps fall behind when nothing checks completeness (L46). Contracts naming retired paths stay stale (00-notes conflicts: `dream` step 2, operator header).
- **Origin here:** `AGENTS.md`, `CONTEXT.md`, `*/CONTEXT.md`, `.claude/skills/icm-architect/`, commit 4af8e88.

## 2. Roster of narrow agents

- **Problem:** one general assistant mixes roles, forgets rules and spends strong-model tokens on routine work.
- **How it works:** `_meta/team.md` lists each role: name, role, task type, model tier, *why that tier*, definition file, "checked by" and "signal (rework)" (R1#10, #20). Each definition (`.claude/agents/<slug>.md`) has a one-line description with its trigger, only the tools the job needs, a model, a pointer to its shelf contract, a capped final reply and an explicit out-of-scope list naming other owners (R5 X#3, X#11, X#15). Judges are read-only and reply with a machine-readable block only (R5 X#6-7). Personas (a first name per role) make routing in conversation short ("send it to the runner"); nothing depends on them.
- **Needs:** the agent template, the roster, a route row per agent; a consistency check that no roster row lacks a definition and a route (L55).
- **Cost / when not worth it:** each agent call pays ~12k tokens before any work (R4 §2). Don't create a role for a task that happens once; use a general subagent.
- **Failure modes:** agents working outside their brief: 11 records (04-learnings theme A). Rules held only in briefs get skipped (L21).
- **Origin here:** `_meta/team.md`, `.claude/agents/*.md`, `_templates/agent.md`.

## 3. Propose, decide, apply

- **Problem:** agents editing the source of truth directly makes it drift and hides who decided what.
- **How it works:** six steps (R1#41-46):
  1. **Request**: the owner names the question and the agent.
  2. **Propose**: the agent copies `_templates/proposal.md` into its shelf, `status: proposed`, with options, one recommendation, an impact table on every other part, parameters for the next agent, and at most 5 "Decisions needed" (R5 agents #6).
  3. **Decide**: the owner accepts, changes or rejects. *This is the check.*
  4. **Apply**: accepted decisions are edited into the source of truth; the open-questions list is updated; `status: applied`, plus ledger fields `decided:` and `decision:` that only the owner writes and agents never read (R1#48).
  5. **Log**: hooks record the run's cost.
  6. **Verify**: index and link checks pass.

  A later revision marks the earlier proposal `superseded` (R1#54). A spec error found by any agent goes under a "Spec issues" heading for the architect role, never edited directly (R1#72-73, #84).
- **Needs:** proposal template, `index.py`, `links.py`; a strong model for cross-system proposals (R1#12).
- **Cost / when not worth it:** an extra round per decision. Skip for a change with one obvious answer that the owner states directly.
- **Failure modes:** the spec itself wrong about current state (L52) or vague (L64); proposals are only as good as the spec they read (cluster 4).
- **Origin here:** `CONTEXT.md`, `proposals/CONTEXT.md`, `_templates/proposal.md`.

## 4. Generate, critique, revise on a blackboard

- **Problem:** a single generation pass misses rules; a human re-checking every line doesn't scale.
- **How it works:** a script (not an agent) runs the loop: optional research → generator drafts → **mechanical check** → critic verdict → revise, up to a round cap (default 3) and a token cap (R1#65-70). The critic scores each check 0-10 with a reason; below 6 needs a blocking row; PASS requires a "Checked" list (R4 §2 #4, #7). On FAIL, rows asking for a better source go to the researcher, the rest to the generator, which sees only the FAIL rows and edits only the flagged lines (R1#68). The critic gets the full draft in round 1, then only its last verdict and the diff (R1#67). A cap stop keeps the draft as `needs-review` (R1#69). The **blackboard** (`_templates/blackboard.md`) is one file per run written only by the script: request, rounds, verdicts, a "Waiting for the owner" section, a result with a per-call token table (R1#156-158). No agent reads it; each gets a slice. A finished or failed run is never overwritten; a revision opens a new run folder naming the previous one (R1#71).
- **Needs:** loop script, critic and generator definitions, mechanical check script, known-bad fixtures and a critic-check script, a fake-agent test of the loop (no tokens), the blackboard template. Mid tier for generator and critic.
- **Cost / when not worth it:** 186k-1.17M tokens per run here; USD 0.32 for a two-round run (R4 §2). Not worth it for text the owner will rewrite anyway, or without a written rule set for the critic to check against.
- **Failure modes:** critic scores vary run to run, repeated misses mean revisit its rules or model (R4 §2 #17); first critic passed a bad draft with an empty table (R4 §2). Token cap checked only after a FAIL, so runs can finish above it (R4 §2 #9).
- **Tried:** the critic fetching every cited URL itself, replaced by cached quotes from the research brief (`source_cache.py`), because re-fetching cost tokens for quotes already checked. The generator doing its own research, replaced by a research role, because it overclaimed and cost 720k tokens (R4 §2).
- **Origin here:** `CREW.md`, `content/CONTEXT.md`, `_tools/generate.py`, `_tools/test_generate.py`, `_templates/blackboard.md`.

## 5. Measure before the model judges

- **Problem:** a model critic is expensive and persuadable; many rules are just numbers.
- **How it works:** the style guide splits rules into **measured** (script rows: colour distance, sizes, contrast, required terms, cited sections exist) and **judged** (critic rows on rendered output) (R1#95, #173). The script runs first; a blocking script row goes straight back to the generator without calling the critic (R1#66; R4 §1 #18). A round passes only when both pass (R4 §1 #2). Rule values are parsed from the guide each run, so the owner's edits apply with no code change (R4 §1 #12). Both evaluators are tested on known-bad fixtures (R4 §1 #15; P22).
- **Needs:** a guide with numbered rules, a check script, fixtures, a critic-check script. No tokens for the script half.
- **Cost / when not worth it:** critic ~53k tokens per round here (R4 §1). Writing the check script costs more than it saves if the rule set is small or changes daily.
- **Failure modes:** the guard, not the critic's wording, was what held a locked shape (R4 §1 #19); critic caught 2 of 3 known errors per version (R6#40).
- **Origin here:** `STYLE_LOOP.md`, `_tools/style_check.py`, `_tools/voice_check.py`, `_tools/critic_check.py`, `_tools/fixtures/`.

## 6. Goal agent: build a spec goal by goal

- **Problem:** "build this spec" handed to one agent produces an unreadable, untestable order and claims done too early.
- **How it works:** a script parses the spec into goals (handoffs, changes, test lines), **scans** the workspace for evidence of each (done, partial, missing), and **scores** the rest: `ready × (3·unblocks + 2·value − cost)`, value 3 for a review fix, 2 for an owner feature, 1 for housekeeping (R4 §3 #3-4). The reasoning layer is plain code and spends no tokens (R4 §3 #1). Each top goal goes to fresh headless agents given only their spec slice; then checks; up to 2 fix rounds with one code owner each and a turn cap; then a checkpoint commit and a re-scan (R4 §3). It stops when nothing is left, or at a stop: an ambiguous goal (held, the rest built, then the question), an "I assumed" reply, a creative choice (R4 §3 #5, #7). Before a build, the spec's claims about current behaviour are fact-checked against the code; any untrue claim refuses the build (R4 §3 #6; L52). A goal is done only with green own tests *and* evidence (P12).
- **Needs:** spec format with goal IDs and an owner ("Contract") line per change, a test runner with "only these tests" mode, a checkpoint script, budget guard calls before every agent (the hook only sees the Agent tool), a fixture test of the reasoning with fake agents. Mid tier for builders; strong tier only for the owner's session.
- **Cost / when not worth it:** 1.1-2.2M tokens per run; USD 8.44-16.47 per spec build (R4 §3, §5). Not worth it before there is a test suite, or for a spec with fewer than ~5 items.
- **Failure modes:** 26 of 67 learnings touch it (raw/4 §3, L19-L67). Main families: tests that lie about evidence (L34, L51, L62, L63), test selection cost (L40-L42, L53, L67), fix routing (L12, L54, L65), spec gaps (L52, L57, L64, L66). No give-up rule for visual problems (R4 §3 #19).
- **Tried:** a native "run until condition" loop alone, replaced by running it as the outer loop with the scripted gap scan as its test, because its condition included steps only the human could do (L23). Full-suite checks per round, replaced by own tests per round plus one full gate, because wall time was 20× agent time (L40).
- **Origin here:** `GOAL_AGENT.md`, `_tools/goal_agent.py`, `_tools/test_goal_agent.py`, `_tools/spec_factcheck.py`, `_tools/spec_lint.py`.

## 7. Sandboxed refiner with guard and gate

- **Problem:** a fixer agent editing the live product regresses what the owner already picked.
- **How it works:** the refiner works on a sandbox copy; a **guard** script restores what must not change (motion, picked items' size and place, layout); the test suite runs on the copy against a baseline taken before any edit; a failing turn is undone; the loop ends with a patch for the owner to apply (R4 §1 #7-9). Layout rows go to a role that may restyle but never move (R4 §1 #10).
- **Needs:** copyable workspace, a baseline run, a guard with a "locked items" list, a patch step.
- **Cost / when not worth it:** refiner cost 51k-256k per call (R4 §1). Not needed when the generator writes new files that nothing else depends on.
- **Failure modes:** the gate undid a good turn on a flaky test (fix planned: re-run a new failure alone once, R4 §1 #17). A scope-limited refiner can't fix rows outside its scope (R4 §1 #11).
- **Origin here:** `STYLE_LOOP.md`, `_tools/style_loop.py`, L43.

## 8. Cheap script runner

- **Problem:** test, build and render logs flood the strong-model context.
- **How it works:** every deterministic script prints a short summary. A cheap-tier runner agent runs it exactly as asked, one call at a time, retries only a crash or timeout, and replies with counts and first error lines. It changes no file and never diagnoses. Only the main session dispatches it. A hook refuses those scripts in any other shell (R4 §4; L21).
- **Needs:** summary-printing scripts, the runner definition (cheap tier, no Write), the shell-guard rule.
- **Cost / when not worth it:** before, USD ~1.50 per run (1.16-9.06M tokens); after, ~88k per run, 122 runs for USD 0.44 (R4 §4). Not worth it when scripts print little and run in seconds: run them directly.
- **Failure modes:** bypassed while the rule lived only in memory (L21, 974k tokens); speed flags forgotten in briefs (L17, 4-5 repeats).
- **Tried:** the QA agent running its own suites, replaced by the runner, because long log reading took 21% of a day's plan (team.md).
- **Origin here:** `.claude/agents/script-runner.md`, `_tools/godot_run.py`, `_tools/guard_shell.py` rule 7.

## 9. Session handoff, memory and consolidation

- **Problem:** each fresh session starts blind; memory notes pile up and go stale.
- **How it works:** three layers.
  - **Handoff** (`_meta/memory/session-handoff.md`): current state only, "replace, don't append": newest state, NEXT list, Still open. Rewritten first when a job ends (R1#36).
  - **Memory files**: one fact per file with frontmatter (`user`, `feedback`, `project`, `reference`), a one-line pointer in an index loaded every session. Feedback memories carry **Why** and **How to apply**.
  - **Consolidation** (`dream` skill): a sync check, three cheap readers (decisions, commits, memory) write findings, the main session proposes Add/Change/Prune rows, applies only the ones the owner approves (R5 skills #1).
- **Needs:** memory directory, index file, handoff file, the consolidation skill, `links.py`.
- **Cost / when not worth it:** handoff costs one edit per job. Consolidation is worth it weekly, not daily.
- **Failure modes:** a handoff written from memory claimed a fix that never happened (L18); a memory-only rule is not followed (cluster 6). Handoff grows into a log unless "replace, don't append" is enforced (the current file has eight dated sections: inferred from `session-handoff.md`, single source → see 06-gaps).
- **Origin here:** `_meta/memory/`, `.claude/skills/dream/`, AGENTS.md session flow.

## 10. One job per session and the context guard

- **Problem:** long sessions re-read their whole context every call; the main session was ~83% of logged tokens (R4 §6).
- **How it works:** a `/next` skill runs the status script, reads the handoff's NEXT and Still open, and offers the top 2-3 jobs (with owners) in the question tool; nothing starts until the owner picks (R5 skills #4). A hook warns once at 50% and 75% of the context window: finish the step, rewrite the handoff, tell the owner to clear (R5 H6-H7). The main session waits on background notices, never polls (R1#35).
- **Needs:** status script, next skill, context-guard hook (window size per model).
- **Cost / when not worth it:** cheap. Fails for a job that truly needs one long thread (a hard debug); then raise the threshold for that job.
- **Failure modes:** L55 (below).
- **Tried:** an operator agent (a cheaper model as the main session, routing and waiting), replaced by this flow, because it stopped at the first real task in 3 of 3 sessions and each handoff became a session switch; cost came from session length, not model (L55). Milestone-length sessions, replaced by job-length ones (cost-rules rule 9 → AGENTS.md).
- **Origin here:** AGENTS.md "Session flow", `.claude/skills/next/`, `_tools/context_guard.py`, `operator/` (history).

## 11. End-of-day audit and commit

- **Problem:** docs drift from the day's changes; decisions made in chat are lost; nothing is committed.
- **How it works:** triggered only by an exact phrase (L8). Mechanical steps are one script (`prep`: machine setup check, export the session transcript, regenerate docs, next decision ID; `checks`: page rebuild, consistency, tests, index, links, staged-path guard). Judgement steps stay in the skill: log the day's decisions, run a read-only **doc auditor** on the staged diff (it lists each doc statement the diff made untrue, citing the line), fix plain corrections, list decisions for the owner, add learnings records for the day's fixes, commit; tag and push only on the owner's yes (R5 skills #2; R1#139-140).
- **Needs:** end-of-day script and skill, export script, doc-auditor agent (mid tier, read-only), decision page builder.
- **Cost / when not worth it:** doc audit ~490k tokens (R6#42). For a quiet day with no doc changes, run only `checks` and commit.
- **Failure modes:** gate off on a second machine because the hooks path is local config (L60); audit checked truth but not completeness (L46).
- **Origin here:** `.claude/skills/end-of-day/`, `_tools/end_of_day.py`, `_tools/doc_audit.py`, `.claude/agents/doc-auditor.md`.

## 12. Learnings shelf

- **Problem:** the same break recurs because its lesson lives in someone's head or a chat log.
- **How it works:** one file per break, `L<nn>-<slug>.md`, from a template: frontmatter `cause` (one of eight groups), `noticed` (owner, check, main session, unknown), `prevention` (`code`, `rule`, `open`), `status` naming the check; body: What broke, How noticed, Cause, How fixed, Prevention (raw/3 Format). A generated `_index.md`, one line each. Read the index, then only matching records, before changing a loop (P24). Prevention stays `open` until a check lands (P21).
- **Needs:** template, `index.py`, the end-of-day step that writes records. Any tier.
- **Cost / when not worth it:** minutes per record. Always worth it once agents run loops.
- **Failure modes:** records without a check stay open indefinitely (9 of 67).
- **Tried:** one learnings file, replaced by one record per break, because a single file grew too long to read selectively and couldn't be filtered by frontmatter (R7 superseded table; reason inferred from the shelf's "never the whole shelf" rule).
- **Origin here:** `_meta/learnings/`, `_templates/learning.md`.

## 13. Vote page for human choices

- **Problem:** the owner can't decide a visual or sensory choice from a text description; separate pages scatter.
- **How it works:** every choice with 2+ acceptable answers (layout, colour, a number that changes a look, an asset, a sound) becomes a new section on **one** page, built by a script: at most 9 options, 3 columns, yes / maybe / no plus a note per option, earlier rounds collapsed (R2#12-15). Repeated renders are scripted; an agent is called only for a new screen or state (R2#19). Geometry gets 3+ lettered variants with sliders, and the pick is restated before applying (R2#23). No vote for what the owner will try hands-on anyway (R2#16).
- **Needs:** page builder script (safe IDs, one ID per card: L7, L20), a render script, the hook rule refusing any other vote page.
- **Cost / when not worth it:** a render pass per round. Not worth it for short text choices; the question tool with previews is enough. Longer passages (two chapter openings) do go on the page (kit test, §28).
- **Failure modes:** cards bound to the wrong option (L7), votes silently lost on IDs with spaces (L20), images too big (R2#13), stale local copy overwriting the owner's live edits (L27).
- **Tried:** a separate page per comparison, replaced by one page with sections, because two pages opened as separate tabs (ab-comparison-page).
- **Origin here:** `_tools/compare_page.py`, memories ab-comparison-page, variant-shots, scripted-shots.

## 14. Usage logging and the budget guard

- **Problem:** agents hit a hard usage limit mid-run; nobody knows which work costs what.
- **How it works:** hooks write one row per agent run and one per main session to a CSV: two token measures (total processed, final context; compare only within one), turns, duration, plan usage before and after (R6#1-3). A calibration converts plan-% to tokens (tokens per 1% = tokens used / % change; daily budget = 1/7 of the weekly limit; ±30%) (R6#6-9). A pre-launch hook denies a new agent when its average logged cost would push the short window past 95%, or the week is at 95%, or a heavy agent would put the week 10 points ahead of pace; it warns at 65%; the owner can override (R5 H2). Every run is tagged with the process phase it ran under, so a process change shows in the averages (R6#5).
- **Needs:** run-log library, two logging hooks, status-line reading of plan usage, the guard hook, a summary page.
- **Cost / when not worth it:** free at run time. Calibrate on large batches; whole-percent readings are coarse (R6#9).
- **Failure modes:** L3 (limit hit), the short window not the weekly total was binding (R6#10), stale budget figures beside current ones (06-gaps).
- **Tried:** a flat block at 80%/90%, replaced the same day by per-agent average cost and week pace, because the flat block stopped cheap agents as well as heavy ones (R7, commit c9a3667; reason inferred from the replacement's design). A markdown run table, replaced by a CSV with main-session usage, because the main session was the largest cost and wasn't logged (R7 d42874d).
- **Origin here:** `_tools/runlog.py`, `log_subagent.py`, `log_session.py`, `budget_guard.py`, `_meta/agent-runs.md`.

## 15. Hooks that enforce rules

- **Problem:** rules in memory or briefs are followed until they aren't (cluster 6).
- **How it works:** a pre-tool hook on shell, write and page tools refuses known-bad actions and **names the right way** in its refusal: inline interpreter code, in-place or whole-file rewrites, a leading `cd`, writes outside the workspace, a second vote page, edits to files a live run reads, scripts outside the runner's shell, recursive deletes through links (R5 H3; L45). Other hooks: budget guard, run logging, context guard, status line. Each rule enters after a correction repeats (P20).
- **Needs:** a hook script with numbered rules and a test per rule; settings wiring.
- **Cost / when not worth it:** ~10 s timeout per call, near zero tokens. A hook for a rule that was broken once is premature.
- **Failure modes:** an env-var prefix forced a wildcard allow rule (L36: use flags); a blocked render left an agent blind (R4 §3 #25).
- **Origin here:** `.claude/settings.json`, `_tools/guard_shell.py`.

## 16. Plan in one session, build in a fresh one

- **Problem:** building tooling in the same session that designed it carries a full context and its assumptions.
- **How it works:** a planner skill turns an agreed goal into one plan file in the drafts folder: goal and done, read-first list (including the learnings index), tasks cut by file, checkpoints, how it runs, proof by breaking changes, progress. No code while planning; a fresh subagent checks the plan; a fresh session builds it (R5 skills #5). Product features follow the spec route instead (R1#127).
- **Needs:** planner skill, drafts folder convention.
- **Cost / when not worth it:** one extra session. Skip for a change under ~1 hour.
- **Failure modes:** a plan named a CLI flag it never checked against the tool's help; the flag was ignored and a step hung (L58).
- **Origin here:** `.claude/skills/planner/`, `_meta/drafts/<version>/`.

## 17. Hiring agent

- **Problem:** new roles written by hand vary in format and miss roster and route rows.
- **How it works:** a cheap-tier agent copies the agent template, picks the smallest fitting model by the roster's reasoning, gives only the needed tools, adds the roster and route rows, runs the link check, and stops if an existing agent covers the gap. The owner reviews the diff (R5 agents #7).
- **Needs:** agent template, roster, route table, link check.
- **Cost / when not worth it:** ~280k per hire (R6#42). By hand is fine for the first three roles.
- **Origin here:** `.claude/agents/hiring-manager.md`.

## 18. Sourced research brief

- **Problem:** agents state facts from memory; writers overclaim.
- **How it works:** one row per claim: claim, verbatim quote, URL, source kind, date checked. A claim with no quote in a fetched page is unsupported. Narrow each claim to its quote. Primary sources first; encyclopedias only to find a primary. Budget: 6 searches, 12 fetches per brief; overflow goes to a new brief. A list of what couldn't be sourced. The owner spot-checks one quote per brief; a draft can't be approved until every brief it cites is (R1#74, #77-83).
- **Needs:** research template, researcher (mid tier: L-row R1#169), quote cache for the critic.
- **Cost / when not worth it:** ~195k per brief (R6#42). Skip for fiction. Sources the agent can't open (print, paywalled) need an owner-saved excerpt cited by file and page (kit test, §28).
- **Tried:** the researcher on the cheap tier, reverted to mid tier because it marked eight claims "all supported" against its own notes and cost more (R1#169, R6#23).
- **Origin here:** `research/CONTEXT.md`, `_templates/research-brief.md`.

## 19. Decision log and decision page

- **Problem:** decisions made in chat vanish; the owner can't see what's still theirs to decide.
- **How it works:** one `decisions.md` per session: `### D<n> · date · Topic · Title` with Decided, Why, Rejected, Files bullets and a Still open list. IDs follow decision time (L6). A script builds one filterable HTML page from all logs, with a "Still yours to decide" pane (R1#141-143). A digest script prints the owner's messages and answers so decisions can be logged after the fact (R1#146).
- **Needs:** template, page builder, digest script, end-of-day step.
- **Failure modes:** IDs out of order across midnight (L6); 93 of 148 sessions have no log (06-gaps).
- **Origin here:** `_templates/decisions.md`, `_tools/decision_page.py`, `_tools/session_digest.py`.

## 20. Fail-first tests and planted faults

- **Problem:** green tests that never tested anything.
- **How it works:** a bug's test must fail on the current version first (P9). Mutation runs apply named faults to a copy and expect named tests to fail; a "catch" by a test that was already red is BROKEN; each mutation runs only its expected tests (R5 scripts #28; L4). A registry check fails a test that isn't wired to run (L59).
- **Needs:** mutation list, runner with "only" mode, registry check in pre-commit.
- **Cost / when not worth it:** an hour per run before narrowing, 36 s after (L4). Worth it once agents write tests.
- **Failure modes:** a search string matching 0 times tested nothing (L15); one-order tests passed old behaviour (L16).
- **Origin here:** `_tools/mutate.py`, `_tools/test_registry.py`.

## 21. Named contract between two builders

- **Problem:** two agents building halves of one thing disagree on names.
- **How it works:** the names they share are written first, in the spec, as a short handoff; a script checks every lookup resolves and every emitted event has a listener, without running the product (R1#108; L52).
- **Origin here:** `_tools/contract_check.py`, `game/CONTEXT.md` Process 5.

## 22. Checkpoint commits

- **Problem:** work in progress lives only in the working tree when a run stops.
- **How it works:** a script commits WIP with the last test counts in the message; refuses on a detached head or during a live run; never pushes (R1#136; L1).
- **Tried:** checkpoints on per-milestone branches, replaced by checkpoints on main, because branches and their worktrees hid red state and made the workspace hard to navigate (L2, one-folder-rule).
- **When not to:** if pushing `main` deploys, checkpoint to one long-lived work branch instead (kit test, §28).
- **Origin here:** `_tools/checkpoint.py`.

## 23. Live view

- **Problem:** silent headless runs look hung (L5).
- **How it works:** every agent step, suite, check and commit appends to a local log; a terminal follower, the status line and a side pane show it (R5 scripts #48-50).
- **Origin here:** `_tools/live.py`, `watch.py`, `live-pane/`.

## 24. Model review and rework tally

- **Problem:** model tiers chosen once and never checked.
- **How it works:** every bug counts against the agent that made it, whoever fixed it. Review a model after 5 runs; switch when 2 of 5 (or 2 of the first 3) needed rework; switch at once when a mistake gets past every agent and the owner catches it. Switch down only where a stronger check follows; never switch a critic down (R1#14-19).
- **Origin here:** `_meta/team.md` "Model reviews", "Rework tally".

## 25. Generated docs and the consistency gate

- **Problem:** the owner doesn't want to check docs by hand (R2#58).
- **How it works:** doc sections between `<!-- generated -->` markers are rewritten from code and config; a pre-commit gate fails when a generated section, a roster model, or a top-level map is out of date (R5 scripts #3-4; L46).
- **Origin here:** `_tools/sync_docs.py`, `_tools/consistency.py`, `.githooks/pre-commit`.

## 26. Placeholder, log, confirm later

- **Problem:** automated runs stop on small numbers the owner would settle in seconds by trying the result.
- **How it works:** take a value close to the approved design, mark it a placeholder in the config and the run board, list it for the next hands-on review; the owner confirms or changes it then (P5). Every tunable number lives in config, adjustable live (dev-mode-and-pacing; for non-software projects read "in one settings table").
- **Origin here:** memory placeholder-visuals-0-3, decisions 2026-11-22-85235484.

## 27. Two-machine sync (optional)

Only if you work from more than one machine (owner's call, 2026-12-02).
- **How it works:** memory and decision logs live in the repo and travel through git; transcripts stay local (privacy, size). Each machine points the assistant's memory setting at the repo folder. A sync check refuses consolidation on a machine behind origin. End-of-day checks per-machine settings (hooks path, tool paths) (R2#68-69; L37, L60).
- **Failure modes:** L37, L38, L60 (cluster 7).

---

## 28. Test: two projects, first week

Two made-up projects taken through the starter kit's first week (2026-12-02, by reasoning, not by running them). Verdicts: **as is** (used unchanged), **change** (used after a change, now in the kit), **n/a** (doesn't apply this week).

### Project A: a non-fiction book

One author, a 70k-word popular-science book, agents for research, drafting and checking. Source of truth: `SPEC.md` = the book plan (thesis, audience, chapter outline, style rules). Artefacts: chapter files.

| Day | What happens | Kit parts used |
|---|---|---|
| 1 | Copy kit; fill slots architect ("structure editor"), researcher, maker ("drafter"), critic ("line editor"), verifier ("fact checker"); write `GUIDE.md` with measured rules (section length, banned words, every fact sentence cited) and judged rules (voice, argument, pacing) | AGENTS.md, team.md, shelf template, agent template |
| 2 | Architect proposes 3 outlines; owner picks B with changes; applied to `SPEC.md` | propose → decide → apply (§3) |
| 3 | Researcher writes briefs for chapter 1's 14 claims; 4 come from a print book the agent can't open | research brief (§18) **change**: owner-supplied excerpts |
| 4 | Generate-critique-revise on chapter 1, section by section; prose check script first, critic second; verifier checks each fact line against the briefs | §4, §5, verifier **change** |
| 5 | Two candidate openings go side by side on the vote page; owner reads the chapter as a PDF (hands-on review); end of day: decisions, learnings, commit | §13 **change** (text passages), §11, `md_to_pdf.py` |

| Kit part | Verdict | Note |
|---|---|---|
| One rule, propose/decide/apply, handoff, one job per session, end of day, learnings, decision log | as is | |
| Researcher, quote-per-claim, "no fact from memory" | as is | the most valuable part for a book |
| Research brief | **change** | print and paywalled sources: owner saves an excerpt file; the brief cites file and page (template updated) |
| Measure before judge | **change** | needs a prose check script (word counts, banned words, citation on every fact sentence); listed in tools.md |
| Tester | **change** | became **verifier**: tests for software, fact checks for writing (AGENTS.md, team.md) |
| Fail-first, mutation | **change** in form | "planted faults" = planted false facts in fixture drafts for the verifier and critic (team.md) |
| Vote page | **change** | holds text passages too long for a question preview (tools.md) |
| Goal agent, sandboxed refiner, contract check, script runner, test registry | n/a week 1 | the goal agent may fit later (goals = sections; evidence = drafted + PASS + every claim briefed) |
| Modeller, compliance | n/a week 1 | compliance enters with quoted material, images and living people (permissions, defamation) |
| Budget guard, context guard | as is, Tier 2 | |

### Project B: a small SaaS app

One developer, a booking app for small studios (web front end, API, database, payments through a provider). `SPEC.md` = product requirements and data model. Artefacts: code.

| Day | What happens | Kit parts used |
|---|---|---|
| 1 | Copy kit; slots architect, maker split into front-end and back-end builders, verifier (tests), runner, compliance; Tier 1 tools incl. the shell guard with the secrets rule | AGENTS.md, team.md, tools.md **change** (secrets) |
| 2 | Architect proposes the data model and auth with an impact table; compliance reviews personal data and payments before anything collects them | §3, compliance slot |
| 3 | API schema written first as the contract between the two builders; verifier writes tests from the spec in parallel | §21 contract, §20 fail-first, P10 |
| 4 | Goal agent builds the first feature (book a slot) goal by goal; runner runs suites; checkpoints | §6, §8, §22 **change** (main deploys) |
| 5 | Two layouts as screenshots on the vote page; owner clicks through a preview deploy (hands-on review); a deploy to production is an outward action: asked, not assumed | §13, P29 **change** |

| Kit part | Verdict | Note |
|---|---|---|
| One rule, propose/decide/apply, roster, runner, goal agent, fail-first, contract check, checkpoint, learnings, handoff, budget guard | as is | closest fit: the original project was also software |
| Outward actions | **change** | list widened: deploy, migrations on shared data, sending to real people, spending money (AGENTS.md) |
| Secrets | **change** | no rule existed (the game had no credentials): session-flow line, team rule 11, guard rule 5 |
| One folder on main, checkpoint commits | **change** | if pushing `main` deploys, checkpoints go to one long-lived work branch (tools.md) |
| "No fact from memory" | as is, reworded | applies to library and API behaviour: cite the docs page or the installed version's source |
| Measure before judge | as is | measured rules = linters, type checks, bundle size, accessibility checks; critic = code review on what those can't measure |
| Hands-on review | as is | owner clicks through a preview deploy; real users later need user testing (06-gaps §4) |
| Researcher | n/a mostly | for API and legal facts only |
| Modeller | n/a week 1 | pricing tiers later |

### What both showed

- The process core (one rule, proposals, stops, handoff, learnings, cost logging, guards after repeats) carried over with no change in either project.
- The domain shows up in three places only: the **measured rules** script, the **verifier**'s form, and the **outward actions** list. The kit now names all three as slots.
- Neither project needed the goal agent, refiner or mutation tooling in week 1; they are Tier 3 for a reason.
- The SaaS app exposed two rules the game never needed (secrets, deploy-on-main). A future domain will expose others; 06-gaps §6 lists them.
