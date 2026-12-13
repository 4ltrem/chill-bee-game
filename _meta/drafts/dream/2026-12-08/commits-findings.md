# Commits findings 2026-12-08 (window: 12/3 to 12/8, about 190 commits, `git log --all`)

Reader: Sonnet. Hashes cited; counts are from subject lines only (bodies skimmed). Not re-verified by the main session.

## (a) Designer preferences visible in commits

| # | Preference | Commits | Count | Memory status |
|---|---|---|---|---|
| P1 | Votes and picks run as numbered rounds (r1..r13) on the LOCAL Design Votes page; "maybe" means combine/refine, "no" means fix the artifacts, a pick ends the loop | e19af75, 4c5f655, f7ce01c, e7721ea, 446f38b, 3ad5bb5, 0917583, b82435c, f6816e4, 49adfba, 50ebc87, 9f17320, 5c33e5a, dc9bdb0 | 14 | Covered: `ab-comparison-page.md`, `bee-model.md`, `compose-variants.md`. Local-flow change (3985d76, 9826ea4, 9ef3df9) is already in `ab-comparison-page.md` (its index line says "local page"). |
| P2 | Variant shots use an iso camera (`model_shots --iso`, `--cam-pitch/--cam-yaw`, `--rot/--offset`), designer 12/4 | e7721ea, then every Milo round after it | 1 + about 8 uses | Partly covered by `variant-shots.md`; check it names `--iso` (new). |
| P3 | Bee: wings must touch/flap, 3/4/5 stripe bands kept for a gene upgrade, farm bees use the picked model | 9f17320, 49adfba, 3ad5bb5, dc9bdb0, 14bcd25 | 5 | Covered: `bee-model.md`. |
| P4 | Gold coin accent approved; coin look comes from the Auto-Sell preview | 3a4e589, e5278cb | 2 | New (small): fold into `placeholder-visuals-0-3.md` or `ui-design-prefs.md`. |
| P5 | Sound variety: more pitch jitter, truck_arrive ramps in over the return leg | e5278cb | 1 | New, spec-level detail, not a memory. |
| P6 | Shop tabs sized to their word +12 px at 28 px (pick over 32 px edge to edge); selected tab has no hover change | f2f8e57, f66bcaf | 2 | New, UI detail: one line in `ui-design-prefs.md` (or `UI_DESIGN.md`, the real home). |
| P7 | UI must re-centre/re-layout on window resize and other aspect ratios (9:16 composition stays centred) | f2f8e57, 236026d, 8c07ef3 | 3 | New: one line in `ui-design-prefs.md`. |
| P8 | "Fix it anyways": the designer wants icon-only visual flaws fixed even when in-game is right | 753acff | 1 | Weak signal, skip. |
| P9 | Never turn an agent's note into a spec change; only the designer's words count | 30a459f, 09e328d | 2 | Covered: `source-before-spec-item.md` (written 12/8). Its line is MISSING from the MEMORY.md index check: grep count 1, so present. OK. |
| P10 | Commit email is the GitHub no-reply | a10f85f | 1 | Covered: `commit-email.md`. |
| P11 | Music by Jemmy Lafontaine credited in Settings under the Music slider | dcfd301 | 1 | Covered: `music-credit.md`. |
| P12 | godot_run: `--verbose` flag, start always verbose; audio-only exit leak is noise | 26013f5, 36854f4 | 2 | Tool behaviour, in code, not memory. |
| P13 | Spec approved "plan only, no run yet": approval does not start a goal run | ce13f16 | 1 | Covered by session-handoff (12/8 block); could be one line in `spec-consistency.md`. Low value. |
| P14 | Budget guard pauses runs; resume after the reset, never override | b85e200, 4830dd2, c0d95c1, 7a2a7bb, b915e8a ("mutations unrun: budget guard") | 5 | Covered: `usage-calibration.md` (per the 12/3 pass, A3 if applied). |

## (b) Hand work repeated, candidates for a script or rule

| # | Pattern | Commits | Count | Suggested cover |
|---|---|---|---|---|
| H1 | Main session hand-fixes a goal's tests after a fix round, commits "0.3 checkpoint: Tn fix-round edits (WIP, N unit fails)" | ba6986e, d92b229, 6ad6b76, b915e8a, 6f8a91a, 8a3f818, 4b4b514, aea2bfc, 3fae34a, 0166183 | 10 | Mostly new: no memory. Already half covered by `test-speed-fixes.md` (only run the named tests after a hand fix) and `no-hand-marked-done.md`. A script option "goal_agent --fix-round" that runs the failing tests and commits with a standard subject would cut it. Learning L67 is the related open item. |
| H2 | goal_agent scan/L-gaps patched one by one: L63 (b31b056, 4d5b08e "C1-C3 left only by the L63 scan gap"), L69 (7a2a7bb, c0d95c1, 4830dd2), L70 (cc7888e, e3f16f5) | 7 | Script work already done; not a memory. Note: after two such rounds `diagnose-before-third-round.md` applies. |
| H3 | Every vote round: read votes from mirror, write decisions, compose next row with `compose_variant`, `--iso` shot, 3/3 PASS, add to votes page, rewrite handoff | e19af75, 4c5f655, f7ce01c, 446f38b, 0917583, b82435c, f6816e4, 49adfba, 50ebc87, 9f17320, 5c33e5a (11 rounds in about 20 hours) | 11 | Candidate script: `vote_round.py next <slug>` doing read-mirror, log decisions, compose, shot, `compare_page add`. `compose-variants.md` already covers composition; the glue is by hand. |
| H4 | Handoff rewrite folded into every commit ("; handoff") plus separate "handoff:" commits | 54a6494, c30af97, 018b765, baac7d3, 8933364, c437952, 8f086ae, 09e328d and about 14 `; handoff` subjects | about 22 | Covered by the AGENTS.md rule (rewrite when a job ends). Possible hook: a post-commit reminder. Not new. |
| H5 | Play-test rows: designer says a row, agent fixes, test added, Rex start + named tests, run ids pasted into the commit | 7d855f0, a435e53, e5278cb, 7dfb828, 753acff, 9b3c695, 1d6cbff, 47b84e6, f4838c6, 29ced59, 36efb90, f2f8e57, 236026d, f66bcaf | 14 | Covered: `link-evidence-lines.md` (run ids), `test-speed-fixes.md`. New idea only: `playtest-notes` rows to commit trailer automatically. |
| H6 | Rebuild windows exe + web zip after each play-test fix | f2f8e57, 7d855f0, a435e53, dcfd301 (handoffs 54a6494, c30af97, 018b765, baac7d3 all say "builds rebuilt") | 4 | Covered by `rex-runs-scripts.md` (build goes to Rex); a "build both" wrapper may exist already, check `_tools/CONTEXT.md`. |
| H7 | Stale tests updated after a config/design change (Spigot 4 stale tests; test_spigot expectations) | 0b14228, 7d855f0 (WCAG sheet-label test), 6f8a91a (indent fix), 2151852 (indentation fixed) | 4 | New small rule: a config value change greps its tests first. Indent fixes by hand twice (6f8a91a, 2151852): the Edit rule in `edit-lines-only.md` is the cover. |
| H8 | Memory/learning "added after the miss": planner end-of-plan handoff (ea1181e), source-before-spec-item (09e328d), commit-email (a10f85f) | 3 | Normal memory flow, covered. |

## Memory freshness check

| Memory | State | Cause (commit) |
|---|---|---|
| `session-handoff.md` | Current (12/8 block at the top), but 12/6 blocks (lines 15-17) are superseded by the shipped state and should be trimmed | f66bcaf, b46e00c, 8f086ae |
| `future-tbd.md` | Likely OUT OF DATE: "Godot 4.7.2 upgrade (after the 12/6 final)" is now due and offered as a post-final pick; also "A6 grader steps" was logged as covered by goal_agent's visual-number stop | a146408, 09e328d |
| `course-milestones.md` | OUT OF DATE: final 12/6 is shipped (0.3.5 = f66bcaf, itch web zip uploaded 12/6-12/7), index line still says "final 12/6"; A5 and A7 grader feedback logged | f66bcaf, 8f086ae, a146408 |
| `itch-upload-rule.md`, `demo-link-submissions.md` | Check: the 0.3.5 web zip went to itch as the final; confirm both name 0.3.5 as the final upload | 8f086ae, 4f3a0de (README game link) |
| `bee-model.md` | Slightly OUT OF DATE: "farm bees stay spheres for the final" is false now, farm bees use the picked model | 14bcd25 |
| `placeholder-visuals-0-3.md` | Stale if it still says 0.3 placeholders pending; items settled at the 12/6 play-test (Shop sheet top 168 to 120 still "to confirm", f2f8e57) | f2f8e57 |
| `ab-comparison-page.md` | Covered but verify it says votes are read from the local mirror, no artifact | 3985d76, 9ef3df9 |
| `pending-approvals.md` | Unchanged; not touched by any commit in the window | none |
| `MEMORY.md` | Index line for `session-handoff` says "12/5 checkpoint green except 4 stale Spigot..." which is stale (fixed in 0b14228, later 12/6 and 12/8 state) | 0b14228 |

## Summary of new items worth proposing

1. Update `course-milestones.md`, `future-tbd.md`, `bee-model.md`, `MEMORY.md` session-handoff line (stale, see table).
2. Add P6/P7 UI lines to `ui-design-prefs.md` (resize re-layout, tab padding pick, selected-tab no hover), P4 coin accent.
3. Script candidates: H3 vote-round glue (11 uses), H1 fix-round checkpoint (10 uses).
