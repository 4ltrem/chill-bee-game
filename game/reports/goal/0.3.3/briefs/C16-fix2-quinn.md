Goal agent run `0.3.3`, fix round 2 for goal C16 of `game/specs/0.3.3-playtest-fixes.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. You alone work this round: Patricia put the fault in tests/. Check each failing test against the spec text: if it expects what the spec does not say (a wrong expectation, or state left over from an earlier run in the same scene), fix the test and quote the spec line beside it; if the game breaks the spec, change nothing and say which file and line: the next round goes to the code owners. Where the spec does not say what the game should do, change nothing for it and write one line ending `(designer)`: the question, with options A: and B:. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    unit      11 passed, 1 failed  (godot exit 1, 34 noise lines dropped)  game/reports/_runs/20261201-211146/unit.log
    FAIL  t_hint_texts_match_content  content/first-time-hint.md holds every step (HINT_KEYS) and hint_skip (got 9)  (3 ms)

Patricia (last round):
I fixed one of the three failures in `scripts/hint.gd` and left the other two. I ran no checks, as instructed.

- **`t_hint_skip_ends_for_good_twice`:** Fixed, but not run.
  - Skip now also marks `hint_habitat` as done.
  - Replay no longer resets that flag, so it restarts at the step that fits (`hint_harvest` when the fork is showing) instead of `hint_habitat`.
- **`t_hint_texts_match_content`:** Not mine. `content/first-time-hint.md` has no `hint_habitat` row, so the count is 9 where the test expects 10. William's folder needs to add it. The EN and FR wording is already in `translations/journal.csv` line 14.
- **`t_hint_steps_follow_state_in_order_twice`:** `diag needed`.
  - The failure is at the second stop, where the test expects `hint_crank` and gets an empty key.
  - Quinn should print `_hi_key()`, the `habitat_done` flag, `step` and `visible` at that point.
  - The cause may be the tap that ends `hint_habitat` not being sent in the walk.

No placeholders or sizes were changed.

Spec text:
16. **A hint for the Habitat bar** (designer, 2026-11-26, play-test: "a bit should be added in the hints that to restore the habitat the meter should be full, you can use some of the same honey highlight around the bar"). Then (designer, 2026-11-26: "it should be part of the intro sequence"). Today the first-time hint walks `hint_wait` … `hint_plant` and ends at the first patch. Then (designer, 2026-11-26: "it should be the first thing that's shown more or less (after the character intro, part of the explanation of why the player is here and how they can restore the meadow)"). After this change the walk opens with a new step, `hint_habitat` (placeholder: "The meadow is fading. Fill the Habitat bar to bring the wild bees back!" / FR placeholder), first in `STEP_KEYS`, before `hint_wait`: it shows as soon as the welcome overlay closes, its tail pointing at `HabitatPill` (item 9), and ends on a tap on the bubble or after `hint_habitat_seconds` (config, placeholder 6, live in Dev), counted only while the bubble shows (designer, 2026-11-26: it pauses while a sheet or panel covers it or the pill is hidden in a zoom, so the line is always read); the walk then goes on from `hint_wait` as today. While it shows, a honey-coloured glow pulses around the bar, the same colour and pulse as the Harvest circle's at full; the glow ends with the step. Skip ends the whole walk as today. Wording a placeholder the designer settles at play-test.

Reply in at most 150 words.