# 0.3.6 T6 diagnosis (main session, 2026-12-09)

Read before any further T6 round ([[diagnose-before-third-round]]).

## Evidence
- Rex `game/reports/_runs/20261209-153549/unit.log`: `t_spigot_rounds_by_level_...` **PASS** (Quinn's round-3 record-clear fix works). `t_spigot_outlets_centre_first_...` **FAIL**.
- The fail pattern (also `_runs/20261209-144727`): every round of **1 jar passes** at every level (jar under its nozzle, one stream, radius). Every round of **2+ jars fails** at "the streams show". The diag at the timeout reads `state 0 (EMPTY), jars_total 2.00, leftover 0.00, PourStream nodes 0, visible jars 13`. So the round **did** bottle out, but the test never saw k streams at the same moment.
- Ruled out:
  - Nozzle heights: all `Nozzles/N*` in `props/spigot_levels.tscn` sit at y 0.45.
  - Jar x placement: 1-jar rounds land within 0.02 of a nozzle.
  - Centrifuge-drawn streams: `external_jars = true` in main (`main.gd:145`), so `jar_flight.gd` `_pour_start` (:100) draws them.
  - SfxPlayer: `pour_start` returns quietly on a min_gap drop.

## The one open question
For a round of k >= 2 jars, how many `PourStream` nodes exist at the peak, and does `_pour_start` run (and pass its `length <= 0.01` early return) for every jar of the round?

## Brief (one round, Quinn writes the probe, Patricia fixes)
1. Quinn: in the streams test's fill loop, record the **peak** `_sl_streams(c).size()` and the peak count of all `PourStream` nodes (visible or not) during the window, and add both to the diag. Rerun only that test through Rex at `--time-scale 6`.
2. If peak < k with all nodes < k: `_pour_start` is skipped or returns early for some jars. Patricia logs `outlet`, `to.y`, `nozzle.y` per call (`main.gd:347` -> `JarFlight.fetch` -> `_pour_start`) and fixes that cause.
3. If peak == k: the streams coexist and the test's check is wrong (timing or visibility). Quinn fixes the test.
4. Separate: the "Can't append to a Tween that has started" error (5+ per run). No `trip_tween` reuse was found. The Godot log gives no script stack, so Patricia runs the same test with `--verbose` or a debug build to get the caller.
