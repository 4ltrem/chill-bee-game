---
author: designer
type: plan
status: approved
decided: 2026-11-04
decision: approved by the designer; A5 is due 2026-11-15, so M3 (target 11/14) stays after M2
description: Build milestones and version numbers for Chill Bee Game, fitted to the course deadlines (A7 2026-11-29, final game 2026-12-06), then the road to the GDD's first playable
---
# Milestones

**Stages** (agreed with the designer, 2026-11-04): prototype (tests one question, thrown away or folded in) → **vertical slice** (the GDD's First Playable: one full rough run) → **alpha** (every launch feature in, GDD milestone 2) → **beta** (content locked, fixing and optimising) → **1.0** (launch).

**Version numbers:** `0.<milestone>.<build>` until launch, set in Godot's `application/config/version`; the Android version code rises by one with every exported build. Each milestone has its own specs (`game/specs/<milestone>-<feature>.md`), not one growing spec. Quinn's report names the version it tested.

| | Version | What it delivers | Course deliverable | Target |
|---|---|---|---|---|
| M0 | Prototype 0 (r1–r3) | the manual loop proven: harvest, bottle, sell, one upgrade | Assignments 1–4 already done (GDD, reviews, crew, content pipeline) | **done** 2026-11-04 |
| M1 | **0.1.x** "Harvest" | spec r4 (zoom, two-piece hive and centrifuge, flying cells, piles), the play-test fixes, and a **web export to itch.io** ([4ltrem.itch.io/chill-bee-game](https://4ltrem.itch.io/chill-bee-game)) | the playable-link pipeline, early | 2026-11-09 |
| M2 | tooling | **A6 style guide agent**: a written style guide (colorbox palette, shapes, proportions, UI rules) and a Generator → Evaluator → Refiner loop over Bob's scenes and screenshots, alongside Clara's narrative loop | Assignment 6 | 2026-11-22 |
| M3 | tooling | **A5 goal-oriented coding agent**: reads the GDD and the specs, scans `game/`, lists the missing features, scores them (value, dependencies, cost), picks an order, and runs the build process of `game/CONTEXT.md` (steps, contract check, parallel start, visual checks, snapshot tests, checkpoint commits) with fresh agent contexts, its reasoning on a blackboard | Assignment 5 | 2026-11-14 |
| M4 | **0.2.x** "First automation" | built **by the M3 agent**: a few Tree A and B upgrades (Flight Endurance, Centrifuge Gearing, Heated Fork) and one automation step (the self-driving truck, GDD Phase 2). **0.2.1** (designer, 2026-11-09): the 0.2.0 play-test fixes only, no new UI look: Spin alone pans to the second stop, the fork returns into the Harvest icon, no jar flies after a departing truck, faster jar filling, all shop rows shown with no scrolling (a stopgap until 0.3.0's Shop sheet); uploaded to itch as the A7 link | A7 deliverable 1 (playable link) and 2 (pipeline source and engine integration) | 2026-11-18 |
| — | A7 | deliverable 2 also needs a screen-recorded pipeline run video; deliverable 3: a pipeline audit and cost analysis of more than 20 pages, from `_meta/agent-runs.md` (full brief under Open) | **Assignment 7** (10 points) | **2026-11-29, 11:59 PM ET** |
| M5 | **0.3.0** "Course build" | the **first UI design pass** (`UI_DESIGN.md`, `proposals/design/ui-screens.md`), only for screens of features already in the game: floating icons over the farm with no nav bar, the Harvest fork meter, Back top-right and the Tools icon in the zooms, a Shop sheet replacing the panel, the Journal icon and screen, the new Spin and Sell look; bottom slot A with B–D switchable in Dev mode for the play-test. Needs first: the proposal's decisions 2 (icon placement), 3 (when icons appear), 4 (Tools icon) and the skin. Also adversarial QA and a balance simulation (class 11), polish, a minimal first-time hint so a grader can play unaided, the final itch.io build | **Final project** | **2026-12-06** (designer 2026-12-02; was 2026-11-29). Order: 0.3.3 rest, 0.3.4 audio, 0.3.5 juice, C17 FPS by hand, final itch build + leftovers |
| M6 | 0.4–0.9 | after the course: grid expansion, the capstone and reset: the GDD's **vertical slice**; UI screens for features not yet built (Worlds, Royal Crystal, Store, Impact, Habitat & Refinery) arrive with their features. Placement of the rest of the GDD: Gerard's roadmap proposal (`proposals/design/roadmap.md`, requested 2026-11-09) | | no date |
| M7 | 0.10+ | alpha: Alpine Valley, Trees A–C, research, French, monetisation, backend, kid mode | | no date |

## Cost forecast (2026-11-23)

Measured from `_meta/agent-runs.csv` and the goal ledger (0.1.4: 95 goal-agent runs, 0.2: 80, 0.3: 71, 0.3.1: 41 so far). One goal-agent run ≈ 1.5M tokens all-in (1.1-2.2M; the main session is ~80% of logged tokens), ≈ 1/3 % of the weekly limit, ≈ 8 runs per hour of agent wall time. Sizes from Gerard's roadmap (`proposals/design/roadmap.md`, S ≈ 6, M ≈ 22, L ≈ 65 runs, re-layered by `build-from-start-r2.md` §2.8); each milestone adds a play-test fix build (~40 runs) and design-side work (~10-15). Ranges are ±30% or more. Page: https://claude.ai/artifact/Gw8WCWyiqYsedjkFtcEwZs

| Phase | Runs | Tokens | Weeks of full weekly limit | Agent wall |
|---|---|---|---|---|
| M5 course build, to 11/29 (0.3.1 tests, 0.3.2 fixes, A7, UI pass, QA/balance/polish) | ~108 | ~160M | ~0.4 | ~25 h |
| M6 vertical slice, 0.4-0.9 (0.4 build from start ~385, 0.5 automation ~125, 0.6 grid growth + habitat ~255, 0.7 research ~137, 0.8 capstone ~121, 0.9 reset ~165) | ~1,190 | ~1.8B | ~4.0 | ~150 h |
| M7 alpha and beta to 1.0 (0.10 Alpine ~142, 0.11 feel ~133, 0.12 Jelly ~47, 0.13 age gate/backend ~142, 0.14 Store/passes ~127, beta ~92) | ~680 | ~1.0B | ~2.3 | ~85 h |
| Post-launch (two biomes, Patron Pass, online leaderboards, live Impact Dashboard, BeeTech); Switch/desktop not counted | ~600 | ~0.9B | ~2.0 | ~75 h |
| Tooling backlog (Godot 4.7.2, test helpers, episodic memory, /goal wrapper, UI agent, sync) | ~74 | ~110M | ~0.25 | ~20 h |
| **Total** | **~2,650** | **~4B** | **~9** | **~350 h** |

The weekly limit sets the pace: at about three quarters of each week on builds, the vertical slice is ~5 calendar weeks. Held rows (roadmap §4) and outside gates (Connie, backend provider, conservation partners) hold the calendar regardless of budget.

## Open
- M1: spec `game/specs/0.1-harvest.md` approved and its GDD §2 changes applied (2026-11-04).
- Uploads (designer, 2026-11-05): a build goes to itch.io only when a new milestone number is reached (0.2.0, 0.3.0); builds within a milestone are played locally. Exception (designer, 2026-11-06): an assignment's demo build also goes on itch (0.1.4 = the A5 demo).
- M1: 0.1.0 uploaded to itch.io and playing in the browser (designer, 2026-11-04); 0.1.1 play-test fixes in progress (`game/specs/0.1.1-playtest-fixes.md`).
- M2: built 2026-11-05 on `milestone/m2` from `game/specs/m2-style-loop.md` and the approved `STYLE_GUIDE.md`; write-up `STYLE_LOOP.md` approved by the designer (2026-11-05). Each assignment is submitted as a demo link, resubmitted after every milestone.
- M2 and M3 each need a new agent or tool (Martin for a style critic; a `_tools/` planner for A5); scoped when started.
- Budget: M1 and M4 are the costliest (Patricia, Bob, Quinn); check `_meta/agent-runs.md` daily.
- Assignment 3 grader's next steps (designer, 2026-11-08), scheduled:
  - **M3:** a cap-stop summary in `_tools/generate.py`. When a run stops at the token cap, the blackboard summary and the console line list the last round's open FAIL rows, the owner of each (William or Ruth) and the exact command to re-run. It is small tooling in the same scripts that M3's goal agent uses.
  - **M4 (0.2.x):** one approved Bee Journal entry (EN/FR) exported to Godot's translation CSV, loaded by `TranslationServer` and shown on one in-game screen, so "passed" becomes "in-game". This counts toward A7 deliverable 2 (engine integration).
- Assignment 4 grader's next steps (designer, 2026-11-17): **both built before the next `generate.py` content run** (any slug, new or `--revise`):
  - **Cheaper verification:** a scripted pre-pass for Clara's mechanical checks, a cheaper model for quote matching, Sonnet only for lore and tone; Ruth's fetched source quotes cached by URL and date so Clara reuses fresh ones instead of fetching every URL each round. **Built 2026-11-20:** `_tools/source_cache.py` puts Ruth's quotes (approved or draft briefs, checked within 180 days) for each cited URL in Clara's prompt, so she reads them instead of calling WebFetch; `voice_check.py` also fails empty or placeholder-only table cells (the cell part of check 7) and owns check 5, which Clara no longer re-greps. No separate cheaper-model pass: quote matching is now a read inside Clara's pass, not a fetch.
  - **Voice rules as hard checks:** T5 (each cited GDD section exists) and T2 (Glossary terms) checked by script before Clara, as `style_check.py` runs before Vera, so a FAIL costs no agent call. **Built 2026-11-17:** `_tools/voice_check.py`, run by `generate.py` each round; terms list `_tools/voice_terms.json` (its two seed entries, "coins" and "honey money", confirmed by the designer 2026-11-17).
- Assignment 5 grader's feedback (dated 2026-11-21, logged 2026-12-06: "This is exceptional and meets everything A5 asks and then some ... The README is unusually honest"). Next step given: **cap the visual fix-its so they escalate instead of grinding.** Already in `_tools/goal_agent.py` since 2026-11-22: a fix round that changes a visual number stops for a Design Votes row instead of another round (module notes l.32, check at l.2059-2073), and `visuals: placeholder` specs keep the number and list it for the play-test (l.153).
- Assignment 7 grader's feedback (2026-12-04, logged 2026-12-06): "a polished, fully automated pipeline with the clearest cost story I have graded ... Great work!" Praised: contract check, tests plus mutation checks, EN/FR content on screen, the itch build, and the audit's real $730 run cost, Opus orchestrator as the 80% step, solo-sustainability verdict and the QA run cut from about $1.50 to under a cent. No next step given.
- Assignment 6 grader's next steps (feedback received 2026-11-30: "Measure first, judge second is a sound way to build this ... Great work!"; the gap flagged: a flaky real-time check undid a good colour fix it couldn't have caused, `STYLE_LOOP.md` run 5). **Both built before the next `style_loop.py` run** (designer, 2026-11-30); **built 2026-12-08** (`_meta/drafts/0.4/plan-style-loop-a6-steps.md`, commit 0d2b51a):
  - **Re-run a failing gate test once:** in `style_loop.py`'s test gate, a new failure is re-run once (alone) before the turn is undone, as `goal_agent.py` does (L40); only a failure that repeats undoes the turn, and the blackboard says which tests were re-run.
  - **Script rows through the cheap path first:** when `style_check.py` finds blocking rows, they go to Bob or Patricia and are re-measured before Vera is called; Vera runs only once the script rows are clear, so the costliest judge gets only the calls only judgement can make.
- Instructor feedback on 0.3.2 (designer, 2026-11-30): "particle effects, and more animations". GDD §2's uncap pops and honey streams were left out of every spec as colorbox scope. Gerard's `proposals/design/juice-pass.md` applied 2026-11-30 (GDD §8 Reduce Motion, Aesthetic & Tone "Motion & Particles"): the ranked first cut becomes a spec after 0.3.3 item 17's web frame-rate fixes; its 32 placeholder parameters go in config, live in Dev.
- Onboarding stays deferred (designer); M5's hint is a stopgap, not the onboarding script.
- **A7 brief** (assignment text, designer 2026-11-22; due 2026-11-29 11:59 PM ET, 10 points):
  1. **Playable link** (itch.io). Gate: a stranger opens it and plays within 2 minutes with no setup instructions; no link or a broken link caps the whole assignment at 50%.
  2. **Pipeline source and engine integration:** the repository link; a pipeline run video (screen recording of the pipeline running and producing its assets or data); target engine (Godot); a short description of how agent output lands in the engine and works in a scene without manual reformatting.
  3. **Pipeline audit and cost analysis**, more than 20 pages.
