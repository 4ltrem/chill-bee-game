# Pre-review findings (overnight sweep, 2026-12-08)

Findings only: no draft or status line was changed. Each agent's full reply is in this session's transcript.

## content/onboarding-regression.md (Clara): FAIL

Scores: Lore 3, Tone 6, Child safety 8, Facts & French 3, Sources 9, Look & words 3, Completeness 5.

Fix in this order:
1. A "market stand" that does not exist: jars load on the truck and the player taps the Sell ($X) icon (GDD §2 Stage 3).
2. "Tap the hive to start the harvest": the harvest starts from the fork icon above the full hive.
3. "No-Rapid-Tap Mode": removed from the GDD; holding the crank works for everyone (§8). Drop the note, Decision #3 and the table row.
4. Three guide options: the GDD has six (`content/guides.md`), chosen by a playtest. Drop Decision #1.
5. A wooden barrel centrifuge and a tilted frame: the GDD has a glass bucket with a steel lid and crank, and upright frames.
6. All French in "tu": rewrite in "vous" ([[french-house-style]]), with gender-neutral wording.
7. "Honey money" should be "money" or "coins"; "flowers can't thrive" and "sealed with wax" are uncited real-world claims (reword them as in-world or source them).
8. The French lacks the facts and Decisions sections; "TBD" is still in the accessibility note.
9. Minor: "counting on you" carries mild emotional weight; the French Beat 5 summary is shorter than the English.

## research/hive-harvest-equipment.md and research/web-loading-screen.md (Ruth): sources hold

Every URL loaded and every quote checked was found (12 fetches). Web R20 was not re-checked (fetch budget).
1. Quote the full sentence for hive R4 and web R7, or narrow each claim to the confirmed fragment.
2. Tag the same Godot docs with one source kind throughout (web R1/R2 differ).
3. Mark the forum rows (web R14, R15) "community forum (not a listed kind)" consistently.
4. Web R19: use the page's curly apostrophe.
5. Fix the lost-fetch count in the hive Budget line (it says 4; 5 are listed).
6. Update the dates on the next edit.

## audio/sfx-harvest-loop.md (Andrew): licences hold

All 13 picks: link loads, CC0, no attribution needed. Nothing was listened to.
1. The header is stale (it says Freesound is excluded and 15 downloads).
2. The BigSoundBank terms page returned 403: Connie confirms the terms before shipping.
3. Rounds 4 and 5 have no designer verdict: mark them open.
4. Test the loop points (tickloop-amp, Birds and Wind, bee hum) before using them as loops.
5. Open notes: open_001 and close_001 may sound the same; sale coins A (8.6 s) needs cutting; patch A was judged too slow.

## Max levels for 0.4 (Terry)

Every upgrade matches GDD.md and `upgrade-max-levels.md`, except Faster Delivery level 5 at 7.5 s: it added no income (bee fill at 0.833 jars/s stays the slowest step), so the $171 level was dead.
**Decided 12/8:** five −12% steps (26.4 / 22.8 / 19.2 / 15.6 / 12 s), applied to spec 0.3.6 item 10 and GDD on branch `worktree-delivery-five-steps`.
Victory at 24.8 min (placeholder 25); rush gap and jar intake unchanged.
Open question: at max, should the patch number read "6" or show a "full" mark?
