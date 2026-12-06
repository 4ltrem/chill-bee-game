# Commits reader findings (610 commits, all branches, 2026-10-14 to 2026-12-02)

Source: `git log --all`; subject grep counts (checkpoint 71, WIP 29, handoff 42, "by hand" 20, L-number 33, "(designer" 148 lines incl. bodies). The operator findings file (190 commits) ended 11-17; its memory-worthy items were saved afterward (one-folder-rule, edit-lines-only, no VAR= prefixes via L36, scripted-shots, test-speed-fixes), so only post-11-17 material is new here. Status: NEW / COVERED / ENFORCED.

## A. Repeated hand work

| # | finding | evidence | count | status |
|---|---|---|---|---|
| A1 | Goals finished "by hand" after goal_agent fix rounds failed (hand edit, `--accept`, board left open or green by exception). All in 0.3.3 era (11-26 to 12-02). | 2e452f1 C15, 8a7a8ee C23, 28a1b87 C16, 61dcd66 C19, b8edfa0 C20, ce02421 C21, 02bbaa5 C22, 3a83c52 T18.1, 7c50e01 T12.1, 2dbd6d5 T19.1, 4987a3d C13, 90cd025 (fact-check by hand), 51d169c (0.3.2 closed by hand) | 13 | COVERED in part: L63, L65, L67 (hand-accept skipped full suite), L68 (boards left open). No memory rule for "hand-accept = full suite once at end, not 8 named tests"; L67 is Open. NEW as a memory/script: a `goal_agent.py --close-by-hand` that writes the board result |
| A2 | Hand-finished goal runs leave `result:` on the goal board stale; closed later in separate commits | 0d74c68, bf505c9, cb3651c, 51d169c | 4 | COVERED: L68 (Open, status.py shows newest stop). Nothing closes the board: NEW script item |
| A3 | WIP "checkpoint" commits with red unit counts (fix-round edits) every step | 71 "checkpoint" subjects, 29 with "(WIP, N unit fails)", e.g. 50a1af9 (53 fails), fa88b06 (53), e7a08bb (9) | 71 / 29 | ENFORCED: `checkpoint.py` (L1). Counts show it works; note the 53-fail WIPs |
| A4 | Reverts of off-scope or wrong fix-round edits | 84b6329 (C20 play_loop edit revert), c5d6468 (C17 off-scope edits reverted, kept as draft diff), c684c3a (proof edits reverted), 23bc777 (C13 parked, files restored) | 4 | COVERED: L12 (scope check), L65 (probe tests drove off-scope rounds). ENFORCED partly by scope check in goal_agent |
| A5 | Known-flaky gear test and play-only failures rerun once before a fix round (designer pre-empt) | c8553e7; 23bc777 ("gear flake only") | 2 | NEW: lives only in session-handoff and the 0.3.3 spec. No memory or script quarantine list for the gear flake (suggest `flaky_tests` list in test_registry or a memory line) |
| A6 | Handoff rewritten at every job end and again after each hand fix | 42 "handoff" subjects, e.g. 391cbf1, 5ae6c28, b1329b7, f27f988, 76aa048 | 42 | COVERED: AGENTS.md session flow rule and end-of-day-routine. Candidate script: handoff NEXT list generated from the goal board (not built) |
| A7 | Docs/learnings fixed after the fact (README behind, doc gate off, fact-checks re-run after cuts) | cc77630, 064aa67, 9fe20ee | 3 | ENFORCED: L46 map coverage check, L60 `end_of_day.py prep` refuses |
| A8 | Test files/lines never wired into run_tests (carried, set aside, new) | c437cf2 (10 tests never ran), b7b6185, a8a6298, 3f1c560, a4f0be7 (set-asides), 6c8a6b1 | 6 | ENFORCED: L59 test_registry in pre-commit. Set-asides COVERED: L63/L65 |
| A9 | goal_agent patched after its own runs failed (post-11-17) | 8df9794 (L49), e9fe638 (L48), e532e62 (L50, L51), 3d94233 (L47) | 4 commits, L47-L68 | COVERED: learnings L47-L68 each with code fixes |
| A10 | Spec edited repeatedly with play-test items added; contradictions found later | c31d17d, 0.3.3 pre-empts c8553e7, 40c39dc, 5a1383c | 4+ | COVERED: spec-consistency.md, L66 spec_lint |

## B. Designer preferences in commit messages (post-11-17 and unsaved earlier)

| # | preference | evidence | count | status |
|---|---|---|---|---|
| B1 | Set aside failing probe/replay tests and restore later; do not let them drive fix rounds ("re-record after the demo") | b7b6185, a4f0be7, 3f1c560, a8a6298, 61dcd66 | 5 | COVERED: L65 (code scope). No memory file states the designer's rule "set aside to the next spec item, never delete". NEW (low) |
| B2 | Defer expensive items past the demo: FPS profile by hand after demo (C17) | c5d6468, 40c39dc (cut line) | 2 | NEW (low): "cut line = quiz '1-9 + cheap fixes'; heavy items to next playtest-fixes spec" |
| B3 | Designer play-test findings go into the next spec as numbered items, quoted ("too small", "gear opened nothing") | 77f8c49, c31d17d, c88d832, 7c8... 6131bfd, 6e22681 | 6 | COVERED: playtest-0-1-3.md style, spec-consistency.md |
| B4 | Placeholder content rows allowed for items 12/24; keep placeholders if close | c8553e7 | 1 | COVERED: placeholder-visuals-0-3.md |
| B5 | Fork must follow the cursor with no lag; tines aim, not pointer; fork one zig-zag swipe stroke | c88d832, 4987a3d, 76aa048 | 3 | NEW (low, item-specific; belongs in GDD/spec, not memory) |
| B6 | Pop check numerics: option B (skip samples before t=0.01 s) | 463a3f8 | 1 | NEW (low; spec only) |
| B7 | Audio: crank base loop r7D picked | 780f9c8 | 1 | COVERED: session-handoff, audio/ picks |
| B8 | Link evidence lines | 6f41f1f | 1 | COVERED: link-evidence-lines.md |
| B9 | Icons step aside only when drawn circles meet | 5d8e325 | 1 | COVERED: ui-vote-shots.md |
| B10 | One branch (main), drop milestone branches | d3b3b5c | 1 | COVERED: one-folder-rule.md |
| B11 | Shop stays available in both zooms; open Shop may cover Harvest/Sell/Spin | 3b3d524, e9fe638 | 2 | COVERED: GDD/spec |
| B12 | Closing a milestone by designer after checkpoint green + untested lines moved to next draft | bf3239e, 51d169c | 2 | NEW (medium): close-out procedure is repeated by hand each milestone (green full suite at x1, move untested test lines to the next draft, tag, handoff). A `close_milestone` checklist in end-of-day-routine or a script would prevent L68 |

## Top NEW items

1. Close-by-hand procedure (A1, A2, B12, L67, L68): 13 hand-finished goals and 4 board-closing commits. Rule: after a hand-accept run the full suite once (not 8 named tests); a script that writes the goal board result and tags.
2. Known-flaky tests quarantine (A5): gear flake and play-only reruns are known only in the handoff; save as a memory line or registry list so Rex reruns once automatically.
3. Cut-line / defer-past-demo rule (B1, B2): designer sets aside heavy or failing items to the next playtest-fixes spec rather than fixing; agents should put them there without asking.

Note: a temporary file `_meta/drafts/dream/2026-12-03/log.tmp` was created by this run (git log dump); please delete it.
