# Decisions findings, window 2026-12-03 to 2026-12-08

Source: only one log covers the window, `_meta/sessions/2026-12-06-2e720123/decisions.md` (D327-D344, a retro-log built from commits and the handoff, not from the designer's words). `2026-12-01-0efee5bc` has nothing dated 12/3 or later. No D345+ exists; the 12/7-12/8 rules (commit email, source-before-spec-item) are already in memory. Caveat: the log records outcomes, so "preferences" below are inferred; recurrence counts are low (one 3-day log).

## Preferences extracted

| # | Preference | D-numbers | Recurs | Status |
|---|---|---|---|---|
| P1 | Judge assets by ear/eye in Design Votes rounds; "maybe" votes get reused in later rounds and the final | D322, D331, D334, D338 | 4 | covered: `ab-comparison-page`, `compose-variants` |
| P2 | Design Votes is local (`votes_server.py`, mirror files), never an online artifact | D332 | 1 | covered: `ab-comparison-page` |
| P3 | "I checked X" claims cite file:line and commits | D326 | 1 | covered: `link-evidence-lines` |
| P4 | Generalize package = core + git hook + thin adapters, any agent | D327 | 1 | covered: `generalize-universal` |
| P5 | Designer picks between agent-offered options; prefers the option that keeps the layout working (resize re-layout over letterbox, 28 px tabs over 32) | D325, D342, D343 | 3 | covered in spirit: `ask-with-quiz-tool`; no separate rule needed |
| P6 | Every play-test note goes into the next build; designer's words are kept as said | D338 | 1 | partly covered: `spec-consistency` (verbatim), `source-before-spec-item` |
| P7 | UI rules: no words on icons beats rule 2; keep the Habitat bar | D329 | 1 | covered: `ui-design-prefs` -> `UI_DESIGN.md` (rules 6, 12 live there) |
| P8 | Music credit in Settings + README | D339 | 1 | covered: `music-credit` |
| P9 | Placeholder sizes are confirmed at play-test, not voted | D337, D342 (Still open list) | 2 | covered: `placeholder-visuals-0-3`, but scoped to "0.3 build" |
| P10 | Git keeps only picked audio sources and metadata; no 1 MB cap | D323 | 1 | NEW: one line in `audio/CONTEXT.md` or `ab-comparison-page` (audio section) |
| P11 | Unpicked bee variants are kept for future gene upgrades (do not delete) | D334 | 1 | NEW, minor: one line in `bee-model` |
| P12 | A goal run that Claude Code kills on low RAM goes to the designer's own terminal | D335 | 1 | NEW, minor: one line in `cost-rules` or `one-folder-rule` |
| P13 | Label/text readability is enforced by a test (WCAG 4.5:1) | D341 | 1 | NEW, optional: spec/test rule, probably not memory |

## Memories made wrong or stale by these decisions

- `bee-model.md` (lines 3, 15, 17-21): "farm bees stay spheres for the 12/6 final", "when bees come back after 12/6". The final shipped (D344); rewrite to "after the final: write the animated-bee spec", drop the 12/6 framing.
- `MEMORY.md` index: Session handoff line says "12/5 checkpoint green except 4 stale Spigot max-10 tests ... then commit, final itch build; final 12/6". Handoff is now 12/8, post-final, 0.3.6 plan. Course milestones line "final 12/6" should say shipped as 0.3.5 (D344).
- `course-milestones.md`: description lists the final as upcoming; add "final shipped 12/6 as 0.3.5 (f66bcaf), web zip on itch; grader feedback for A5/A7 in MILESTONES.md".
- `future-tbd.md` line ~50: Godot 4.7.2 "NOT before the final (12/6)": the final is past, so the block is lifted (still on a branch). Line 73 "after the 0.3.3 run" also past.
- `generalize-universal.md` / D327: "parked until after the final" is now unblocked; the extract prompt is a pending job.
- `placeholder-visuals-0-3.md` line 13 still says "11/29 deadline (final since moved to 12/6)"; also scoped to 0.3, while D337/D342 placeholders carry into 0.3.6.
- `itch-upload-rule.md` line 21: add 0.3.5 = the final course build, now uploaded (D344).
- `session-handoff.md`: the 12/6 blocks are superseded by the 12/6 23:30 SHIPPED line; consider the same trim the last pass did (C1).
- `ab-comparison-page.md`: consistent with D332; no change.

## Not preferences (skipped)

D328 (godot_run audio-leak noise rule), D330 (web FPS fix), D336 (balance accepted), D340 (HUD icons), D344 (ship steps): build or design outcomes, not working-style rules.
