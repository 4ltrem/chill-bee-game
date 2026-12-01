---
session: 0efee5bc-7e63-4274-930b-7ce158814dc6
dates: 2026-11-30 to 2026-11-30
transcript: session.jsonl (this folder, gitignored)
description: 11/30 day log: 0.3.2 play-test (fresh build, notes as 0.3.3 items 23-28), A6 grader steps, juice pass applied, SFX shortlist and first audio vote; plus the 11/29 close-by-hand decision
---
# Decisions: session 0efee5bc (2026-11-30 to 2026-11-30)

Paths are from the repository root. "Designer" is the user. Decisions about a single proposal or draft live in that file's `decided:` / `decision:` frontmatter (the ledger); this log holds the process and architecture decisions that have no file of their own.

Format (parsed by `_tools/decision_page.py`): one `### D<n> · <YYYY-MM-DD> · <Topic> · <Title>` heading per decision, then `- Label: text` bullets (`Decided`, `Why`, `Rejected`, `Files`, or any other label); `## Still open` lists what the designer still has to decide.

## Decisions

### D315 · 2026-11-29 · Pipeline design · 0.3.2 closed by hand; its set-aside tests move to 0.3.3
- Decided: the designer closed 0.3.2 by hand once the full suite was green (unit 312/312, play 246/246 at x1). The tests that failed through fix rounds are set aside as `t_probe_` names and restored in 0.3.3 items 13, 20, 21 and 22, with their mutations.
- Why: goal_agent could not reach `done` (built goals with no test evidence, learnings L63), and the suite was green.
- Note: logged here because the 11/27 to 11/29 sessions have no decision log of their own; source: commit `51d169c` and the handoff.
- Files: `game/specs/0.3.3-playtest-fixes.md`, `_meta/learnings/`

### D316 · 2026-11-30 · Game build · 0.3.2 play-test notes become 0.3.3 items 23 to 28
- Decided: a fresh 0.3.2 build (the 11/26 exports predated the 11/29 fixes) was play-tested. The notes went into the 0.3.3 spec: popups and menus draw over every HUD icon (23); the hint bubble gets Next and a smaller Skip all instead of a Skip that ends the walk (24, designer's pick: two buttons); no text behind the quick-buy bar or cut off at the screen edge (25); the Shop button reads "Boutique" in French (26); more left padding on the quick-buy label (27); a faster centrifuge zoom with both zoom timings live in Dev (28); and the quick-buy bar shows the level, added to item 18. The per-level previews were already item 19.
- Why: the designer's play-test; each item quotes the note. Items 23 to 28 pass `spec_lint.py`.
- Files: `game/specs/0.3.3-playtest-fixes.md`, `game/reports/playtest-0.3.2/`

### D317 · 2026-11-30 · Workspace & agents · Play-test screenshots by script
- Decided: `_tools/window_shot.ps1` brings a running window (default the Windows build) forward and saves its screen rectangle to `game/reports/playtest-0.3.2/`.
- Why: the designer asked for a shot of the game window and no computer-use tools are connected in this setup.
- Files: `_tools/window_shot.ps1`

### D318 · 2026-11-30 · Critic quality · The A6 grader's two style-loop steps come before the next style run
- Decided: the style loop's test gate re-runs a new failure once before undoing a turn, and `style_check.py`'s blocking rows go to Bob or Patricia and are re-measured before Vera is called. No `style_loop.py` run until both are built; a planner job.
- Why: the A6 feedback flagged a flaky real-time test that undid a good colour fix, and suggested saving the costliest judge for calls only judgement can make.
- Rejected: backlog only; planning them in this session.
- Files: `MILESTONES.md`, `_meta/memory/future-tbd.md`

### D319 · 2026-11-30 · Game build · Juice pass (instructor feedback) applied, spec after the frame-rate fixes
- Decided: the instructor asked for particle effects and more animations. Gerard proposed a juice pass first (designer's pick over a direct spec); the designer accepted his recommendations: the ranked first cut of 8 effects built after 0.3.3 item 17's web frame-rate fixes, a Reduce motion switch in Settings, coins in the UI gold colours and dust in wax, particles kept at V6's 0.05 units, feel judged by play. The truck also bobs and puffs exhaust smoke as it drives off to sell (designer, added the same day).
- Why: the GDD already names uncap pops and honey streams; every spec so far left them out as colorbox scope.
- Files: `proposals/design/juice-pass.md`, `GDD.md` (§8 Reduce Motion; Aesthetic & Tone "Motion & Particles")

### D320 · 2026-11-30 · Workspace & agents · Sound effects from Andrew, music from the designer
- Decided: Andrew shortlists sound effects, CC0 first (kids may play, the game may be sold); the backing track is the designer's own and arrives separately. A recording of a real engine (e.g. a small-block V8) is fine to use when the recording is licensed; the make is never named in files or store text (trademark).
- Why: the designer needs SFX and a backing track; the legal question was asked in session (general guidance, not legal advice).
- Files: `audio/sfx-harvest-loop.md`, `audio/sfx-harvest-loop/`

### D321 · 2026-11-30 · Records & deliverables · Every asset or variation choice goes on Design Votes, audio included
- Decided: when the designer marks some picks and leaves others, the moments not picked go on Design Votes as sections with the candidates side by side; for audio, `compare_page.py add --audio` gives each candidate a player, and the audio files are published beside the page (inlined they would push it past 16 MB). Round 1 results: truck start A and jar clink C picked; buy A, hint B, planting B and bee hum A are maybes; drive-off, coins and pour all rejected. Round 2 rules: never the same file in two sections, no muffled low-bitrate files (the Freesound lq previews), no voices.
- Why: the designer's rule, "same rule applies for any choice of assets or variation".
- Files: `_tools/compare_page.py`, `game/reports/votes/sfx-r1/decisions.json`, `_meta/memory/ab-comparison-page.md`

## Still open

- Whether 0.3.2 goes to itch (rule: only at a milestone number or an assignment demo).
- 0.3.3 goal run: fact-check items 20 to 28 (`spec_factcheck.py`) first.
- SFX: write the round 1 picks into the shortlist's verdict column; Andrew's round 2 for drive-off, coins, buy, hint, planting, pour (and bee hum, with distance-based volume); the designer's backing track when it arrives, then an audio spec.
- Planner job: the A6 grader's two style-loop steps (D318).
- Juice pass spec after 0.3.3 item 17's frame-rate report (D319).
- The 11/27 to 11/29 sessions (6cf52ce2, f6640c25, 0f6fb194, 114d9ce0, b7980318, 07a94b6d, 77e385da, 80e142d5) have no decision log; only D315 was recovered.
- L57 and L63 (goal_agent: designer Stop lines; built goals with no test evidence), planner job; flaky `t_gear_hidden_under_every_sheet_and_panel_twice`.
- Milo's upgrade-preview vote (swarm, flight, auto-sell have no icon), then the pick.
- Doris: `UI_DESIGN.md:22` round icons with labels vs rule 6 / V9 / GDD §9; the Habitat pill rule vs the 0.3.2 Habitat bar.
- Play-test placeholders still unconfirmed: quick-buy bar, Habitat bar, bubble sizes, minutes to victory (Terry: 25), Close X stroke, preview tile 144 px, loading screen look.
- `model_snap.py` re-runs churn `.import` UIDs; roadmap Q3 and Gerard's watering proposal; L52 check 3; [[pending-approvals]]; the first `/dream` pass; stale README TBD boxes (ask first).
