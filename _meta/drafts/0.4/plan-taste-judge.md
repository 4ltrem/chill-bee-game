---
author: orchestrator
type: plan
status: done
description: Taste judge (Tess) - an agent plus taste_judge.py that goal_agent.py and style_loop.py consult at a design stop; decides level-1 reversible calls per TASTE.md, logs each to a calibration CSV, adds a "taste pick" Design Votes section, reports per-domain hit rates
---

# Plan: taste judge

## Goal and done

As the designer, I want unattended goal and style runs to settle the small, reversible design calls the way I would. Each call should be logged and put on Design Votes for me to confirm or reverse, so overnight runs stop less and the profile earns level 2 one domain at a time. (Designer answers of 12/13: level 1 first, then 2 once proven; TASTE.md plus a judge; calibrate on my picks; every domain; decide and add a vote section; 20 calls at 85%.)

Acceptance criteria:

1. `.claude/agents/taste-judge.md` (Tess, Sonnet, Read/Grep/Glob only) reads TASTE.md and the rows it is given. It replies with one table row per input row: `| # | DECIDE or ESCALATE | pick | rules | domain | why |`. `domain` is one of `visual`, `ui`, `feel`, `text`. Every DECIDE cites at least one TASTE.md rule id (P1, U3, TB2...). The roster in `_meta/team.md` lists Tess.
2. `taste_judge.py judge` parses that reply. The **code** turns a DECIDE into ESCALATE when any of these holds: no rule id is cited; a cited id is not in TASTE.md; the row's domain is above its level in TASTE.md's `## Domain levels` table; or the row matches the never/level-1-blocked patterns (palette token, rule change, spec approval, GDD, itch, name, audio pick, economy number, a spec `**Stop:**`). The agent's word alone can never decide one of these.
3. Every judged row (DECIDE and ESCALATE) is appended to `_meta/taste-calibration.csv` with the columns of TASTE.md § Calibration plus `id` (`taste-<n>`) and `voted` (empty).
4. `taste_judge.py votes` adds one Design Votes section per unvoted DECIDE row through compare_page's `add_sections`. The section has one card per option, ids `taste-<n>-<letter>`. The pick carries the pill "taste pick" and its rules. A shot shows when the row names one; otherwise the card is text-only. It is idempotent: a row already put on the page is skipped.
5. `taste_judge.py calibrate` reads the vote mirror files `game/reports/votes/design-votes-db/votes/taste-<n>-*.json` and fills `designer_pick` (the card voted `yes`) and `match`. It prints each domain's live calls, hit rate and `eligible for level 2` (at least 20 calls and 85% or more). Backtest rows are counted apart and never count toward promotion.
6. `goal_agent.py --taste` sends the `visual numbers` and `designer questions` STOP rows to the judge before stopping. The `assumptions` STOP is left as it is: those rows are factual claims, not taste (L52).
   - If every row is DECIDE, the run does not stop. Fix-round rows go on to the next fix round with `Taste pick (rules ...): ...` lines, which `earlier_answers()` also passes on through a second regex `^Taste pick \(rules [^)]+\): (.+)$`, labelled as taste picks and not as the designer's.
   - A pick must quote an option the row lists, or a concrete value. Otherwise the row ESCALATEs.
   - Any ESCALATE row stops as today, with the judge's table on the board.
   - A `changed` row can only be kept by DECIDE. Undo is always ESCALATE.
   - Without `--taste`, behaviour is byte-identical to today.
   - The run's final board lists every taste pick under `## Taste picks (confirm on Design Votes)`.
7. `style_loop.py --taste`: `choose()` sends rows with options to the judge, which may pick any listed letter. An ESCALATE falls back to option A, today's rule (designer 11/20). Some rows are never judged and always get A: rows with no option A (they stay true stops), any V3 row, and rows naming "accent", "token" or "rule" (a new token is on the never list). Every pick is logged. Each held row gets a calibration id `taste-<n>` from `log()` when it is judged.
8. `taste_judge.py backtest` replays N past designer stops that have known answers from a fixture file and logs them with `run=backtest`. This is the first real use.

Out of scope: running a live goal or style loop (the A6 grader's two style-loop steps come first, MILESTONES.md Open). Any level-2 promotion (the designer's yes only). Spec `**Stop:**` detection itself (L57, open): this plan only makes sure the judge never decides one.

## Read first

| File | Lines | Why |
|---|---|---|
| `TASTE.md` | all | the rules, levels, never list and calibration columns the judge enforces |
| `_tools/goal_agent.py` | 191-230 (DESIGNER_ROW, assumption_rows, VISUAL_ROW) | how stop rows are found |
| `_tools/goal_agent.py` | 2090-2128 | the votes and asks STOP block to wrap; `keep_placeholders` (1800) is the pattern for an append-only run file |
| `_tools/goal_agent.py` | 2166-2176 | the assumptions STOP |
| `_tools/goal_agent.py` | 2328-2334 `earlier_answers()` | where taste picks join the answers passed to later rounds |
| `_tools/goal_agent.py` | 1373-1395 `run_agent`, `agent_once_more` | the agent call to reuse (retry, Transient pause); tests swap `ga.run_agent` (test_goal_agent.py:264, 278) |
| `_tools/generate.py` | 133-160 `run_agent`, 220 `waiting` | the headless call and the board helpers; `g.NAMES` needs Tess |
| `_tools/style_loop.py` | 23-32 (docstring), 358-384 `choose()`, 490-515 | the loop's own picks; the judge goes in here |
| `_tools/test_generate.py` | 1309-1330, 1556 | the style_loop fake harness and the `choose()` test to copy |
| `_tools/compare_page.py` | 425-438 `vote_card`, 440-477 `add_sections`, 479-492 `cmd_add` | section and card builders; a text-only card needs `shot=None` handling |
| `_tools/votes_server.py` | docstring | where votes land (`<id>.json`, `:` stored as `%3A`); the vote file holds `vote` yes/maybe/no and `note` |
| `.claude/agents/style-critic.md`, `_templates/agent.md` | all | the critic shape Tess copies (read-only, verdict table) |
| `_meta/team.md` | 13-28, 51-75 | roster row format and the calibration table (Vera's row 73 is the model) |
| `_meta/learnings/` L42, L49, L57, L75 | all | L42: only a visual value is a vote; L49: a tag in backticks is not a stop; L57: spec Stop: sentences are not read; L75: approval is the designer's own words only |

## Tasks

### CP1: the judge alone (parallel: 1a and 1b own different files)

- **1a. Tess** (Martin, `hiring-manager`). Files: `.claude/agents/taste-judge.md`, `_meta/team.md` (roster row: Sonnet, with the reason "taste calls are subtle and a miss lands in the build; Haiku not chosen", plus a calibration-table row: `taste_judge.py backtest`, then the designer's votes). Also `AGENTS.md`: the route row "a design stop in an unattended run → Tess (`.claude/agents/taste-judge.md`) via `--taste`, stop at an ESCALATE". `consistency.py` `check_roster` needs that route in this same checkpoint, so it moves out of CP3. Copy `style-critic.md`'s shape. The prompt must say: read TASTE.md first; GDD, STYLE_GUIDE and UI_DESIGN win over it; ESCALATE when unsure; never invent a rule id; one row per input row. Pitfall: no Write tool (Vera's pattern). Proof: `python -I _tools/links.py` passes and `python -I _tools/consistency.py` passes.
- **1b. `taste_judge.py` core + tests** (general-purpose). Files: `_tools/taste_judge.py` (new), `_tools/test_taste_judge.py` (new), `TASTE.md` (add a `## Domain levels` table: visual 1, ui 1, feel 1, text 1, parsed by the script, and nothing else changed), `_tools/generate.py` (only the `NAMES` entry for `taste-judge` → Tess).
  - `judge(rows, context, run, call=None) -> list[dict]`. `call` defaults to `generate.run_agent("taste-judge", prompt, tools="Read,Grep,Glob")` (the default tools would be WebFetch,WebSearch), so tests inject a fake. The guard docstring states that economy numbers and spec `**Stop:**` sentences can't be detected by text, and that a false ESCALATE is the safe failure.
  - `parse_verdict()`. `guard()` holds the AC2 rules, using rule ids parsed from TASTE.md headings and bullets (`**P1`, `TB2`...).
  - `log()`: CSV append with the header created on first write.
  - CLI `judge --rows FILE --run NAME`.
  - Tests with a fake agent cover: DECIDE kept; no rule → ESCALATE; unknown rule → ESCALATE; domain level 0 → ESCALATE; each never pattern → ESCALATE; a malformed reply → all ESCALATE; CSV columns and ids.
  - Pitfall: no inline Python ([[no-inline-python]]); CSV via the `csv` module.
  - Proof: `python -I _tools/py_tests.py --only test_taste_judge` passes.

### CP2: wiring (parallel: 2a, 2b and 2c own different files; waits on CP1 for `judge()`)

- **2a. goal_agent** (general-purpose). Files: `_tools/goal_agent.py`, `_tools/test_goal_agent.py`. Add `ap.add_argument("--taste")` (near :2575) and pass `taste=a.taste` into `step()` (def :1879, called :2717). Add a `TASTE = "taste-judge"` constant beside `CRITIC` and extend the `Read,Grep,Glob` test at :1375 to it, because Tess must never get Bash/Write/Edit. Call `judge(..., call=lambda p: agent_once_more(TASTE, p, board))` so a network error pauses the run. Wrap the two STOPs per AC6 in one named helper, `taste_settles(rows, ...) -> bool`, which is the proof's break point. Import `taste_judge` only inside that helper; add the taste-picks section of the final board. Pitfalls: a judge network error goes through `agent_once_more` (a pause, not a failure); the `placeholders` path runs **before** the judge (placeholder rows never reach it); never write `Designer's answer:` for a taste pick (L75). Tests:
  - all DECIDE → no `waiting-designer`, and the next round's brief carries the taste line;
  - one ESCALATE → stop with the judge table;
  - a `changed` row judged "undo" → stop;
  - without `--taste` the old fixture boards are unchanged, and a judge that raises if called is never called, with no CSV written;
  - an assumptions STOP still stops with `--taste` on.

  Proof: `python -I _tools/py_tests.py --only test_goal_agent` passes.
- **2b. style_loop** (general-purpose). Files: `_tools/style_loop.py`, `_tools/test_generate.py` (only the style_loop class). Add a `--taste` flag to argparse (:398+) and pass it to `choose(held, judge=None)` per AC7. Tess is called via `generate.run_agent` with `tools="Read,Grep,Glob"` and needs `generate.py:69` `NAMES` (task 1b adds it). The ids come from `taste_judge.log()`. The Design Votes sections are made by `taste_judge.py votes` (2c), not by style_loop; the docstring lines 23-32 get one sentence. Tests: the judge picks B → Bob gets B; ESCALATE → A; no option A → stop and the judge is never called. Proof: `python -I _tools/py_tests.py --only test_generate` passes.
- **2c. votes, calibrate, backtest** (general-purpose). Files: `_tools/taste_judge.py` (new subcommands only), `_tools/test_taste_judge.py`, `_tools/compare_page.py` (`vote_card` accepts `shot=None` → a text card; today it calls `os.path.basename(shot)` and `shot_src(shot)` and crashes on None), `_tools/test_compare_page.py` (a standalone script, not unittest: check that `py_tests.py --only test_compare_page` runs it). 2c owns `taste_judge.py` and its test only after CP1 is committed (sequential, not shared). The task creates `_tools/fixtures/taste/` and gives each fixture row a verified `file:line` cite; `_tools/test_compare_page.py`, and a new `_tools/fixtures/taste/backtest.json`. The fixture holds 6 past stops with the designer's answers, taken from the boards and decisions with their cites:
  - 0.3.6 T3.1 (option B, handoff 12/12);
  - D303 Habitat bar;
  - D165 frames bigger;
  - the `sfx-truck-start-D` "too intense" (an audio pick → must ESCALATE);
  - `V:truck-flames/round-3`;
  - the Spin icon moving down (`2026-11-09-4ccf1614:36`).

  Implement AC4, AC5 and AC8. Pitfalls: vote ids must be safe (L20: `vote_card` already strips; keep ids `taste-<n>-<letter>`); duplicate ids are refused by `cmd_add`; L7. Tests: idempotent `votes`; `calibrate` on fake vote files (yes / no / none); backtest rows excluded from promotion. Proof: `python -I _tools/py_tests.py --only test_taste_judge,test_compare_page` passes.

### CP3: docs (one task, a cheap general-purpose subagent with model haiku)

- Files:
  - `_tools/CONTEXT.md`: a `taste_judge.py` row; `--taste` added to the goal_agent and style_loop rows.
  - `GOAL_AGENT.md`: one paragraph on `--taste`.
  - `STYLE_LOOP.md`: one sentence.
  - `TASTE.md § Open`: replace the plan line with the built state.
- Proof: `python -I _tools/links.py` passes and `python -I _tools/consistency.py` passes.

## Checkpoints

| CP | Check | Expected |
|---|---|---|
| 1 | `python -I _tools/py_tests.py --only test_taste_judge`, `links.py`, `consistency.py` | all pass |
| 2 | `python -I _tools/py_tests.py` (every tooling test) | all pass, no new skips |
| 3 | `links.py`, `consistency.py`, then the Proof section | all pass; every break caught |

## How to run it

- The lead (main session) reads this whole plan and writes no code.
- At each checkpoint, launch the parallel tasks as subagents in one message. Each brief names its task, its files only, [[edit-lines-only]], a reply of at most 150 words with the files changed and the command result, and no git.
- Only the lead runs the check, commits, and writes the result and evidence (file:line, commit) into **Progress**. Commits go on `main` through the pre-commit gate, never `--no-verify`, staged by path.
- Tooling tests run by path with `python -I`. No Godot run is needed (no Rex); nothing here touches `game/`.
- Anything unplanned goes into this plan before it is built. Something that broke gets an L-number record.
- If the context is half full after a checkpoint, write the next checkpoint into **Progress** and stop for a fresh session.
- After CP3 and the proof, the lead rewrites `_meta/memory/session-handoff.md` (NEXT, Still open), commits it, and tells the designer to `/clear`.
- Budget: CP2 can run 3 agents at once. Check `budget_guard.py --costs` first, and run 2a alone if the week is past 85%.

## Proof

| AC | Test | Breaking edit that must make it fail |
|---|---|---|
| 1 | `links.py` + the roster row check in `consistency.py` | delete Tess's roster row in `_meta/team.md` |
| 2 | `test_taste_judge` never-pattern and level tests | in `guard()`, return the agent's verdict unchanged |
| 3 | `test_taste_judge` CSV test | drop the `rules` column from the writer |
| 4 | `test_taste_judge` idempotent-votes test | remove the already-on-page skip |
| 5 | `test_taste_judge` calibrate/promotion test | count backtest rows toward promotion |
| 6 | `test_goal_agent` all-DECIDE and ESCALATE tests | make `taste_settles()` always return False |
| 6 | `test_goal_agent` L75 guard | write the taste line as `Designer's answer:` |
| 7 | `test_generate` style_loop judge test | ignore the judge's letter in `choose()` |
| 8 | the backtest run below | none (a real call) |

- Whole build: `python -I _tools/py_tests.py`, `links.py`, `consistency.py`.
- At the end, apply each breaking edit, confirm the failure, then revert it with the exact inverse Edit (never `git checkout`).
- Before each commit, read the actual diff, not the subagents' reports.
- Real entry point: `python -I _tools/taste_judge.py backtest _tools/fixtures/taste/backtest.json`. That is 6 Tess calls; log the cost in `agent-runs.csv` per [[usage-calibration]]. Expected: the audio row ESCALATEs, every DECIDE cites a rule, and the hit rate on the other 5 is printed.
- Then run `taste_judge.py votes` once and confirm the sections show on `http://127.0.0.1:8765/` (`votes_server.py`).
- Report the backtest hit rate to the designer. It is the profile's first evidence, not a promotion.

## Plan check

A fresh Sonnet reviewer checked the plan against the code on 12/13. All findings are applied above:
- The assumptions STOP is out of scope (factual, L52).
- Tess's tools are restricted in goal_agent (`TASTE` beside `CRITIC`, :1375) and in `judge()`.
- `--taste` is threaded through `step()` and both argparse blocks.
- `earlier_answers()` gets a second regex.
- `vote_card` crashes on `shot=None` and must be fixed.
- The AGENTS.md route moved to CP1 (`check_roster`).
- style_loop never judges V3, accent, token or rule rows.
- There is a no-`--taste` test where the judge raises if called.
- A pick must quote an option.
- 1b and 2c own their files one after the other.
- The proof's break point is `taste_settles()`.

## Progress

- **CP1 done (2026-12-13).** 1a: `.claude/agents/taste-judge.md`, `_meta/team.md` (roster, role line, calibration row), AGENTS.md route row. 1b: `_tools/taste_judge.py` (`judge`, `parse_verdict`, `guard`, `log`, `NEVER_PATTERNS`), `_tools/test_taste_judge.py` (13 tests), TASTE.md `## Domain levels` (line 22), `generate.py:69` NAMES. Unplanned, kept: the CSV has an extra `verdict` column (DECIDE/ESCALATE), which 2c's `votes` needs to tell DECIDE rows apart. Shelf: Tess names `_tools/CONTEXT.md`; CP3 adds her row there. Check: `py_tests --only test_taste_judge` 1/1 OK, `links.py` 0 broken, `consistency.py` agree.
- **CP2 done (2026-12-13).** 2a: `goal_agent.py` `taste_settles()` (:1827), `taste_section()` (:1863), `TASTE` + read-only tools (:78, :1377), `earlier_answers()` second regex, `--taste`; 7 tests in `test_goal_agent.py`; its break checks (always False: 3 fail; `Designer's answer:`: 2 fail) were run and reverted by the agent. 2b: `style_loop.py` `choose(held, judge)` (:387), `options()`, `letter_of()`, `NEVER_JUDGED`, `--taste` (:458); 4 tests in `test_generate.py`. 2c: `taste_judge.py` `votes`, `calibrate`, `backtest`; `compare_page.vote_card(shot=None)`; `test_compare_page.py` wrapped in unittest so `--only` finds it; fixture `_tools/fixtures/taste/backtest.json` (6 rows, cites per row). Unplanned, added by the lead after review: a `shot` CSV column (last), and the `changed`-row undo rule moved into `guard()` (goal_agent passes `"changed": True`, :1837) so the CSV never logs an undo as DECIDE. Note: `votes` skips `run=backtest` rows (their answers are known), so the proof's `votes` run adds 0 sections until a live run logs a DECIDE. Check: `py_tests.py` 13/13 files OK, no skips; `links.py` 0 broken; `consistency.py` agree.
- **CP3 done (2026-12-13), 15e3474** (Haiku): `_tools/CONTEXT.md` Taste row, GOAL_AGENT.md `--taste` paragraph, STYLE_LOOP.md sentence, TASTE.md § Open. `links.py`, `consistency.py` pass.
- **Proof (lead, 2026-12-13).** Every breaking edit caught, each reverted with its inverse Edit: AC1 roster row deleted → `consistency.py` "no roster row links taste-judge.md"; AC2 `guard()` returns unchanged → 8 fails; AC3 `rules` column dropped → `test_csv_columns_and_ids`; AC4 page skip removed → `test_votes_adds_decide_rows_once` errors; AC5 backtest counted live → 3 fails; AC6 `taste_settles()` False → 5 fails; L75 line as `Designer's answer:` → 2 fails; AC7 judge letter ignored → `test_taste_pick_b_goes_to_bob`. Whole build after: `py_tests.py` 13/13, `links.py` 0 broken, `consistency.py` agree.
- **Backtest (real, one Tess call, 5-hour 81% → 83%, week 27%):** `_meta/taste-calibration.csv` taste-1..6. 4 DECIDE of 6, all 4 match the designer (D303 C [TB2 U5], D165 B [TB1], truck-flames B [P5], Spin down B [U3 U1]); the audio row and 0.3.6 T3.1 (test scope, not taste) ESCALATE; 0 expected ESCALATE decided. In-sample: TASTE.md was mined from these same decisions, so 100% is an upper bound, not evidence for level 2. `votes` added 0 sections (backtest rows are skipped by design); `calibrate` prints ui 3/3, visual 1/1 backtest, 0 live.
- **Unplanned fix after the backtest:** the CLI path dropped Tess's usage, so this call is not in `agent-runs.csv` (only the % readings above). `default_call()` now logs via `generate.log_runs` (table "Style loop"), test `CliLogging`.
- **Status: done.** Not yet run live (`--taste` on a real goal or style run).

