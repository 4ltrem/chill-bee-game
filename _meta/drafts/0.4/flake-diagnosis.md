# Flake diagnosis: two unit tests that fail at --time-scale 6 only

Read-only diagnosis (no Godot run). Paths relative to `game/`.

## 1. t_crate_fulls_fly_to_truck_on_return (tests/test_jars.gd:320)

**Symptom.** `reports/_runs/20261213-011648/unit.log:90` (shard-0.log:1344): "exactly truck_capacity_jars (3) full jars flew from the crate onto the truck; diag: traces=21 loaded=3 crate=2 away=false shown0=5 extra=5 traces_seen_in_fulls=8 traces_seen_on_truck=5: expected 3 got 2". The game state is right (loaded=3, crate=2); only the test's flight count is short. The other runs (20261212-002122, -003156, -014155) were not opened.

**Cause (frame-sampled flight, 0.6 s flight, big frames at x6).**
- The test sets `fly = 0.6` (test_jars.gd:321) and counts a flight only if the jar's trace has a sample inside the crate's full zone and a later sample on the truck (`_cut_flight`, tests/test_helpers_3.gd:209-235; zones at test_jars.gd:352-353).
- Samples are taken once per frame in `_record` (test_helpers_3.gd:195-205). The recorder only sees a jar after it is visible: `JarFlight.launch` creates it with `visible = false` and shows it from a tween callback (scripts/jar_flight.gd:44, 51). The truck launches the three jars in `advance` when it gets home (scripts/truck.gd:232-233, `_load_crate_jars` 276-286, stagger only `pile_load_stagger_seconds` = 0.03 s, default_config.tres:61).
- The first sample that can contain a flying jar comes one frame later. At x1 one frame is about 0.017 s, which is 3% of the 0.6 s arc, so the jar is still inside the crate disc (`_in_crate`, test_helpers_3.gd:154-156). At x6, under four loaded shards, one frame is about 0.1 to 0.3 game seconds (17% to 50% of the arc). The first visible sample can already be outside the crate disc, so the origin sample is missing and `_cut_flight` returns [] (test_helpers_3.gd:215-216). The same coarseness at the landing end can miss the `on_truck` box (test_jars.gd:353). A bigger hitch loses all 3, which fits "got 0".
- The run took 1053 ms wall for about 6 game seconds (unit.log:90), so frames were few.

**Confidence.** About 70%. It fits the diag, since the game counts are correct. It is not proven, because the per-frame positions are not logged.

**Confirm run.** `python -I _tools/godot_run.py unit --only t_crate_fulls_fly_to_truck_on_return --time-scale 6`, repeated 10 times (alone, then once with `--shards 4`). If the cause is right, it should fail more often under load and never at `--time-scale 1`. For a cheap proof, temporarily print the first trace sample (t, pos) of each flying jar. If the first samples are far from the crate, the cause is confirmed.

**Proposed fix (test only, no game change).** Make the flight long compared with a frame by scaling the test's flight time with the run scale. Change `var fly: float = 0.6` to `0.6 * maxf(Engine.time_scale, 1.0)` (3.6 s at x6). `_bottling_rig(fly, ...)`, `_record(... fly + 1.2)` and `_flight_problems(..., fly, ...)` all take `fly`, so they follow. The alternative is to drop `Engine.time_scale` to 1 around the two `_record` calls (the `_restore_scale` helper exists, test_base.gd:317). The game code is correct.

## 2. t_adv_toast_queued_with_each_panel_open_... (tests/test_adversarial.gd:438)

**Symptom.** `reports/_runs/20261213-011648/unit.log:177` (shard-0.log:4576): "hint false, ShopPanel step full time: the toast stayed for toast_seconds (3.72 of 4.00)". This is the first panel of the first pass.

**Cause (check tolerance is too tight for how the span is measured).**
- The test measures `last_seen - first_seen` of the toast text in a per-frame log (`_cb_watch` / `_cb_span`, tests/test_helpers_7.gd:60-97). It requires span >= `secs - 0.2 - step`, where `step` is the longest frame (test_adversarial.gd:474).
- The game counts the toast down by the frame delta: `_toast_left -= delta` (scripts/farm_ui.gd:229-231). The first frame already spends its delta, and the final frame is the one that hides the toast (`_end_toast`, farm_ui.gd:192-195). The log therefore sees the toast from the end of its first frame to the start of its last. The expected span is about `secs - d_first - d_last`, which is up to 2 frames short. The tolerance only allows 1 frame (`step`), plus a fixed 0.2.
- Both clocks are game time in a non-X1 test (`_gus` returns `_game_acc`, test_base.gd:286-290; `X1_TESTS` is empty, run_tests.gd:9). So this is not a real-time vs game-time mix-up.
- Caveat: with the logged numbers (3.72 means a 0.28 s loss, which needs a max step under 0.08 s to fail the check) two frames cannot explain the whole loss. The check says `3.72 < 4 - 0.2 - step`, so `step < 0.08`, and 2 frames would then be under 0.16 s. Something else removes about 0.12 s or more. The likely candidate is a few frames at the start or end where the toast is counting down but `_cb_toast_text` returns "". It returns "" when the toast is not visible in the tree or its alpha is under 0.05 (test_helpers_7.gd:41). For example, the toast shows in the same frame the Shop sheet closes, and an ancestor is still hidden for a frame. I did not find the code that hides it; this part is unproven.

**Confidence.** About 40% that the tolerance and edge effect is the main cause, and 30% that a visibility or ordering gap is involved. I have no per-frame log of the toast.

**Confirm run.** `python -I _tools/godot_run.py unit --only t_adv_toast_queued_with_each_panel_open_waits_or_is_seen_then_shows_full_time_hint_off_on_twice --time-scale 6`, 5 times and then once at `--time-scale 1`. A single-frame print of `(now, toast visible, modulate.a, _toast_left)` in the test when span < secs will show whether the toast is counting down while the text reads "".

**Proposed fix.** Test only. In the span check (test_adversarial.gd:474) use `secs - 0.2 - 2.0 * float(w["step"])`. That is the honest bound, since a span measured between two frame samples loses up to one frame at each end. If the diagnostic print shows a hidden-ancestor gap, fix that in the game instead (do not hide the toast one frame early). The game's countdown (farm_ui.gd:211-231) is correct as is.
