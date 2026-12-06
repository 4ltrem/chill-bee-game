Goal agent run `0.3.5` has built every goal of `game/specs/0.3.5-juice-pass.md`, but the full suite (`godot_run.py all --time-scale 6 --skip-x1 --shards 4`) is red. Your folder: tests/. For each failing test, read the spec item it covers: if its expectation is one the spec's changes replaced (a stale test), update it and quote the spec line in a comment beside it; if the game breaks the spec, change nothing and list it as a finding (test, spec line, likely file). Do not commit. Do not run the suites: the goal agent runs them after you. You have 15 turns. Test rules (L39): a flow step that several tests take (reach the second stop, open the shop, fill the bucket, wait for CRANKING) goes through one shared helper (unit: `tests/test_helpers_*.gd`; the windowed suites, which extend SceneTree: a static func in `tests/flow.gd`, preloaded, created on first need); reuse it, add it if it is missing, and never copy the steps inline, so a change to that step is fixed in one place. No literal cell index, node count or screen size: read it from the config, the scene, or ProjectSettings (`display/window/size/viewport_width` and `_height`).

FAIL    unit      379 passed, 1 failed  (godot exit 1, 18004 noise lines dropped)  game/reports/_runs/20261205-200831/unit.log
    FAIL  t_gear_hidden_under_every_sheet_and_panel_twice  run 2 step Shop: the gear is hidden under the Shop sheet (its Close sat on the gear); diag: gear visible=true in_tree=true layer=FarmUI:<Control#7600733174769> modulate_a=1.00 rect=[P: 
    ERROR: Parameter "m" TIME  t_lowered_frame_comes_back_empty_then_fills  757 ms wall
    ERROR: PTIME  t_dev_bottling_seconds  906 ms wall
    ERROR: Parameter TIME  t_dev_physical_key_toggles  652 ms wall
    ERROR: Parameter "m" is nuTIME  t_dev_button_clear_of_hud  19478 ms wall
    ERROR: PaTIME  t_shop_no_row_overlaps_other_controls  766 ms wall

Reply in at most 150 words.