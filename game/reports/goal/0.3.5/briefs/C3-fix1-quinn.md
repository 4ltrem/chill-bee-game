Goal agent run `0.3.5`, fix round 1 for goal C3 of `game/specs/0.3.5-juice-pass.md`, branch `main`. These checks failed after the last step. Fix what is in your folder only; if the failure is in another folder or in the spec, say so instead. Do not commit. Do not run the test suite, mutations or shots: the goal agent runs every check after you. You have 15 turns.

Your folder: tests/. Update only a test whose expectation this change of the spec replaces, and quote the spec line in a comment beside it. Any other failure is a finding against the code: leave the test and say which. If neither the failure message nor the code shows why a test fails, do not guess a fix: extend that test's FAIL message with one `diag:` part printing the state that would explain it (the state machine's value, counts on each side, elapsed vs. cap time), change nothing else for it, and say so; the next check prints it. Do not run the tests: the goal agent runs them after you. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

tests:
FAIL    start     0 errors  (godot exit 3221225477, 0 noise lines dropped)  game/reports/_runs/20261204-031930/start.log
FAIL    unit      no total line  (godot exit 3221225477, 0 noise lines dropped)  game/reports/_runs/20261204-031930/unit.log
    SCRIPT ERROR: Parse Error: Could not parse global class "Honeycomb" from "res://scripts/honeycomb.gd".
    SCRIPT ERROR: Parse Error: Could not parse global class "Honeycomb" from "res://scripts/honeycomb.gd".
    SCRIPT ERROR: Parse Error: Could not resolve class "Honeycomb", because of a parser error.
    SCRIPT ERROR: Compile Error:
    SCRIPT ERROR: Compile Error:
FAIL    play      no total line  (godot exit 3221225477, 0 noise lines dropped)  game/reports/_runs/20261204-031930/play.log
FAIL    measure   no total line  (godot exit 3221225477, 0 noise lines dropped)  game/reports/_runs/20261204-031930/measure.log
FAIL    snapshot  no total line  (godot exit 3221225477, 0 noise lines dropped)  game/reports/_runs/20261204-031930/snapshot.log
FAIL    ui        no total line  (godot exit 3221225477, 0 noise lines dropped)  game/reports/_runs/20261204-031930/ui.log

Spec text:
3. **Uncapping pop** (rank 1; proposal table row 1; GDD §2 Stage 1). Today a scraped cell switches material and pops with hard-coded numbers (`honeycomb.gd` `_pop`, :346: x and z scale 1.3 × `frame_scale`, eased back over 0.18 s). After this change that pop keeps its look but reads its numbers from config (`cell_pop_scale` 1.3 over `cell_pop_seconds` 0.18; info cue; designer 2026-12-04: keep today's pop, fact-check row 5) and bursts `uncap_flake_count` (placeholder 3) wax flakes (small `PrismMesh`, `particle_wax`) and `uncap_droplet_count` (1) honey droplets (`SphereMesh`, `particle_honey`) that scatter `uncap_particle_spread` (0.3) and fall for `uncap_particle_lifetime` (0.5 s). One drag or Long Fork sweep spawns at most `uncap_burst_cap_per_sweep` (20, (profile)) particles. The particles are not children of the cell grid (Honeycomb tests count cells, not nodes), and never hide a cell for longer than their lifetime (V14). Item 15's footprint and the uncap timing are unchanged.

Reply in at most 150 words.