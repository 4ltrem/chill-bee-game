---
id: L52
title: "L52 · 0.3.0 shipped green with four things the play-test found"
description: "0.3.0 green, four problems found in play-test"
date: 2026-11-22
cause: "Green checks, wrong result"
noticed: designer
prevention: code
status: "Code (part): signal check, cover lint, \"seen\" rule"
---

# L52 · 2026-11-22 · 0.3.0 shipped green with four things the play-test found

- **What broke:** (1) the Habitat pill's + slid in the spin view; (2) the thriving toast played under the full-height Shop and vanished unread; (3) the approved "A new wildflower patch is blooming!" toast never showed; (4) the Journal opened only from inside the Shop.
- **How noticed:** the designer's play-test of 0.3.0 ("the + button moves in the zoom spin view", "a message ... vanished before I could read it"); (3) and the cause of (1) found while reading the code for it.
- **Cause:** (1) the spec stated old behaviour wrongly ("Farm view only, like the rest of the info row"), but `TopInfo` stays at the second stop and shrinks (`fit_top_info`, 0.1.3c); nobody checked the claim, and the 0.3.1 draft repeated it. (2) item 3 changed the Shop to full-height after item 4's toast was written; no check paired them, and the test only asserted `visible`. (3) `patch_slots.gd` emits `toast_requested` and nothing connects it; `contract_check.py` checked node lookups only, and item 3's test line didn't name the toast. (4) 0.2's "a Journal button in the shop panel" carried over unasked; Quinn's reply said "I assumed `JournalButton` still sits in the shop sheet", and nothing surfaced it.
- **How fixed:** `game/specs/0.3.1-playtest-fixes.md` items 1-3 (designer quiz 2026-11-22), with the pill claim corrected.
- **Prevention:** `contract_check.py` fails an emitted signal nothing connects (tests count; `KNOWN_UNHEARD` holds 0.3.1 item 2's until it lands, `HOOKS` the six checked harmless ones). `spec_lint.py` REVIEW (cover) pairs an item covering the screen with an item showing something timed, unless that item says it waits or draws on top (it pairs 0.3 items 3 and 4). goal_agent's `INTERACTION_CHECKLIST` asks for "seen, not just visible" tests. 2026-11-23: `spec_factcheck.py` pulls a spec's claims about existing behaviour (it finds 0.3 item 2's) and has Doris (read-only, Sonnet rather than the brief's Haiku: checking statements against code is her role) mark each TRUE / UNTRUE / UNCLEAR / NEW into `game/reports/goal/<version>/factcheck.md`; goal_agent refuses a build run unless that report matches the spec's text and every row is TRUE or NEW. goal_agent now keeps every reply of a step, first round included (Quinn's 0.3 C4 line came in a first round, where `(designer)` rows were never read either), and an "I assumed" line stops the run after the green commit. Still waiting ([brief](../drafts/0.3/l52-deferred-checks.md)): `ui_shots.py` shots 1 s after each event (the `.gd` side is Quinn's).
